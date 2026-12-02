{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # Agent multiplexer: panes show whether each agent is working or blocked.
    herdr
    # Lean toolchains follow each project's lean-toolchain file; nixpkgs'
    # elan patches the toolchains it downloads to run on NixOS.
    elan
  ];
}
