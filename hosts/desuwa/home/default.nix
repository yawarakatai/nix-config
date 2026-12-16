{ pkgs, ... }:

{
  programs.noctalia.settings.brightness.enable_ddcutil = true;

  home.packages = [
    pkgs.orca-slicer
    pkgs.obs-studio
  ];

  imports = [
    ../../../modules/profiles/home/desktop.nix
    ../../../modules/home/creative/godot.nix
    ../../../modules/home/creative/pixelorama.nix
    ../../../modules/home/services/ura.nix
    ../../../modules/home/terminal/herdr.nix
  ];
}
