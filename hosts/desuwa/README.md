# desuwa

`desuwa` hosts Steam Remote Play from boot for `kamo` and the Steam Frame. Steam
runs only as the `steamhost` user, in a headless gamescope
(`modules/gaming/headless-host.nix`): nobody logs in, no display or dummy plug
is needed, and nothing appears on the desktop. Games cannot be played on the
local monitor.

## Monitor brightness

Noctalia controls the INNOCN 32M2V on DP-3 via DDC/CI from the bar slider
and Niri brightness keys. Verified on the active desktop without sudo:
`noctalia msg brightness-up DP-3 0.01` and the matching `brightness-down`
changed the monitor from 50 to 51 and back. To check the monitor directly,
run `ddcutil getvcp 10` from the active desktop session, or set it with
`ddcutil setvcp 10 35`. The user needs no group membership: ddcutil's udev
rules grant the active seat access to the GPU's I2C buses.

If `i2c-dev` was loaded before the first switch with these rules, existing
devices may still be root-only (EACCES). Reapply the rules once:

```sh
sudo udevadm control --reload
sudo udevadm trigger --subsystem-match=i2c-dev --action=change --settle
```

If the slider is missing, press a brightness key to restart discovery. The
first request may report `brightness control unavailable` while scanning.
Check
`journalctl --user -u noctalia.service -b -g ddcutil`.
Detection was intermittent even with sudo. If it fails, retry or use
`ddcutil --bus 8 getvcp 10` with the bus last reported for DP-3 in the log
(8 during testing, subject to change).

The monitor's DDC replies over DisplayPort are unreliable, and Noctalia stops
after four discovery attempts (about 20 s). After the boot on 2026-12-16 every
reply had a valid header and a corrupt payload (`DDCRC_DDC_DATA` in
`ddcutil --bus 8 --ddcdata getvcp 10`) for 25 minutes; the kernel, NVIDIA
driver and system generation matched a boot where discovery had worked.
ddcutil sleep multipliers from 0 to 3, `--use-file-io` and turning the
monitor off and on through Niri did not help. Replies came back right after
switching the mode and back, which retrains the DisplayPort link (observed
once), and the output change made Noctalia rediscover the monitor by itself:

```sh
niri msg output DP-3 mode 3840x2160@60.000
niri msg output DP-3 mode 3840x2160@144.000
```

Even then several of the ten reads behind one `getvcp` are corrupt and about
one command in eight fails. The cable, the monitor firmware and the NVIDIA
AUX channel are untested as causes.

## Status

- Verified (manually, as the desktop user, before `steamhost` existed): a
  headless gamescope stream to `kamo` ran at 60 FPS with NVENC H.264, about
  2 ms ping and 3 ms encode, once `kamo` opened its Remote Play ports.
- Verified: `steamhost-gui steam` shows Steam on the desktop, and the steps of
  `steamhost-login` (run as a standalone script) quit the login Steam and leave
  only the headless one running.
- Not yet verified as `steamhost`: the stream, Steam Frame VR and its adapter,
  controller input, and audio. The
  `input`, `uinput`, `networkmanager` groups and the Valve USB rule are there
  because seat ACLs never reach this user.
- Decided: Beat Saber mods and maps are managed with BSManager running as
  `steamhost` on the desktop (`steamhost-gui bs-manager`); Beat Saber itself is
  launched through the headless Steam.

Trade-off: the `input` group lets Steam and its games read every input device,
including the desktop keyboard; the desktop Steam had the same access.

## Operate

```sh
sudo systemctl --user -M steamhost@ status steam-headless
sudo journalctl _SYSTEMD_USER_UNIT=steam-headless.service -b
```

Exiting Steam from a client restarts it after 5 seconds.

`steamhost-gui <program>` shows a `steamhost` program on the desktop session
(it allows `steamhost` on the X display only while the program runs).

## Log in to Steam

Steam needs one interactive login (and again whenever its session expires):

```sh
steamhost-login
```

It stops the headless Steam, shows a login Steam on the desktop, and after
Enter in the terminal quits it and starts the headless one again. Closing the
Steam window does not quit Steam, so do not run `steamhost-gui steam`.

## BSManager

```sh
steamhost-gui bs-manager
```

The headless Steam may keep running. Add maps from BSManager's own map browser:
BeatSaver's OneClick links open in the desktop user's browser and cannot reach
`steamhost`'s BSManager.

