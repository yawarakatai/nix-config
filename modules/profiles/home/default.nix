{
  config,
  ...
}:

{
  imports = [
    ../../home/cli
    ../../home/editor/helix.nix
    ../../home/shell
  ];

  home = {
    stateVersion = "25.05";
    enableNixpkgsReleaseCheck = false;
  };

  xdg.configFile."fastfetch/config.jsonc".source = ../../home/cli/fastfetch/config.jsonc;

  home.sessionVariables = {
    EDITOR = "hx";
    VISUAL = "hx";
    PAGER = "less";
    LESS = "-R";
  };

  xdg = {
    enable = true;

    # Keep application-created files out of the home directory's top level.
    userDirs =
      let
        root = "${config.xdg.dataHome}/xdg";
      in
      {
        enable = true;
        createDirectories = true;
        setSessionVariables = true;

        desktop = "${root}/desktop";
        documents = "${root}/documents";
        download = "${root}/downloads";
        music = "${root}/music";
        pictures = "${root}/pictures";
        projects = "${root}/projects";
        publicShare = "${root}/public";
        templates = "${root}/templates";
        videos = "${root}/videos";
      };
  };
}
