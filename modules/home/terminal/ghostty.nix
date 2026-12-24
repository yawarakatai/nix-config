{
  config,
  lib,
  ...
}:

let
  scheme = import ../../theme/schemes/cold-rain.nix;
in
{
  # Stylix still supplies the font. Keep the distinct bright ANSI colors.
  stylix.targets.ghostty.colors.enable = false;

  programs.ghostty = {
    themes.cold-rain = scheme.ghostty;
    enable = true;
    settings = {
      font-family = lib.mkForce [
        "JetBrainsMono Nerd Font"
        "Noto Sans Mono CJK JP"
        "Noto Color Emoji"
      ];

      window-padding-x = 20;
      window-padding-y = 20;

      theme = "cold-rain";
      # Optional local overrides for further experiments.
      config-file = "?${config.home.homeDirectory}/.config/ghostty/local.conf";
      confirm-close-surface = false;
      gtk-titlebar = true;
      shell-integration = "zsh";
      mouse-hide-while-typing = true;
      copy-on-select = "clipboard";
      cursor-style = "bar";
      font-feature = [
        "-liga"
        "-calt"
      ];
      keybind = [
        # Tab navigation
        "alt+n=previous_tab"
        "alt+o=next_tab"
        "alt+t=new_tab"

        # Scrollback
        "alt+y=scroll_page_fractional:-0.5"
        "alt+u=scroll_page_fractional:0.5"

        # Window
        "alt+enter=new_window"
        "alt+q=close_surface"

        # Let terminal applications handle Ctrl+Enter instead of toggling fullscreen.
        "ctrl+enter=unbind"
      ];
    };
  };
}
