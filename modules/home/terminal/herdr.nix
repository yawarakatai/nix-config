{ pkgs, ... }:

{
  home.packages = [ pkgs.herdr ];

  # Colemak-DH bindings that follow Ghostty's tabs (alt+n/o/t) and Niri's
  # workspaces (Mod+Y/U). Pane bindings stay at herdr's defaults: panes are
  # rarely used, so moving them would only displace more defaults.
  xdg.configFile."herdr/config.toml".source = (pkgs.formats.toml { }).generate "herdr-config.toml" {
    # The config file is a read-only store link; onboarding would try to
    # write `onboarding = false` into it.
    onboarding = false;

    keys = {
      previous_tab = "prefix+n";
      next_tab = "prefix+o";
      new_tab = "prefix+t";
      previous_workspace = "prefix+y";
      next_workspace = "prefix+u";
      # Displaced from prefix+o by next_tab.
      open_notification_target = "prefix+a";
    };
  };
}
