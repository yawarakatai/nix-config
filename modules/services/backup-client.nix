{
  config,
  lib,
  pkgs,
  username,
  ...
}:

let
  keys = import ../../secrets/keys.nix;
  host = config.networking.hostName;
  home = config.users.users.${username}.home;
  job = config.services.borgbackup.jobs.dayo;
  dayoKnownHosts = pkgs.writeText "dayo-known-hosts" "dayo ${keys.hosts.dayo}\n";
in
{
  age.secrets.borg-passphrase = {
    rekeyFile = ../../secrets + "/borg-passphrase-${host}.age";
    generator.script = "passphrase";
  };

  # Use the same connection settings for interactive restores and scheduled jobs.
  environment.etc."borg/dayo.env".text = lib.toShellVars {
    BORG_REPO = job.repo;
    BORG_RSH = job.environment.BORG_RSH;
    BORG_PASSCOMMAND = job.encryption.passCommand;
  };

  services.borgbackup.jobs.dayo = {
    repo = "borg@192.168.1.1:.";
    wrapper = null;
    # A missing repository after setup warrants investigation.
    doInit = false;
    encryption = {
      mode = "repokey-blake2";
      passCommand = "cat ${config.age.secrets.borg-passphrase.path}";
    };
    environment.BORG_RSH = toString [
      "ssh -i /etc/ssh/ssh_host_ed25519_key"
      "-o BatchMode=yes -o IdentitiesOnly=yes -o HostKeyAlias=dayo"
      "-o UserKnownHostsFile=${dayoKnownHosts}"
      "-o StrictHostKeyChecking=yes"
    ];
    # Borg's R patterns supply recursive roots at runtime, outside the public flake.
    paths = [ ];
    preHook = ''
      home=${lib.escapeShellArg home}
      list="$home/.config/backup/paths"
      names=$(${pkgs.util-linux}/bin/setpriv --reuid=${username} --regid=users --clear-groups cat -- "$list")
      while IFS= read -r name; do
        if [[ ! "$name" =~ ^[[:alnum:]_][-[:alnum:]_\.]*$ || ! -d "$home/$name" || -L "$home/$name" ]]; then
          echo "Expected an existing top-level home directory name in $list" >&2
          exit 1
        fi
        extraCreateArgs+=(--pattern "R $home/$name")
      done <<< "$names"
    '';
    compression = "auto,zstd";
    startAt = "*-*-* 00/3:00:00";
    persistentTimer = true;
    prune.keep = {
      within = "24H";
      daily = 7;
      weekly = 4;
      monthly = 6;
    };
  };

  systemd.services.borgbackup-job-dayo.onFailure = [ "borgbackup-notify.service" ];
  systemd.services.borgbackup-notify = {
    description = "Notify the desktop when the dayo backup fails";
    serviceConfig = {
      Type = "oneshot";
      User = username;
      NoNewPrivileges = true;
    };
    script = ''
      bus=/run/user/$(id -u)/bus
      # The persistent timer can fire before the desktop session exists.
      if [ -S "$bus" ]; then
        export DBUS_SESSION_BUS_ADDRESS="unix:path=$bus"
        ${pkgs.libnotify}/bin/notify-send -u critical -a Borg \
          "dayo へのバックアップに失敗しました" \
          "systemctl status borgbackup-job-dayo.service で確認してください"
      fi
    '';
  };
}
