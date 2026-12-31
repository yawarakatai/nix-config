{
  lib,
  pkgs,
  osConfig,
  ...
}:
{
  programs.ghostty.settings = {
    quick-terminal-screen = "mouse";
    quick-terminal-position = "right";
    quick-terminal-size = "40%";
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

    # Migrate only the exact file seeded by older generations.
    personalIgnore="$HOME/.personal/.stignore"
    if [[ -f "$personalIgnore" && ! -L "$personalIgnore" ]] &&
       ${pkgs.diffutils}/bin/cmp -s "$personalIgnore" <(printf '.git\n'); then
      if [[ "${osConfig.networking.hostName}" != desuwa && ( -e "$HOME/.personal/.git" || -L "$HOME/.personal/.git" ) ]]; then
        echo "Check existing ~/.personal/.git before enabling Git sync" >&2
      else
        run ${pkgs.coreutils}/bin/truncate -s 0 "$personalIgnore"
      fi
    fi
  '';
}
