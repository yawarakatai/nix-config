{ inputs, self, ... }:

{
  perSystem =
    {
      lib,
      pkgs,
      system,
      ...
    }:
    {
      checks = {
        lint =
          pkgs.runCommand "lint"
            {
              nativeBuildInputs = [
                pkgs.statix
                pkgs.deadnix
              ];
            }
            ''
              cd ${self}
              statix check -i 'hosts/*/generated/hardware-configuration.nix'
              deadnix --fail --exclude hosts/*/generated/hardware-configuration.nix
              touch $out
            '';
      }
      // lib.optionalAttrs (system == "x86_64-linux") {
        yazi-picker = pkgs.runCommand "yazi-picker" { } ''
          ${pkgs.zsh}/bin/zsh -ef <<'ZSH'
          source ${../home/cli/yazi-picker.zsh}
          # Exercise the widget without an interactive terminal.
          zle() { :; }
          yazi() {
            print -rl -- "''${selection[@]}" > "''${1#--chooser-file=}"
          }

          selection=('a b.md' '日本語 $name*.txt' "file's")
          LBUFFER='hx '
          yazi-files-widget
          args=("''${(@Q)''${(z)LBUFFER}}")
          [[ $#args == 4 && $args[1] == hx && $args[2] == $selection[1] &&
             $args[3] == $selection[2] && $args[4] == $selection[3] ]]

          yazi() { :; }
          before=$LBUFFER
          yazi-files-widget
          [[ $LBUFFER == "$before" ]]
          ZSH
          touch "$out"
        '';

        # Reads a built file, so it cannot be a nix-unit test.
        kamo-gamescope-internal-panel = pkgs.runCommand "kamo-gamescope-internal-panel" { } ''
          ${pkgs.gnugrep}/bin/grep -F -- "-O eDP-1,'*'" \
            ${self.nixosConfigurations.kamo.pkgs.jovianPackages.gamescope-session}/lib/steamos/gamescope-session
          touch "$out"
        '';

        # Simulates the NGN and the DS-Lite AFTR so dayo's router rules can be probed from both sides.
        dayo-router = pkgs.testers.runNixOSTest {
          name = "dayo-router";

          nodes = {
            isp = {
              virtualisation.interfaces.ngn.vlan = 1;
              networking = {
                useNetworkd = true;
                useDHCP = false;
                firewall.enable = false;
              };
              systemd.network = {
                netdevs."10-aftr" = {
                  netdevConfig = {
                    Kind = "ip6tnl";
                    Name = "aftr";
                  };
                  tunnelConfig = {
                    Mode = "ipip6";
                    Local = "2001:db8::1";
                    Remote = "2001:db8::2";
                    EncapsulationLimit = "none";
                  };
                };
                networks = {
                  "10-ngn" = {
                    matchConfig.Name = "ngn";
                    address = [ "2001:db8::1/64" ];
                    tunnel = [ "aftr" ];
                    networkConfig.IPv6SendRA = true;
                    ipv6Prefixes = [ { Prefix = "2001:db8::/64"; } ];
                  };
                  "20-aftr" = {
                    matchConfig.Name = "aftr";
                    address = [
                      "192.0.0.1/29"
                      "203.0.113.1/32"
                    ];
                    routes = [ { Destination = "192.168.1.0/24"; } ];
                  };
                };
              };
              environment.systemPackages = with pkgs; [
                curl
                dig
                netcat-openbsd
                nmap
              ];
              systemd.services.web = {
                wantedBy = [ "multi-user.target" ];
                serviceConfig.ExecStart = "${pkgs.python3}/bin/python3 -m http.server --bind :: 8000";
              };
              # A public resolver; one name points into the LAN, as in a rebinding attack.
              services.dnsmasq = {
                enable = true;
                resolveLocalQueries = false;
                settings = {
                  listen-address = "2001:db8::1";
                  bind-dynamic = true;
                  no-resolv = true;
                  address = [
                    "/public.example.com/203.0.113.1"
                    "/outage.example.com/203.0.113.1"
                    "/recovered.example.com/203.0.113.1"
                    "/rebind.example.com/192.168.1.50"
                  ];
                };
              };
            };

            router =
              { config, ... }:
              {
                imports = [
                  ../core/networking.nix
                  ../services/router.nix
                ];
                virtualisation.interfaces = {
                  ${config.my.router.wan}.vlan = 1;
                  ${config.my.router.lan}.vlan = 2;
                };
                # Dayo's real interface facts, with the simulated AFTR in place of the ISP's.
                my.router = self.nixosConfigurations.dayo.config.my.router // {
                  aftr = "2001:db8::1";
                };
                # Started by the test only, to stand in for a service on a port opened by hand.
                systemd.services.probe.serviceConfig.ExecStart =
                  "${pkgs.python3}/bin/python3 -m http.server --bind :: 8001";
                services.openssh.enable = true;
                environment.systemPackages = [
                  pkgs.curl
                  # rdisc6 shows which router advertisements reach the LAN interface.
                  pkgs.ndisc6
                ];
                # The simulated AFTR's tunnel needs a known remote address.
                systemd.network.networks."10-wan".ipv6AcceptRAConfig.Token = lib.mkForce "::2";
                # The simulated ISP's resolver speaks plain DNS and signs nothing.
                services.resolved.settings.Resolve = {
                  DNS = lib.mkForce [ "2001:db8::1" ];
                  DNSOverTLS = lib.mkForce false;
                  DNSSEC = lib.mkForce false;
                };
              };

            client = {
              virtualisation.interfaces.lan.vlan = 2;
              networking = {
                useNetworkd = true;
                useDHCP = false;
                # Only the router may stand between the WAN and this host.
                firewall.enable = false;
              };
              systemd.network.networks."10-lan" = {
                matchConfig.Name = "lan";
                networkConfig = {
                  DHCP = "ipv4";
                  # Plays a LAN device that announces itself as the preferred IPv6 router.
                  IPv6SendRA = true;
                };
                ipv6SendRAConfig.RouterPreference = "high";
              };
              environment.systemPackages = with pkgs; [
                curl
                dig
                netcat-openbsd
              ];
              systemd.services.web = {
                wantedBy = [ "multi-user.target" ];
                serviceConfig.ExecStart = "${pkgs.python3}/bin/python3 -m http.server --bind :: 8000";
              };
            };
          };

          testScript = ''
            start_all()

            client.wait_until_succeeds("ip -4 -o addr show dev lan | grep -q 'inet 192.168.1.1[0-9][0-9]/24'")
            client_ip = client.succeed("ip -4 -o addr show dev lan | awk '{print $4}' | cut -d/ -f1").strip()
            client.wait_for_open_port(8000)
            isp.wait_for_open_port(8000)

            with subtest("LAN reaches the IPv4 internet through DS-Lite"):
                client.wait_until_succeeds("curl -sf --max-time 3 http://203.0.113.1:8000/", timeout=60)

            with subtest("LAN clients get no IPv6 default route"):
                # The line delegates no prefix, so an RA would leave clients a route without an address.
                client.fail("ip -6 route show default | grep -q .")

            with subtest("A router advertisement from the LAN does not route the router"):
                # The client's RA reaches the router, so a missing route below is the config's doing.
                router.wait_until_succeeds("rdisc6 -1 -w 1000 lan | grep -qi 'preference.*high'", timeout=60)
                router.fail("ip -6 route show default dev lan | grep -q .")
                router.succeed("ip -6 route show default | grep -q 'dev wan'")
                client.succeed("curl -sf --max-time 3 http://203.0.113.1:8000/")

            with subtest("Router services answer on the LAN"):
                client.succeed("nc -z -w 3 192.168.1.1 22")
                client.succeed("dig +time=2 +tries=1 @192.168.1.1 router")

            with subtest("The LAN resolver drops private addresses from public answers"):
                client.wait_until_succeeds(
                    "dig +short +time=2 +tries=1 @192.168.1.1 public.example.com A | grep -qx 203.0.113.1",
                    timeout=60,
                )
                # resolved passes the LAN address on; unbound is what drops it.
                router.succeed("resolvectl query rebind.example.com | grep -q 192.168.1.50")
                client.succeed(
                    "dig +time=2 +tries=1 @192.168.1.1 rebind.example.com A | grep -q 'status: NOERROR'"
                )
                client.fail("dig +short +time=2 +tries=1 @192.168.1.1 rebind.example.com A | grep -q .")
                # The router's own name answers with its LAN address.
                client.succeed("dig +short +time=2 +tries=1 @192.168.1.1 router A | grep -qx 192.168.1.1")

            with subtest("WAN sees no open router ports and no ping replies"):
                # The router reaches the ISP, so unanswered pings below are the filter's doing.
                router.succeed("ping -c1 -W2 2001:db8::1")
                router.succeed("ping -c1 -W2 192.0.0.1")
                isp.fail("ping -c1 -W2 2001:db8::2")
                isp.fail("ping -c1 -W2 192.0.0.2")
                client.succeed("ping -c1 -W2 192.168.1.1")
                for target in ["2001:db8::2", "192.0.0.2", "192.168.1.1"]:
                    family = "-6 " if ":" in target else ""
                    scan = isp.succeed(f"nmap {family}-Pn -T5 --min-rate 5000 --max-retries 1 -p- -oG - {target}")
                    assert "/open/" not in scan, scan
                isp.fail("dig +time=2 +tries=1 @192.168.1.1 router")

            with subtest("WAN cannot open connections into the LAN"):
                # The LAN listener is up and routable, so a failure below can only be the router's filter.
                router.succeed(f"curl -sf --max-time 3 http://{client_ip}:8000/")
                isp.fail(f"curl -sf --max-time 3 http://{client_ip}:8000/")

            with subtest("A port opened by hand stays closed to the WAN"):
                # nixos-fw admits temp-ports on every interface; the LAN reaching it shows the port is open.
                router.succeed("nixos-firewall-tool open tcp 8001")
                router.systemctl("start probe.service")
                router.wait_until_succeeds("curl -sf --max-time 3 http://127.0.0.1:8001/")
                client.succeed("curl -sf --max-time 3 http://192.168.1.1:8001/")
                isp.fail("curl -sf --max-time 3 http://[2001:db8::2]:8001/")
                isp.fail("curl -sf --max-time 3 http://192.0.0.2:8001/")
                router.systemctl("stop probe.service")
                router.succeed("nixos-firewall-tool reset")

            with subtest("Without the firewall the WAN goes down and the LAN stays up"):
                router.succeed("systemctl stop nftables.service")
                router.fail("systemctl is-active wan-up.service")
                router.fail("ping -c1 -W2 2001:db8::1")
                client.succeed("nc -z -w 3 192.168.1.1 22")
                # Queries during the outage make unbound back off from resolved.
                for _ in range(10):
                    client.execute("dig +time=2 +tries=1 @192.168.1.1 outage.example.com A")
                router.succeed("systemctl start nftables.service")
                router.wait_for_unit("wan-up.service")
                router.wait_until_succeeds("ping -c1 -W2 2001:db8::1", timeout=60)
                client.wait_until_succeeds("curl -sf --max-time 3 http://203.0.113.1:8000/", timeout=60)
                # The LAN resolver answers again soon after the WAN is back.
                client.wait_until_succeeds(
                    "dig +short +time=2 +tries=1 @192.168.1.1 recovered.example.com A | grep -qx 203.0.113.1",
                    timeout=60,
                )
          '';
        };

        # Reboots a tmpfs root: only the preserved state may come back.
        ephemeral-root = pkgs.testers.runNixOSTest {
          name = "ephemeral-root";
          node.specialArgs = { inherit inputs; };

          nodes.machine = {
            imports = [ ../storage/ephemeral-root.nix ];
            services.openssh.enable = true;
            virtualisation = {
              # As on dayo, / is a tmpfs; a disk stands in for /nix.
              diskImage = null;
              emptyDiskImages = [
                {
                  size = 64;
                  driveConfig.deviceExtraOpts.serial = "persist";
                }
              ];
              fileSystems."/nix/persist" = {
                device = "/dev/disk/by-id/virtio-persist";
                fsType = "ext4";
                neededForBoot = true;
                autoFormat = true;
              };
            };
          };

          testScript = ''
            machine.start(allow_reboot=True)
            machine.wait_for_unit("multi-user.target")
            machine.wait_for_unit("sshd.service")

            with subtest("The first boot commits its machine ID"):
                machine.succeed("test -L /etc/machine-id")
                machine.fail("grep -qx uninitialized /nix/persist/etc/machine-id")

            machine_id = machine.succeed("cat /etc/machine-id")
            host_key = machine.succeed("cat /nix/persist/etc/ssh/ssh_host_ed25519_key.pub")
            kept = ["/var/lib/nixos/kept", "/var/lib/systemd/kept", "/var/log/kept"]
            lost = ["/etc/lost", "/root/lost", "/home/alice/lost", "/var/lib/lost"]
            machine.succeed("mkdir -p /home/alice", *[f"touch {path}" for path in kept + lost])

            machine.reboot()
            machine.wait_for_unit("multi-user.target")
            machine.wait_for_unit("sshd.service")

            with subtest("Preserved state survives"):
                t.assertEqual(machine_id, machine.succeed("cat /etc/machine-id"))
                t.assertEqual(host_key, machine.succeed("cat /nix/persist/etc/ssh/ssh_host_ed25519_key.pub"))
                machine.succeed("journalctl -b -1 -q -n 1", *[f"test -e {path}" for path in kept])

            with subtest("Everything else is gone"):
                for path in lost:
                    machine.fail(f"test -e {path}")
          '';
        };
      };
    };
}
