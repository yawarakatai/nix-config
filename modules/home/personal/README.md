# Personal workspace

`Mod+T` toggles Ghostty's Quick Terminal. Its first Zsh starts Codex in
`~/.personal`. Hiding the terminal keeps the current conversation open.
Quit Codex to use the shell in the same directory, for example to run
`claude`. Both clients read [the same instructions](instructions.md).
Only saved documents carry over to another device or client.

Home Manager creates the directories and manages the instruction and ignore
files. Write personal data directly in the workspace, outside the Nix store.
The `personal` folder in [Syncthing](../../syncthing/home.nix) uses the same
peers as `sync`. Accept the separate share on the phone to use it there.
Changes propagate when peers connect. Check for Sync conflicts before
editing the same note on another machine.

Only [desuwa](../../../hosts/desuwa/home/default.nix) initializes Git.
Review changes there with `git -C ~/.personal status` and commit selected
files manually. No job snapshots notes. Syncthing propagates deletions too.
