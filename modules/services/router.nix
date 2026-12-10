{
  config,
  lib,
  options,
  pkgs,
  utils,
  ...
}:

let
  inherit (lib) mkOption types;
  cfg = config.my.router;
  wanDevice = "sys-subsystem-net-devices-${utils.escapeSystemdPath cfg.wan}.device";
  lanAddress = "192.168.1.1";
  tunnel = "dslite";
in
{
  # IPv6 IPoE uplink with DS-Lite for IPv4; hosts only provide line facts.
  options.my.router = {
    wan = mkOption {
      type = types.str;
      description = "Interface connected to the ONU or home gateway.";
    };
    lan = mkOption {
      type = types.str;
      description = "Interface serving the home network.";
    };
    aftr = mkOption {
      type = types.str;
      description = "IPv6 address of the ISP's DS-Lite AFTR.";
    };
  };

  config = {
    networking = {
      useNetworkd = true;
      useDHCP = false;

      firewall = {
        filterForward = true;
        # The network edge must drop spoofed sources; nixpkgs defaults to loose.
        checkReversePath = "strict";
        # IPv4 forwarding to the tunnel comes from networking.nat.
        extraForwardRules = ''
          iifname "${cfg.lan}" oifname "${cfg.wan}" accept
        '';
        interfaces.${cfg.lan} = {
          allowedTCPPorts = [
            22
            53
          ];
          allowedUDPPorts = [
            53
            67
          ];
        };
      };

      nat = {
        enable = true;
        internalInterfaces = [ cfg.lan ];
        externalInterface = tunnel;
      };

      nftables = {
        enable = true;
        tables = {
          # nixpkgs' allowPing covers only IPv4 and its input chain accepts every
          # ICMPv6 echo, so the drop runs in an earlier chain. Other ICMPv6 types
          # stay: NDP and Packet Too Big keep the uplink and the tunnel working.
          # The LAN can still ping the router.
          wan-stealth = {
            family = "inet";
            content = ''
              chain input {
                type filter hook input priority filter - 1; policy accept;
                iifname "${cfg.wan}" icmpv6 type echo-request drop
                iifname "${tunnel}" icmp type echo-request drop
              }
            '';
          };

          mss-clamp = {
            family = "inet";
            # The tunnel MTU is below 1500, and path MTU discovery is often broken upstream.
            content = ''
              chain forward {
                type filter hook forward priority mangle; policy accept;
                oifname "${tunnel}" tcp flags syn / syn,rst tcp option maxseg size set rt mtu
              }
            '';
          };
        };
      };

      # DNS over TLS checks certificates against the clock, so syncing the clock
      # must not need DNS: ntp.nict.jp's addresses come first.
      timeServers = [
        "2001:df0:232:eea0::fff3"
        "2001:df0:232:eea0::fff4"
      ]
      ++ options.networking.timeServers.default;
    };

    services = {
      openssh = {
        # SSH stays reachable from the LAN only, never from the WAN.
        openFirewall = false;
        # Only declared keys log in, so a foothold cannot persist through ~/.ssh.
        authorizedKeysInHomedir = false;
      };

      resolved.settings.Resolve = {
        # Multicast name lookups would also query the WAN link.
        LLMNR = false;
        MulticastDNS = false;
        # The NGN's resolvers strip DNSSEC signatures, so validation fails on them.
        # These validate and are reached over native IPv6, independent of the tunnel.
        # resolved moves down the list only on failure: Cloudflare first, then Quad9.
        # Both of these services block known malware domains.
        # TLS, verified against the name after "#", keeps the path from reading or
        # forging answers; DNSSEC alone can be downgraded on path.
        DNS = [
          "2606:4700:4700::1112#security.cloudflare-dns.com"
          "2606:4700:4700::1002#security.cloudflare-dns.com"
          "2620:fe::fe#dns.quad9.net"
          "2620:fe::9#dns.quad9.net"
        ];
        DNSOverTLS = true;
      };

      # The LAN asks unbound, which forwards to resolved above and drops private
      # addresses from the answers, so a public name cannot be rebound to a LAN
      # device. resolved and its upstreams validate; unbound only filters and caches.
      unbound = {
        enable = true;
        resolveLocalQueries = false;
        enableRootTrustAnchor = false;
        settings = {
          server = {
            interface = [ lanAddress ];
            access-control = [ "192.168.1.0/24 allow" ];
            module-config = "iterator";
            do-not-query-localhost = false;
            # The LAN address can appear after unbound starts.
            ip-freebind = true;
            # resolved stops answering while the WAN is down. unbound would then
            # avoid it for up to 15 minutes after the WAN is back.
            infra-keep-probing = true;
            infra-host-ttl = 60;
            # 100.64.0.0/10 is left out: public names may point at Tailscale addresses on purpose.
            private-address = [
              "0.0.0.0/8"
              "10.0.0.0/8"
              "127.0.0.0/8"
              "169.254.0.0/16"
              "172.16.0.0/12"
              "192.0.0.0/24"
              "192.168.0.0/16"
              "::1/128"
              "::ffff:0:0/96"
              "fc00::/7"
              "fe80::/10"
            ];
            # The router's own name, which resolved answers with its LAN address.
            private-domain = [ "${config.networking.hostName}." ];
          };
          forward-zone = [
            {
              name = ".";
              forward-addr = [ "127.0.0.53" ];
            }
          ];
        };
      };
    };

    # nixpkgs only orders the firewall before networking, so a firewall that
    # fails or stops would leave the WAN open. The WAN link is up only while
    # nftables is active; the LAN stays up for recovery over SSH.
    systemd.services.wan-up = {
      description = "WAN link, up only while the firewall is loaded";
      # The NIC can appear after the firewall loads; without waiting for it, the WAN stays down.
      bindsTo = [
        "nftables.service"
        wanDevice
      ];
      after = [
        "nftables.service"
        "systemd-networkd.service"
        wanDevice
      ];
      # nftables pulls it in, so starting the firewall again brings the WAN back.
      wantedBy = [
        "multi-user.target"
        "nftables.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${lib.getExe' pkgs.iproute2 "ip"} link set dev ${cfg.wan} up";
        ExecStop = "${lib.getExe' pkgs.iproute2 "ip"} link set dev ${cfg.wan} down";
      };
    };

    systemd.network = {
      enable = true;

      netdevs."20-${tunnel}" = {
        netdevConfig = {
          Kind = "ip6tnl";
          Name = tunnel;
          MTUBytes = "1460";
        };
        tunnelConfig = {
          Mode = "ipip6";
          Local = "slaac";
          Remote = cfg.aftr;
          # AFTRs commonly drop packets carrying the encapsulation limit option.
          EncapsulationLimit = "none";
        };
      };

      networks = {
        "10-wan" = {
          matchConfig.Name = cfg.wan;
          tunnel = [ tunnel ];
          networkConfig = {
            # The tunnel's local address comes from SLAAC.
            IPv6AcceptRA = true;
            LinkLocalAddressing = "ipv6";
          };
          # The RA's other-configuration flag still starts DHCPv6 for information.
          dhcpV6Config.UseDNS = false;
          ipv6AcceptRAConfig = {
            UseDNS = false;
            # The default EUI-64 identifier embeds the MAC, which the host config publishes,
            # so the WAN address would be found by scanning prefixes alone. RFC 7217 keys it
            # with the persisted machine ID instead.
            Token = "prefixstable";
          };
          linkConfig = {
            RequiredForOnline = "routable";
            # Only wan-up raises the link.
            ActivationPolicy = "manual";
          };
        };

        "20-${tunnel}" = {
          matchConfig.Name = tunnel;
          # RFC 6333 reserves 192.0.0.2 for the B4 end of the softwire.
          address = [ "192.0.0.2/29" ];
          routes = [ { Destination = "0.0.0.0/0"; } ];
          networkConfig.LinkLocalAddressing = "no";
        };

        "30-lan" = {
          matchConfig.Name = cfg.lan;
          address = [ "${lanAddress}/24" ];
          networkConfig = {
            DHCPServer = true;
            ConfigureWithoutCarrier = true;
          };
          dhcpServerConfig = {
            PoolOffset = 100;
            PoolSize = 100;
            DNS = [ lanAddress ];
          };
          linkConfig.RequiredForOnline = "no";
        };
      };
    };
  };
}
