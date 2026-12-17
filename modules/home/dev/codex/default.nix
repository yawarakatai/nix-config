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
      features.daemon_auto_start = false;

      # The composer keeps focus even when Ctrl+t shows command details.
      tui.keymap.chat = {
        scroll_up = "ctrl-alt-i";
        scroll_down = "ctrl-alt-e";
      };

      # Only unmodified PageUp/Down reach the pager bindings from chat.
      tui.keymap.pager = {
        scroll_up = [
          "up"
          "i"
        ];
        scroll_down = [
          "down"
          "e"
        ];
        page_up = [
          "shift-space"
          "ctrl-b"
        ];
        page_down = [
          "space"
          "ctrl-f"
        ];
        half_page_up = [
          "pageup"
          "ctrl-y"
        ];
        half_page_down = [
          "pagedown"
          "ctrl-u"
        ];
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
