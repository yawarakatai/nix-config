# Personal workspace

`Mod+T` toggles Ghostty's Quick Terminal. Its first Zsh starts Codex in
`~/.personal` with GPT-6.2 Sol at low reasoning effort. These flags apply
only to this launcher. Hiding the terminal keeps the conversation open.
Quit Codex to use the shell in the same directory.

Home Manager creates the directories and seeds a missing `.stignore` with
`.git` before desuwa initializes Git. Syncthing keeps this file local.
Keep the Git exclusion on every device. Subsequent activations preserve
local edits. The regular `.gitignore` syncs with the notes and excludes
`/.stignore`, `/.stfolder` and `/.stversions`.

Edit `~/.personal/AGENTS.md` directly. It syncs with the notes, so changing
how assistants record and resume conversations requires no Nix rebuild.
Only saved files carry over. Ask clients that do not load `AGENTS.md`
automatically to read it first.

The `personal` folder in [Syncthing](../../syncthing/home.nix) uses the same
peers as `sync`. Accept the separate share on the phone to use it there.
Changes propagate when peers connect. Check for sync conflicts before
editing the same note on another machine.

Only [desuwa](../../../hosts/desuwa/home/default.nix) initializes Git.
Review changes there with `git -C ~/.personal status` and commit selected
files manually. No job snapshots notes. Syncthing propagates deletions too.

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

## Migrating the ignore files

Pause the personal folder before switching a device with an existing Git
repository so a scan cannot see Git metadata while the old links disappear.
After activation, check that `.stignore` is a regular file containing `.git`.
On the first device, save the three exclusions above in `.gitignore`, one
per line. On other devices let it arrive through sync. Resume the folder
and verify the active ignore patterns. If the old patterns persist after a
scan, restart Syncthing. This was necessary on nanodesu after replacing a
Home Manager link.
