# Agent instructions

Personal NixOS/Home Manager configuration built on flake-parts, being refactored toward a dendritic/aspect-oriented architecture.

Read `docs/architecture.md` for the layout, ownership, and edit locations before changing structure or a feature's owner.

## Design rules

- Importing an aspect enables it; do not add custom enable options unless asked.
- Profiles are aggregators only. Profiles and hosts import feature modules by relative path; the flake publishes no module registry.
- `hosts/<host>/` holds host-specific facts and exceptions only.
- Prefer explicit imports; do not introduce `import-tree` unless asked.
- Refactors should preserve behavior and move in small phases, each validated and committed separately.

## High-risk areas

Modify only when the task explicitly covers them (for example host installation or secret provisioning):

- `secrets/`, agenix and agenix-rekey configuration
- disk layout (`hosts/<host>/storage/disko.nix`), LUKS, Secure Boot, TPM
- `hosts/<host>/generated/`

Encrypted `.age` files, SSH public keys, and generated hardware configurations are versioned artifacts and may be committed. Never expose decrypted secret values.

## Operating dayo

- SSH needs the user's YubiKey touch for every connection. Ask the user to open a master in their own terminal (`ssh -fN -o ControlMaster=yes -o ControlPath=<socket> -o ControlPersist=30m dayo`, with a socket path you can reach), then run commands with `ssh -S <socket> -o BatchMode=yes dayo`.
- When `dayo` is off the network, ask the user to start the serial console from `hosts/dayo/README.md` inside tmux (`tmux -S <socket> new -s dayo '<picocom command>'`) and log in; drive it with `tmux send-keys -l` and read it with `tmux capture-pane`.
- The user types sudo passwords. Read `hosts/dayo/README.md` before rebooting `dayo`, and confirm reboots first: the household loses internet until it is back.

## Validation

- Always: `nix flake check --all-systems` (read-only; treefmt is checked, not applied). Run `nix fmt` to fix formatting.
- Desktop or system changes: also `nh os build -H desuwa`.
- Refactors meant to preserve behavior: also `nix run .#diff-config -- <base-rev>` (default `HEAD`); every output must report `same`. For intended changes, check that its `nix-diff` output touches only what you meant to change.
- Changes to the portable shell or the Home Manager modules it uses: also check that its tools still read their configuration (see `docs/portable.md`).
- Run long commands (`nix flake check`, `nh os build`, `diff-config`) as background tasks where the agent harness supports them, rather than blocking in the foreground.

## Documentation

Document lasting architecture, ownership, edit locations, and workflows, along with the decisions, verified findings, failed attempts, and open questions behind them. Omit details already clear from code. State each fact in one place:

- `README.md`: overview, hosts, and an index only.
- `docs/architecture.md`: layout, profiles, ownership, where to edit.
- `docs/security.md`: update it when changing secrets, SSH, YubiKey use, or `dayo`'s exposure.
- `docs/install.md`: host installation; `docs/portable.md`: the portable shell.
- `hosts/<host>/README.md`: that host's operations; module-local notes next to the module (for example `modules/theme/README.md`).
