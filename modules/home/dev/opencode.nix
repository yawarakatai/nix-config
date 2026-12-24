{ ... }:

{
  programs.opencode = {
    enable = true;
    context = import ./agent-instructions.nix;
  };
}
