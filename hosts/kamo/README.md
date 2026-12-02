# kamo

`kamo` automatically logs into Jovian Gaming Mode for Steam Remote Play.

- Steam's **Switch to Desktop** opens Niri; logging out (`Mod+Escape`) returns
  to Gaming Mode.
- Both sessions prefer the internal `eDP-1` display; external displays remain
  available. Niri places the external display above the internal panel, with `eDP-1`
  centred horizontally under it.
- `eDP-1` (7-inch 1920x1080) runs at scale 1.0 in Niri, with Noctalia's
  `ui.scale` at 2.0. Scale 1.5 (logical 1280x720, with `ui.scale` 4/3 to keep
  the shell's effective size) was used from November 2026 and reverted in
  December 2026: it enlarged everything too much, leaving too little room for
  various terminal tools to lay out cleanly; 2.0 (960x540) was rejected as too cramped for desktop
  dialogs. `ui.scale` feeds both `accessibility.ui_scale` (panels, OSD,
  notifications) and `bar.main.scale`; in Noctalia 5.6 the bar uses only its
  own scale, so the two do not multiply (verified in its source). Both are
  global and also apply on `DP-2`; the bar alone could take a per-monitor
  override (`bar.main.monitor.<name>.scale`).
- The external `DP-2` runs a custom 3840x2160@120 mode at the default bit
  depth. Its `max-bpc 10` was dropped in November 2026 because niri has no
  `max-bpc` in any release up to v26.04 (verified: `niri validate` 26.04
  rejects it); add it back to `my.display.outputs` once a release supports it
  and 10-bit is wanted again. Dropping it cannot affect 120 Hz: DRM's
  `max bpc` is only a ceiling (default 16 here), and amdgpu lowers the depth
  itself to fit the link. Checked in November 2026 via debugfs and the DTN log:
  the link is DP 1.4 HBR3 x4 (25.92 Gbit/s payload) with DSC and the 128b/132b
  encoder off, and the mode runs at a 1498.25 MHz pixel clock (CVT, not reduced
  blanking). That leaves at most 17.3 bit/pixel, below even 6 bpc RGB
  (27.0 Gbit/s), so 10 bpc was never reachable at 120 Hz. Which format amdgpu
  actually sends (the EDID offers YCbCr 4:2:2 at 24.0 Gbit/s; it has no 4:2:0)
  is still undetermined: `output_bpc` prints no `Current:` line and the DTN log
  does not show the DIO encoder's format. The monitor's OSD signal info is the
  next thing to check.
- In Niri, Noctalia's idle `screen_off` behavior turns all displays off after
  5 minutes and back on at the next input (Noctalia 5.6's native action, so no
  swayidle). It does not lock. It is Niri-only, since Noctalia does not run in
  Gaming Mode, where Steam's own display settings apply; with the display
  manager stopped, the console stays lit (see Coding agents). Idle inhibitors
  and Noctalia's caffeine toggle suspend it. Not yet verified on the device.
- InputPlumber stays on Jovian's pin (0.78.0, which also matches SteamOS 3.8's
  package). It is in no binary cache, so every nixpkgs update rebuilds it;
  Jovian records no reason for the pin, and nixpkgs had reached 0.85.0.
  Switching to nixpkgs' 0.85.0 was tried in December 2026 and reverted:
  - It hides the devices it takes over with `setfacl`, which the nixpkgs
    module leaves off the service's PATH ("Unable to determine setfacl command
    location"), so Steam listed both the raw ASUS pad and InputPlumber's
    virtual one. Adding `acl` to `systemd.services.inputplumber.path` fixed
    that.
  - Its `50-rog_ally.yaml` passes only an allow-list of MCU keys, which has
    F14/F15 (what its own driver assigns to M2/M1) but not the F18 that
    `ally-back-buttons` programs for M1. F14/F15 are MCU keycodes 0x10/0x18.
  - Even so, the composite device kept only the Xbox pad (event9): the MCU
    keyboard (event2/event5) never stayed attached, so the home-area buttons
    and M1/M2 did not respond. Its hidraw source also fails with "Device is
    not using the asus_rog_ally driver" on mainline hid-asus; whether that
    drops the evdev sources was not determined (it needs a `RUST_LOG=debug`
    run). Revisit when Jovian moves past 0.78.0.
- Set the charging limit in Steam's UI; no boot/resume service forces it to 80%.
- Steam's vendor short-session auto-repair is inhibited: quick desktop switches
  can trigger it and overwrite the self-updated client with an old bootstrap.
  NixOS generation rollback does not roll back Steam's files in the home directory.

Both modes share the same account and files. Autologin bypasses login-password
entry. Run long-running agents in `herdr` (see below) to survive logout.

## Coding agents

`kamo` doubles as a home build machine for coding agents (Claude Code) working
on a Lean project, reached with `ssh kamo`. Chosen in December 2026 for its
8-core Zen 4 at a low power limit; the 16 GB of RAM (about 15 GB usable) is
expected to be the tighter limit for parallel Lean builds.

- Agents run as the desktop user inside `herdr` (in nixpkgs, 0.9.x at adoption,
  so still young). logind keeps processes after logout
  (`KillUserProcesses=false`), so sessions should survive SSH disconnects and
  the Gaming Mode/Niri switch; not yet verified on the device.
- herdr's configuration lives in `modules/home/terminal/herdr.nix`. Its
  bindings follow Ghostty's tabs (`prefix+n`/`o`/`t`) and Niri's workspaces
  (`prefix+y`/`u`); panes keep herdr's defaults because they are rarely used.
  `herdr config check` reported no conflicts with the remaining defaults (it
  does report a deliberate clash). A live run could not be tested in the agent
  sandbox, where herdr's server never became ready. The config file is a
  read-only store link, so onboarding is disabled in it; whether the settings
  screen (`prefix+s`) can save there is untested.
- A herdr workspace is only a group of tabs with a working directory, not a
  separate checkout: agents on one repository share its working tree unless
  started from a herdr worktree (`prefix+shift+g`, `herdr worktree create`),
  which creates a Git worktree under `~/.herdr/worktrees`.
- A separate unprivileged `agent` account was built and dropped in December
  2026: the desktop user's secrets are already guarded (YubiKey handles need
  the key, PIN, and touch; `gh` is read-only; pushes need a touch; Claude Code
  denies `/run/agenix`), and desktops already run Claude as that user, while a
  second account duplicated logins, repositories, and tools and could not push.
  The remaining risk is agents writing anywhere in the home directory, so keep
  agent repositories outside Syncthing folders, where mistakes would spread to
  other devices. Claude Code's sandbox is the next step if that is not enough.
- Lean is not installed for the user (no elan); projects bring their own
  toolchain, for example through a dev shell.
- Gaming Mode keeps gamescope and Steam running and Steam may suspend on idle,
  which drops SSH. While agents work, stop the graphical session with
  `sudo systemctl stop display-manager`; `start` (or a reboot) returns to
  Gaming Mode. With it stopped the console stays lit, since console blanking is
  off (`consoleblank=0`).
- Not yet measured: Gaming Mode's idle cost in RAM and power against a stopped
  display manager, and Lean build time and energy at each power limit
  (SPL 7–25 W via asus-armoury; 15/20/25 W at the balanced profile). Decide on
  a headless boot entry and a fixed power limit from those numbers.
