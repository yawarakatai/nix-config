{ pkgs, ... }:

{
  programs.noctalia.settings.brightness.enable_ddcutil = true;

  # Include the driver runpath so btop can load NVML.
  programs.btop.package = pkgs.btop-cuda;

  home.packages = [
    pkgs.lutris
    pkgs.orca-slicer
  ];

  imports = [
    ../../../modules/profiles/home/desktop.nix
    ../../../modules/home/services/ura.nix
  ];
}
