{ lib, pkgs, ... }:

{
  programs.claude-code = {
    enable = true;
    context = import ./agent-instructions.nix;
    mcpServers.nixos.command = lib.getExe pkgs.mcp-nixos;
    lspServers = {
      nix = {
        command = lib.getExe pkgs.nixd;
        extensionToLanguage.".nix" = "nix";
      };
      # Resolved from PATH rather than pinned, so each project's dev shell
      # supplies the rust-analyzer that matches its toolchain.
      rust-analyzer = {
        command = "rust-analyzer";
        extensionToLanguage.".rs" = "rust";
      };
    };

    # Claude Code rewrites settings.json itself (theme, /config changes), so
    # declared values are merged into a writable file instead of a store symlink.
    # Declared values win on every activation, but a key removed here stays in
    # the file until it is deleted there.
    mutableSettings = true;

    settings = {
      # The instructions are in English, which pulls replies toward English even
      # in a Japanese conversation. The key exists in 2.1.321; whether it fully
      # stops the drift is untested.
      language = "japanese";

      # Classic renderer: fullscreen draws on the alternate screen, so the
      # conversation never reaches Ghostty's scrollback and its scroll
      # shortcuts stop working. New installs default to fullscreen.
      tui = "default";

      # Synced from the claude.ai account and never used; their descriptions
      # cost ~2.4k tokens of context every session.
      skillOverrides = lib.genAttrs (map (s: "anthropic-skills:${s}") [
        "built-in-browser"
        "chrome-browser"
        "computer-use"
        "deep-research"
        "docs"
        "docx"
        "google-workspace"
        "import-memory"
        "morning"
        "pdf"
        "pptx"
        "skill-creator"
        "xlsx"
      ]) (_: "off");

      permissions = {
        defaultMode = "auto";

        # Routine read-only and validation commands that should not prompt.
        allow = [
          "Bash(git status:*)"
          "Bash(git diff:*)"
          "Bash(git log:*)"
          "Bash(git show:*)"
          "Bash(nix eval:*)"
          "Bash(nix flake check:*)"
          "Bash(nix fmt:*)"
          "Bash(nix build:*)"
        ];

        # Command blocklists are easy to bypass and the YubiKey already guards
        # privileged actions, so only keep plaintext secrets out of context.
        ask = [ ];
        deny = [
          # Read rules need `//` to mean the filesystem root: a single leading
          # slash anchors at ~/.claude and no slash at the working directory
          # (checked on 2.1.321). `.env.*` leaves `.envrc` readable.
          "Read(//run/agenix/**)"
          "Read(~/.ssh/id_*)"
          "Read(//**/.env)"
          "Read(//**/.env.*)"

          # Comes from the claude.ai account, so there is no local config to remove.
          "mcp__claude_ai_Claude_Docs"
        ];
      };
    };
  };
}
