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

Choose checks based on the change. Passing the applicable lightweight checks is sufficient to commit.

- For documentation and agent instructions, review the diff and run `git diff --check`.
- For small Nix edits, check syntax and formatting on the changed files.
- For behavior changes, also evaluate the affected settings and run focused tests. For portable shell changes, check the affected tools as described in [docs/portable.md](docs/portable.md).
- For refactors, compare the affected outputs with the base revision. Verify that only intended differences remain.
- Reserve full checks, system builds and expensive comparisons (including `nix flake check --all-systems`, `nh os build` and the full `diff-config` run) for explicit user requests.
- Run heavy jobs one at a time. On nanodesu, use `--max-jobs 1 --cores 1` for Nix builds unless the user requests different limits.
- Report the checks performed and any relevant checks left unrun.

## Documentation

Document lasting architecture, ownership, edit locations, and workflows, along with the decisions, verified findings, failed attempts, and open questions behind them. Omit details already clear from code. State each fact in one place:

- `README.md`: overview, hosts, and an index only.
- `docs/architecture.md`: layout, profiles, ownership, where to edit.
- `docs/security.md`: update it when changing secrets, SSH, YubiKey use, or `dayo`'s exposure.
- `docs/install.md`: host installation; `docs/portable.md`: the portable shell.
- `hosts/<host>/README.md`: that host's operations; module-local notes next to the module (for example `modules/theme/README.md`).
