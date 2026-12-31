# Personal workspace

`Mod+T` toggles Ghostty's Quick Terminal on the display under the mouse
pointer. Its first Zsh starts Codex in `~/.personal` with GPT-6.2 Sol at
low reasoning effort. These flags apply only to this launcher.
Hiding the terminal keeps the conversation open.
Quit Codex to use the shell in the same directory.

Home Manager creates the workspace directories. The regular `.gitignore`
syncs with the notes and excludes `/.stignore`, `/.stfolder` and
`/.stversions`. Syncthing keeps each device's `.stignore` local.

Edit `~/.personal/AGENTS.md` directly. It syncs with the notes, so changing
how assistants record and resume conversations requires no Nix rebuild.
Only saved files carry over. Ask clients that do not load `AGENTS.md`
automatically to read it first.

The `personal` folder in [Syncthing](../../syncthing/home.nix) uses the same
peers as `sync`. Accept the separate share on the phone to use it there.
Changes propagate when peers connect. Check for sync conflicts before
editing the same note on another machine.

Git metadata syncs with the notes, as it does in `~/sync`. Let Syncthing
finish before running Git commands that change the repository or working
tree on another device. Syncthing propagates deletions too.

## Migrating from managed instructions

Older generations link `AGENTS.md` and `CLAUDE.md` into the Nix store and
exclude them from sync. Reactivating one can move a local edit to
`AGENTS.md.backup` and restore the old links.

1. Keep a copy of the latest instructions. Activate the updated configuration
   on the originating device and verify that both managed links are gone.
2. If `AGENTS.md` is missing, restore it from the verified copy. If sync
   already supplied a file, compare the two before merging any changes.
3. Activate the updated configuration on the other devices and let Syncthing
   deliver `AGENTS.md`. Verify it is a regular file before starting a new chat.

## Sharing the existing Git history

Activate the updated Home Manager configuration on desuwa first, then
on the receiving computers. Pause Git writes until Syncthing finishes.
Activation clears the old local `.stignore` only if it is a regular file
containing exactly the original `.git` line. It leaves custom rules and
symlinks alone. On receivers, an existing `.git` also blocks migration
to avoid merging independent histories.

Check any skipped files manually. Verify the repository on desuwa before
removing a custom exclusion on a receiver. On each computer compare
`git -C ~/.personal rev-parse HEAD` with desuwa and check
`git -C ~/.personal status --short`. Never initialize a second repository.
