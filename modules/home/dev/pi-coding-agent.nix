_:

{
  programs.pi-coding-agent = {
    enable = true;
    context = import ./agent-instructions.nix;
  };
}
