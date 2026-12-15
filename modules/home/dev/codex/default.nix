{ pkgs, ... }:

{
  home.packages = [ pkgs.bubblewrap ];

  programs.codex = {
    enable = true;
    package = pkgs.callPackage ./package.nix { };
    context = import ../agent-instructions.nix;

    # Codex also writes project trust and TUI state to config.toml.
    mutableSettings = true;
    settings = {
      approval_policy = "on-request";
      approvals_reviewer = "auto_review";
      sandbox_mode = "workspace-write";

      # Match Helix's Colemak-DH movement without changing composer shortcuts.
      tui.keymap.pager = {
        scroll_up = [
          "up"
          "i"
        ];
        scroll_down = [
          "down"
          "e"
        ];
        half_page_up = "ctrl-y";
        half_page_down = "ctrl-u";
      };

      shell_environment_policy = {
        "inherit" = "core";
        ignore_default_excludes = false;
        exclude = [
          "OPENAI_API_KEY"
          "ANTHROPIC_API_KEY"
          "GITHUB_TOKEN"
          "GH_TOKEN"
          "NPM_TOKEN"
          "NIX_ACCESS_TOKENS"
        ];
      };
    };
  };
}
