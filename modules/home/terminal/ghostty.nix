{
  config,
  lib,
  options,
  ...
}:

let
  scheme = import ../../theme/schemes/cold-rain.nix;
in
lib.mkMerge [
  (lib.optionalAttrs (options ? stylix) {
    # Stylix still controls the font; its Base16 ANSI mapping cannot represent
    # the distinct bright colors in this Ghostty palette.
    stylix.targets.ghostty.colors.enable = false;
  })
  {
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
        window-save-state = "always";
        cursor-style = "bar";
        font-feature = [
          "-liga"
          "-calt"
        ];
        quick-terminal-position = "top";
        quick-terminal-size = "45%";
        quick-terminal-autohide = true;

        # Leave alt+f and alt+d to the shell and Claude Code (forward-word,
        # kill-word); search stays on Ghostty's default ctrl+shift+f.
        keybind = [
          # Tab navigation
          "alt+n=previous_tab"
          "alt+o=next_tab"
          "alt+t=new_tab"

          # Prompt navigation (Colemak-DH: i = up, e = down)
          "alt+i=jump_to_prompt:-1"
          "alt+e=jump_to_prompt:1"

          # Scrollback
          "alt+y=scroll_page_fractional:-0.5"
          "alt+u=scroll_page_fractional:0.5"
          # Send unmodified PageUp/PageDown to the foreground app (e.g. Codex).
          "ctrl+alt+y=csi:5~"
          "ctrl+alt+u=csi:6~"
          # The screen includes history and visible rows. History alone is empty in a TUI.
          "alt+s=write_screen_file:open,plain"

          # Window
          "alt+enter=new_window"
          "alt+q=close_surface"

          # Ghostty's default toggles fullscreen; pass ctrl+enter through to
          # the program instead (newline in Claude Code and similar prompts).
          "ctrl+enter=unbind"
        ];
      };
    };
  }
]
