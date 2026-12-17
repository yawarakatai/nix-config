# Personal workspace

`Mod+T` toggles Ghostty's Quick Terminal. Its first Zsh starts Codex in
`~/.personal` with GPT-6.2 Sol at low reasoning effort. These flags apply
only to this launcher. Hiding the terminal keeps the conversation open.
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

Use the existing repository on desuwa as the source. Check its Git status
and commit history, and verify that other devices have no independent
repository before changing any ignore rules. Pause Git writes during the
migration. Activate the new Home Manager configuration before editing the
local ignore files so an older configuration cannot seed the exclusion again.

1. Remove the `.git` rule from desuwa's `.stignore`, keeping other rules,
   and rescan the personal folder.
2. Remove the exclusion on each receiving device and wait for sync to finish.
   Let Syncthing deliver the existing repository.
3. On each computer, compare `git -C ~/.personal rev-parse HEAD` with
   desuwa and check `git -C ~/.personal status --short`.
