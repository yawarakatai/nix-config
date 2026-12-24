{ config, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    dotDir = config.xdg.configHome;

    shellAliases = {
      ls = "eza --icons --group-directories-first";
      la = "ls -a";
      ll = "ls -la";
      tree = "eza --tree --git-ignore";
      c = "codex";
      cr = "codex resume";
    };

    history = {
      size = 10000;
      save = 10000;
      ignoreDups = true;
      share = true;
    };

    initContent = ''
      setopt auto_cd
      setopt auto_pushd
      setopt pushd_ignore_dups
      DIRSTACKSIZE=20
    '';
  };
}
