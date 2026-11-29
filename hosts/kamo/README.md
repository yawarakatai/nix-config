# kamo

`kamo` automatically logs into Jovian Gaming Mode for Steam Remote Play.

- Steam's **Switch to Desktop** opens Niri; logging out (`Mod+Escape`) returns
  to Gaming Mode.
- Both sessions prefer the internal `eDP-1` display; external displays remain
  available. Niri places the external display above the internal panel, with `eDP-1`
  centred horizontally under it.
- `eDP-1` (7-inch 1920x1080) runs at scale 1.5 in Niri (logical 1280x720), since
  1.0 was too small to read handheld; 2.0 (960x540) was rejected as too cramped
  for desktop dialogs. Noctalia's `ui.scale` is 4/3 so the shell on `eDP-1`
  keeps its former effective size (1.5 × 4/3 = 2.0). It feeds both
  `accessibility.ui_scale` (panels, OSD, notifications) and `bar.main.scale`;
  in Noctalia 5.6 the bar uses only its own scale, so the two do not multiply
  (verified in its source). Both are global, so on `DP-2` (scale 1.0) the shell
  shrinks from 2.0 to 4/3; the bar alone could take a per-monitor override
  (`bar.main.monitor.<name>.scale`) if that is too small. X11 apps under
  Xwayland, such as the desktop Steam client, are upscaled on `eDP-1` and look
  soft.
- The external `DP-2` runs a custom 3840x2160@120 mode at the default bit
  depth. Its `max-bpc 10` was dropped in November 2026 because niri has no
  `max-bpc` in any release up to v26.04 (verified: `niri validate` 26.04
  rejects it); add it back to `my.display.outputs` once a release supports it
  and 10-bit is wanted again.
- Set the charging limit in Steam's UI; no boot/resume service forces it to 80%.
- Steam's vendor short-session auto-repair is inhibited: quick desktop switches
  can trigger it and overwrite the self-updated client with an old bootstrap.
  NixOS generation rollback does not roll back Steam's files in the home directory.

Both modes share the same account and files. Autologin bypasses login-password
entry. Keep long-running agents in tmux or on another host to survive logout.
