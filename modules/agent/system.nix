{ pkgs, ... }:
# An unprivileged account for coding agents, reached over SSH and kept apart
# from the desktop user's secrets (agenix files, YubiKey handles, gh token).
let
  user = "agent";
  keys = import ../../secrets/keys.nix;
in
{
  users.users.${user} = {
    isNormalUser = true;
    description = "Coding agents";
    shell = pkgs.zsh;
    # No password: login is by YubiKey over SSH only. Linger keeps the user
    # manager, and with it long-running agents, alive between logins.
    linger = true;
    openssh.authorizedKeys.keys = builtins.attrValues keys.ssh;
  };

  # Agents can write to their own home, so a key planted there must not grant
  # a login; only the keys declared above count.
  services.openssh.extraConfig = ''
    Match User ${user}
      AuthorizedKeysFile /etc/ssh/authorized_keys.d/%u
  '';

  home-manager.users.${user} = import ../profiles/home/agent.nix;
}
