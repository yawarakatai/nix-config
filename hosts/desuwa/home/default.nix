{ pkgs, ... }:

{
  programs.noctalia.settings.brightness.enable_ddcutil = true;

  # Include the driver runpath so btop can load NVML.
  programs.btop.package = pkgs.btop-cuda;

  home.packages = [
    pkgs.orca-slicer
    pkgs.obs-studio
  ];

  imports = [
    ../../../modules/profiles/home/desktop.nix
    ../../../modules/home/creative/godot.nix
    ../../../modules/home/creative/pixelorama.nix
    ../../../modules/home/services/ura.nix
  ];
}
