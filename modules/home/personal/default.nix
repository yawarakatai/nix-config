{ lib, pkgs, ... }:
{
  programs.ghostty.settings = {
    quick-terminal-position = "right";
    quick-terminal-size = "38%";
    quick-terminal-autohide = true;
  };

  programs.zsh.initContent = lib.mkAfter ''
    if [[ ''${GHOSTTY_QUICK_TERMINAL:-} == 1 ]]; then
      # Nested shells must not launch another client.
      unset GHOSTTY_QUICK_TERMINAL
      if builtin cd -- "$HOME/.personal"; then
        codex -m gpt-6.2-sol -c model_reasoning_effort=low
      fi
    fi
  '';

  home.activation.personalWorkspace = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.coreutils}/bin/mkdir -p "$HOME/.personal"/{memory,journal,projects,knowledge,inbox,attachments}

    # Syncthing keeps ignore rules local. Seed them before desuwa initializes Git.
    if [[ ! -e "$HOME/.personal/.stignore" && ! -L "$HOME/.personal/.stignore" ]]; then
      run ${pkgs.coreutils}/bin/install -m 0644 ${pkgs.writeText "personal.stignore" ".git\n"} "$HOME/.personal/.stignore"
    fi
  '';
}
