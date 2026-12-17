{ pkgs, ... }:

{
  home.packages = [ pkgs.herdr ];

  # Colemak-DH bindings that follow Ghostty's tabs (alt+n/o/t) and Niri's
  # workspaces (Mod+Y/U).
  xdg.configFile."herdr/config.toml".source = (pkgs.formats.toml { }).generate "herdr-config.toml" {
    # The config file is a read-only store link; onboarding would try to
    # write `onboarding = false` into it.
    onboarding = false;

    ui = {
      sidebar_start_collapsed = true;
      sidebar_collapsed_mode = "hidden";
    };

    keys = {
      previous_tab = "prefix+n";
      next_tab = "prefix+o";
      new_tab = "prefix+t";
      previous_workspace = "prefix+y";
      next_workspace = "prefix+u";
      # Niri's Mod+Return and Ghostty's alt+enter open a new window.
      new_workspace = "prefix+enter";
      # Displaced from prefix+o by next_tab.
      open_notification_target = "prefix+a";
      # Reuse l for clearing scrollback since we do not navigate with hjkl.
      focus_pane_right = "";
      clear_pane = "prefix+l";
      # q closes, as Ghostty's alt+q (close_surface) and Helix's space q do:
      # close_pane also closes its tab when it is the last pane, like
      # close_surface. Closing the last tab of a workspace still asks first
      # (confirm_close), so only detach, the harmless action, moves to x.
      close_pane = "prefix+q";
      close_tab = "prefix+shift+q";
      detach = "prefix+x";
    };
  };
}
