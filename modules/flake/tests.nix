{
  inputs,
  lib,
  self,
  ...
}:

let
  hosts = self.nixosConfigurations;
  lock = lib.importJSON ../../flake.lock;

  # Each locked node, keyed by its path from the root such as "agenix-rekey/devshell",
  # because node names like nixpkgs_2 change whenever the lock does. Follows are
  # lists and point at a node reached on another path.
  lockedInputs =
    let
      walk =
        prefix: node:
        lib.concatMapAttrs (
          name: ref:
          lib.optionalAttrs (lib.isString ref) (
            { "${prefix}${name}" = lock.nodes.${ref}; } // walk "${prefix}${name}/" ref
          )
        ) (lock.nodes.${node}.inputs or { });
    in
    walk "" lock.root;

  isNixpkgs =
    node:
    let
      isChannel = url: builtins.match "https://(channels|releases)\\.nixos\\.org/.*" url != null;
    in
    lib.any
      (
        source:
        (
          source.type == "github"
          && lib.toLower source.owner == "nixos"
          && lib.toLower source.repo == "nixpkgs"
        )
        || (source.type == "tarball" && isChannel source.url)
      )
      [
        node.original
        node.locked
      ];

  # Root inputs referenced from Nix source. The inputs block of flake.nix must
  # come before outputs, which is all of flake.nix that is read.
  referencedInputs =
    let
      sourceText =
        file:
        let
          text = builtins.readFile file;
          parts = builtins.split "\n  outputs =" text;
        in
        if file != ../../flake.nix then
          text
        else if lib.length parts == 3 then
          lib.last parts
        else
          throw "flake.nix needs exactly one top-level `outputs =` after its inputs";
      captures = regex: text: map lib.head (lib.filter lib.isList (builtins.split regex text));
      names =
        text:
        captures "inputs'?\\.([A-Za-z0-9_-]+)" text
        ++ lib.concatMap (
          list: lib.filter (s: lib.isString s && s != "") (builtins.split "[[:space:]]+" list)
        ) (captures "inherit[[:space:]]*\\(inputs\\)([^;]*);" text);
      nixFiles = lib.filter (lib.hasSuffix ".nix") (lib.filesystem.listFilesRecursive ../..);
    in
    lib.unique (lib.concatMap (file: names (sourceText file)) nixFiles);

  # Only the root flake writes single-element follows; an input's own follows
  # start with that input's name.
  followedInputs = lib.unique (
    lib.concatMap (
      node:
      map lib.head (
        lib.filter (ref: lib.isList ref && lib.length ref == 1) (lib.attrValues (node.inputs or { }))
      )
    ) (lib.attrValues lock.nodes)
  );
in
{
  # Evaluation-level invariants in nix-unit format; names state the requirement.
  flake.tests = {
    nanodesu =
      let
        host = hosts.nanodesu;
        inherit (host) config;
        home = config.home-manager.users.yawarakatai;
        power = config.services.tlp.settings;
        touchpad = home.wayland.windowManager.niri.settings.input.touchpad;
        btrfsConfig =
          (host.extendModules {
            modules = [ { fileSystems."/".fsType = lib.mkForce "btrfs"; } ];
          }).config;
      in
      {
        "test needs ext4, trim and zram; root scrub is limited to Btrfs" = {
          expr = {
            rootFsType = config.fileSystems."/".fsType;
            autoScrub = config.services.btrfs.autoScrub.enable;
            fstrim = config.services.fstrim.enable;
            zram = config.zramSwap.enable;
            inherit (config) swapDevices;
            autoScrubOnBtrfs = btrfsConfig.services.btrfs.autoScrub.enable;
          };
          expected = {
            rootFsType = "ext4";
            autoScrub = false;
            fstrim = true;
            zram = true;
            swapDevices = [ ];
            autoScrubOnBtrfs = true;
          };
        };

        "test allows responsive battery operation with Intel P-state and EPP" = {
          expr = {
            tlp = config.services.tlp.enable;
            powerProfilesDaemon = config.services.power-profiles-daemon.enable;
            inherit (power)
              CPU_SCALING_GOVERNOR_ON_AC
              CPU_SCALING_GOVERNOR_ON_BAT
              CPU_ENERGY_PERF_POLICY_ON_BAT
              CPU_MAX_PERF_ON_BAT
              CPU_BOOST_ON_BAT
              PLATFORM_PROFILE_ON_BAT
              ;
          };
          expected = {
            tlp = true;
            powerProfilesDaemon = false;
            CPU_SCALING_GOVERNOR_ON_AC = "performance";
            CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
            CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_performance";
            CPU_MAX_PERF_ON_BAT = 100;
            CPU_BOOST_ON_BAT = 1;
            PLATFORM_PROFILE_ON_BAT = "balanced";
          };
        };

        "test keeps screen-sharing PipeWire without desktop audio or Bluetooth" = {
          expr = {
            pipewire = config.services.pipewire.enable;
            audio = config.services.pipewire.audio.enable;
            alsa = config.services.pipewire.alsa.enable;
            pulse = config.services.pipewire.pulse.enable;
            jack = config.services.pipewire.jack.enable;
            bluetooth = config.hardware.bluetooth.enable;
            blueman = config.services.blueman.enable;
          };
          expected = {
            pipewire = true;
            audio = false;
            alsa = false;
            pulse = false;
            jack = false;
            bluetooth = false;
            blueman = false;
          };
        };

        "test drops webcam and audio workarounds but keeps redistributable firmware" = {
          expr = {
            kernelModules = lib.intersectLists [ "uvcvideo" ] config.boot.kernelModules;
            kernelParams = lib.intersectLists [
              "intel_ipu6.dyndbg=+p"
              "snd_intel_dspcfg.dsp_driver=1"
            ] config.boot.kernelParams;
            redistributableFirmware = config.hardware.enableRedistributableFirmware;
          };
          expected = {
            kernelModules = [ ];
            kernelParams = [ ];
            redistributableFirmware = true;
          };
        };

        "test Niri owns the touchpad and keeps its pointer speed" = {
          expr = {
            libinput = config.services.libinput.enable;
            inherit (touchpad)
              dwt
              middle-emulation
              scroll-method
              accel-profile
              accel-speed
              ;
          };
          expected = {
            libinput = false;
            dwt = { };
            middle-emulation = { };
            scroll-method = "two-finger";
            accel-profile = "adaptive";
            accel-speed = 1.0;
          };
        };
      };

    desuwa =
      let
        inherit (hosts.desuwa) config;
        home = config.home-manager.users.yawarakatai;
        unit = config.systemd.user.services.steam-headless;
      in
      {
        "test catches up missed backups and keeps all archives from the last day" = {
          expr = {
            inherit (config.systemd.timers.borgbackup-job-dayo.timerConfig) OnCalendar Persistent;
            inherit (config.services.borgbackup.jobs.dayo.prune) keep;
            inherit (config.systemd.services.borgbackup-job-dayo) onFailure;
          };
          expected = {
            OnCalendar = "*-*-* 00/3:00:00";
            Persistent = true;
            keep = {
              within = "24H";
              daily = 7;
              weekly = 4;
              monthly = 6;
            };
            onFailure = [ "borgbackup-notify.service" ];
          };
        };

        "test runs Steam only as steamhost, from boot without a login" = {
          expr = {
            inherit (config.users.users.steamhost) linger;
            inherit (unit.unitConfig) ConditionUser;
            inherit (unit) wantedBy;
            desktopSteam = home.systemd.user.services ? steam;
          };
          expected = {
            linger = true;
            ConditionUser = "steamhost";
            wantedBy = [ "default.target" ];
            desktopSteam = false;
          };
        };
      };

    kamo =
      let
        inherit (hosts.kamo) config;
        home = config.home-manager.users.${config.jovian.steam.user};
        secret = config.age.secrets.noctalia-storage-key;
        storage = home.programs.noctalia.settings.storage;
        sessionTracker = home.xdg.configFile."inhibit-short-session-tracker";
        niriOutputs = lib.listToAttrs (
          map (child: lib.nameValuePair (lib.head child.output._args) child.output) (
            lib.filter (child: child ? output) home.wayland.windowManager.niri.settings._children
          )
        );
      in
      {
        "test boots into Gaming Mode and switches to Niri" = {
          expr = { inherit (config.jovian.steam) autoStart desktopSession; };
          expected = {
            autoStart = true;
            desktopSession = "niri";
          };
        };

        "test opens Remote Play ports, without which desuwa cannot connect" = {
          expr = config.programs.steam.remotePlay.openFirewall;
          expected = true;
        };

        "test quick desktop switches do not trigger Steam's old bootstrap repair" = {
          expr = { inherit (sessionTracker) enable text; };
          expected = {
            enable = true;
            text = "";
          };
        };

        "test Bluetooth stays enabled without the unsupported BlueZ General.Enable" = {
          expr = {
            inherit (config.hardware.bluetooth) enable;
            generalEnable = config.hardware.bluetooth.settings.General ? Enable;
          };
          expected = {
            enable = true;
            generalEnable = false;
          };
        };

        "test keeps Jovian's AMD backlight rule for Steam brightness control" = {
          expr = {
            amdGpu = config.jovian.hardware.has.amd.gpu;
            backlightControl = config.jovian.hardware.amd.gpu.enableBacklightControl;
            udevRule = lib.hasInfix "/sys/class/backlight/%k/brightness" config.services.udev.extraRules;
          };
          expected = {
            amdGpu = true;
            backlightControl = true;
            udevRule = true;
          };
        };

        "test keeps a persistent 80% charge limit for docked use" = {
          expr = {
            service = config.systemd.services.battery-charge-threshold.enable;
            inherit (config.hardware.asus.battery) chargeUpto enableChargeUptoScript;
          };
          expected = {
            service = true;
            chargeUpto = 80;
            enableChargeUptoScript = false;
          };
        };

        "test keeps InputPlumber without loading the unused BMI323 IMU driver" = {
          expr = {
            inputplumber = config.services.inputplumber.enable;
            blacklisted = lib.elem "bmi323_i2c" config.boot.blacklistedKernelModules;
            loaded = lib.elem "bmi323_i2c" (config.boot.kernelModules ++ config.boot.initrd.kernelModules);
          };
          expected = {
            inputplumber = true;
            blacklisted = true;
            loaded = false;
          };
        };

        "test Noctalia uses the host's private storage key, not the login keyring" = {
          expr = {
            inherit (storage) key_source key_file;
            inherit (secret) owner mode;
          };
          expected = {
            key_source = "file";
            key_file = secret.path;
            owner = config.jovian.steam.user;
            mode = "0400";
          };
        };

        "test Noctalia stays attached only to Niri" = {
          expr = home.systemd.user.services.noctalia.Install.WantedBy;
          expected = [ "niri.service" ];
        };

        "test Niri prefers the internal panel without disabling the external display" = {
          expr = {
            internalFocus = niriOutputs."eDP-1" ? focus-at-startup;
            inherit (config.my.display.outputs."DP-2") enable primary;
          };
          expected = {
            internalFocus = true;
            enable = true;
            primary = false;
          };
        };
      };

    dayo =
      let
        inherit (hosts.dayo) config;
        fw = config.networking.firewall;
        repos = config.services.borgbackup.repos;
        rtw89 = [
          "rtw89_8852be"
          "rtw89_8852b"
          "rtw89_pci"
          "rtw89_core"
        ];
      in
      {
        "test opens router services only on its LAN interface" = {
          expr = {
            inherit (fw)
              allowedTCPPorts
              allowedUDPPorts
              allowedTCPPortRanges
              allowedUDPPortRanges
              trustedInterfaces
              extraInputRules
              ;
            interfaces = lib.attrNames fw.interfaces;
            inherit (config.networking.nat) forwardPorts dmzHost;
          };
          expected = {
            allowedTCPPorts = [ ];
            allowedUDPPorts = [ ];
            allowedTCPPortRanges = [ ];
            allowedUDPPortRanges = [ ];
            trustedInterfaces = [ "lo" ];
            extraInputRules = "";
            interfaces = [ config.my.router.lan ];
            forwardPorts = [ ];
            dmzHost = null;
          };
        };

        # EUI-64 derived the WAN address from the MAC published in the host config.
        "test derives its WAN address from a secret, not the MAC" = {
          expr = config.systemd.network.networks."10-wan".ipv6AcceptRAConfig.Token;
          expected = "prefixstable";
        };

        # A LAN device's RA would otherwise route the router's own IPv6 through that device.
        "test ignores router advertisements on the LAN" = {
          expr = config.systemd.network.networks."30-lan".networkConfig.IPv6AcceptRA;
          expected = false;
        };

        # The onboard Wi-Fi lacks Japanese radio certification.
        "test never loads the onboard Wi-Fi driver" = {
          expr = lib.subtractLists config.boot.blacklistedKernelModules rtw89;
          expected = [ ];
        };

        # The serial console is the way in when the network is down, and the
        # watchdog misses a kernel that breaks without stopping systemd.
        "test keeps boot messages and lockup detection, and reboots on kernel failure" = {
          expr = {
            desktopParams = lib.intersectLists [
              "quiet"
              "nowatchdog"
            ] config.boot.kernelParams;
            panic = lib.getAttrs [
              "kernel.panic"
              "kernel.panic_on_oops"
            ] config.boot.kernel.sysctl;
          };
          expected = {
            desktopParams = [ ];
            panic = {
              "kernel.panic" = 10;
              "kernel.panic_on_oops" = 1;
            };
          };
        };

        "test backup clients only append to their own quota-limited repository" = {
          expr = {
            hasRepos = repos != { };
            repos = lib.mapAttrs (_: repo: {
              inherit (repo) authorizedKeys;
              appendOnly = repo.authorizedKeysAppendOnly != [ ];
              quota = repo.quota != null;
            }) repos;
          };
          expected = {
            hasRepos = true;
            repos = lib.mapAttrs (_: _: {
              authorizedKeys = [ ];
              appendOnly = true;
              quota = true;
            }) repos;
          };
        };

        "test reinstall targets only the BC711" = {
          expr = lib.mapAttrs (_: disk: disk.device) config.disko.devices.disk;
          expected.main = "/dev/disk/by-id/nvme-BC711_NVMe_SK_hynix_256GB____CDA3N81581070463W";
        };

        "test runtime backup mount uses the dedicated SN770 partition" = {
          expr =
            let
              mount = config.fileSystems."/srv/backup";
            in
            {
              inherit (mount) device fsType;
              options = lib.sort builtins.lessThan mount.options;
              check = config.systemd.services.borgbackup-check.unitConfig.RequiresMountsFor;
            };
          expected = {
            device = "/dev/disk/by-id/nvme-WD_BLACK_SN770_1TB_22134E800783-part1";
            fsType = "ext4";
            options = [
              "noatime"
              "nodev"
              "noexec"
              "nofail"
              "nosuid"
              "x-systemd.device-timeout=10s"
            ];
            check = "/srv/backup";
          };
        };

        "test boots without the backup disk and never backs up onto its root disk" = {
          expr = {
            nofail = lib.elem "nofail" config.fileSystems."/srv/backup".options;
            requiresMounts = lib.mapAttrs (
              name: _: config.systemd.services."borgbackup-repo-${name}".unitConfig.RequiresMountsFor
            ) repos;
          };
          expected = {
            nofail = true;
            requiresMounts = lib.mapAttrs (_: _: "/srv/backup") repos;
          };
        };

        # A public name must not resolve to a LAN address for LAN clients (DNS rebinding).
        "test answers the LAN only through a resolver that drops private addresses" =
          let
            unbound = config.services.unbound.settings.server;
          in
          {
            expr = {
              inherit (unbound) interface ip-freebind infra-keep-probing;
              dropsLanAddresses = lib.elem "192.168.0.0/16" unbound.private-address;
              resolvedOnLan = config.services.resolved.settings.Resolve ? DNSStubListenerExtra;
            };
            expected = {
              interface = [ "192.168.1.1" ];
              ip-freebind = true;
              infra-keep-probing = true;
              dropsLanAddresses = true;
              resolvedOnLan = false;
            };
          };

        # A host key on the tmpfs root would be replaced at boot and leave every secret undecryptable.
        "test keeps its agenix identity off the tmpfs root" = {
          expr = {
            root = config.fileSystems."/".fsType;
            identities = map (lib.hasPrefix "/nix/persist/") config.age.identityPaths;
          };
          expected = {
            root = "tmpfs";
            identities = [ true ];
          };
        };

        # The backup repositories' user must stay allowed, or backups stop.
        "test lets only the admin and the backup repositories log in, and only wheel run sudo" = {
          expr = {
            inherit (config.services.openssh.settings) AllowUsers;
            inherit (config.security.sudo) execWheelOnly;
          };
          expected = {
            AllowUsers = [
              "yawarakatai"
              "borg"
            ];
            execWheelOnly = true;
          };
        };

        # The LAN reaches the internet only through the DS-Lite tunnel; dayo forwards no IPv6.
        "test forwards nothing from the LAN to the WAN link" = {
          expr = lib.hasInfix ''oifname "${config.my.router.wan}"'' fw.extraForwardRules;
          expected = false;
        };
      };

    # Trusted users can take over root through the store.
    "test only root is a Nix trusted user" = {
      expr = lib.mapAttrs (_: host: host.config.nix.settings.trusted-users) hosts;
      expected = lib.mapAttrs (_: _: [ "root" ]) hosts;
    };

    # Any trusted key can sign any store path, so a cache key compromise would own
    # every host, the router included.
    "test every host trusts only the NixOS binary cache" = {
      expr = lib.mapAttrs (_: host: {
        inherit (host.config.nix.settings) substituters trusted-public-keys;
      }) hosts;
      expected = lib.mapAttrs (_: _: {
        substituters = [ "https://cache.nixos.org/" ];
        trusted-public-keys = [ "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" ];
      }) hosts;
    };

    # Each separate nixpkgs is about 500 MB for the nix-unit check and nix-direnv to fetch.
    "test locks only the allowlisted nixpkgs sources" = {
      expr = lib.attrNames (lib.filterAttrs (_: isNixpkgs) lockedInputs);
      expected = [
        "nixpkgs"
        "nixpkgs-ytdlp"
      ];
    };

    "test every flake input is referenced or followed" = {
      expr = lib.subtractLists (referencedInputs ++ followedInputs) (
        lib.attrNames (removeAttrs inputs [ "self" ])
      );
      expected = [ ];
    };

    # Run as root, a flake's nixConfig could add its own cache and key, and so supply any store path.
    "test never applies a flake's Nix settings unprompted" = {
      expr = lib.mapAttrs (_: host: host.config.nix.settings.accept-flake-config or false) hosts;
      expected = lib.mapAttrs (_: _: false) hosts;
    };
  };

  perSystem =
    { pkgs, system, ... }:
    let
      # The sandbox has no network, so every locked input (nested ones too) is
      # passed by store path; follows entries are lists and resolve on their own.
      overrideInputs =
        prefix: node: flakeInputs:
        lib.concatLists (
          lib.mapAttrsToList (
            name: ref:
            let
              path = prefix + name;
              input = flakeInputs.${name};
            in
            lib.optionals (lib.isString ref) (
              [ "--override-input ${path} ${input}" ] ++ overrideInputs "${path}/" ref (input.inputs or { })
            )
          ) (lock.nodes.${node}.inputs or { })
        );
    in
    {
      checks = lib.optionalAttrs (system == "x86_64-linux") {
        nix-unit = pkgs.runCommand "nix-unit" { nativeBuildInputs = [ pkgs.nix-unit ]; } ''
          export HOME="$PWD"
          # A private store keeps evaluation inside the sandbox.
          unset NIX_STORE
          export NIX_STORE_DIR=${builtins.storeDir}
          export NIX_REMOTE="$HOME/store"
          nix-unit \
            --extra-experimental-features flakes \
            ${lib.concatStringsSep " " (overrideInputs "" lock.root inputs)} \
            --flake ${self}#tests
          touch "$out"
        '';
      };
    };
}
