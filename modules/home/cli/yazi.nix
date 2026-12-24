{ pkgs, ... }:

{
  programs.zsh.initContent = builtins.readFile ./yazi-picker.zsh;

  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "yy";
    plugins.toggle-pane = pkgs.yaziPlugins.toggle-pane;

    settings = {
      mgr = {
        linemode = "mtime";
        sort_by = "mtime";
        sort_reverse = true;
        sort_dir_first = true;
      };

      preview = {
        max_width = 3840;
        max_height = 2160;
      };

      opener.swayimg = [
        {
          run = "swayimg -e 'swayimg.imagelist.adjacent = true' %s1";
          orphan = true;
          for = "unix";
        }
      ];
      open.prepend_rules = [
        {
          mime = "image/*";
          use = "swayimg";
        }
      ];
    };

    # Keep navigation on the same physical positions as the other Colemak-DH
    # configurations in this repository.
    keymap.mgr.prepend_keymap = [
      {
        on = [ "T" ];
        run = "plugin toggle-pane max-preview";
        desc = "Maximize or restore preview";
      }
      {
        on = [ "n" ];
        run = "leave";
      }
      {
        on = [ "e" ];
        run = "arrow next";
      }
      {
        on = [ "i" ];
        run = "arrow prev";
      }
      {
        on = [ "o" ];
        run = "enter";
      }
      # `n` is Yazi's default "next search result" key; keep that action
      # available after assigning `n` to move to the parent directory.
      {
        on = [ "k" ];
        run = "find_arrow";
      }
      {
        on = [ "K" ];
        run = "find_arrow --previous";
      }
    ];
  };
}
