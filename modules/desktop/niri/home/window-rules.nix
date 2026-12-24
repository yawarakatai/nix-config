_:

let
  # Each match is its own node; a window matches the rule if it matches any of them.
  rule = matches: settings: {
    window-rule = settings // {
      _children = map (match: { match._props = match; }) matches;
    };
  };
in
{
  wayland.windowManager.niri.settings._children = [
    # Steam emulates some menus inside its Xwayland surface. Clipping the
    # surface to rounded geometry makes those menus disappear or lose input.
    (rule [ { app-id = "^steam$"; } ] {
      open-fullscreen = false;
      clip-to-geometry = false;
    })

    # Limit on-demand VRR to games and mpv to avoid desktop frame pacing issues.
    (rule [
      { app-id = "^steam_app_.*"; } # Steam games
      { app-id = "^mpv$"; } # MPV video player
    ] { variable-refresh-rate = true; })
  ];
}
