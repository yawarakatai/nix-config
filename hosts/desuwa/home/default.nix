{ lib, pkgs, ... }:

{
  programs.noctalia.settings.brightness.enable_ddcutil = true;

  # Only this host keeps Git history for the synced documents.
  home.activation.personalHistory = lib.hm.dag.entryAfter [ "personalWorkspace" ] ''
    if [[ ! -e "$HOME/.personal/.git" ]]; then
      run ${pkgs.git}/bin/git init --quiet --initial-branch=main "$HOME/.personal"
    fi
  '';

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
