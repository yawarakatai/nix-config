{ pkgs, ... }:
{
  imports = [
    ./television.nix
    ./yazi.nix
  ];

  programs.bat.enable = true;
  programs.btop.enable = true;

  home.packages = with pkgs; [
    ripgrep
    fd
    eza
    television

    duf
    dust

    ouch

    tokei
    fastfetch
  ];
}
