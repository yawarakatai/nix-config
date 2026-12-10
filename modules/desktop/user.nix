{
  config,
  lib,
  pkgs,
  username,
  ...
}:

let
  homePrograms = config.home-manager.users.${username}.programs or { };
in
{
  # The desktop user's login shell, device groups, and checkout for nh. dayo
  # keeps the NixOS defaults instead: bash, wheel only, and no checkout.
  programs.zsh = {
    enable = true;
    # Avoid duplicate initialization only when Home Manager owns it.
    enableGlobalCompInit = lib.mkIf (homePrograms.zsh.enable or false) false;
    promptInit = lib.mkIf (homePrograms.starship.enable or false) "";
  };

  users.users.${username} = {
    shell = pkgs.zsh;
    extraGroups = [
      "video"
      "audio"
      "plugdev"
      "input"
      "dialout"
    ]
    ++ lib.optional config.virtualisation.docker.enable "docker";
  };

  # modules/home/nix-config.nix keeps the checkout here.
  programs.nh.flake = "/home/${username}/.config/nix-config";
}
