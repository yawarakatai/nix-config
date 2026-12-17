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
        codex
      fi
    fi
  '';

  home.file = {
    # Keep store links and Git metadata local from the first scan.
    ".personal/.stignore".text = ''
      .git
      /.gitignore
    '';
    ".personal/.gitignore".text = ''
      /.gitignore
      /.stignore
      /.stfolder
      /.stversions
    '';
  };

  home.activation.personalWorkspace = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.coreutils}/bin/mkdir -p "$HOME/.personal"/{memory,journal,projects,knowledge,inbox,attachments}
  '';
}
