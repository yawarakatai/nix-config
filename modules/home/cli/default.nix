{ pkgs, ... }:
{
  imports = [
    ./yazi.nix
  ];

  programs.bat.enable = true;
  programs.btop.enable = true;

  home.packages = with pkgs; [
    ripgrep
    fd
    eza
    ouch
    fastfetch
  ];
}
