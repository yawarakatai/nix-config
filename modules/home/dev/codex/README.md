# Codex CLI

The desktop Home Manager profile installs the official OpenAI standalone
release. The pinned nixpkgs had Codex 0.174.0 when this aspect was added; the
upstream 0.177.4 release includes `gpt-6.3-astra` in its bundled model catalog.
Update the version and both archive hashes in `package.nix` from the
[latest stable release](https://github.com/openai/codex/releases/latest), or
switch back to `pkgs.codex` once nixpkgs ships the required version. Keep the
upstream bundle layout so the CLI can discover its companion tools.

Run `codex login` if needed, then `codex -m gpt-6.3-astra`. Credentials and
model choice stay local. The bundled catalog confirms the model ID. Access
depends on the account.

Home Manager links the shared instructions as `~/.codex/AGENTS.md` and merges
the settings in `default.nix` into a writable `~/.codex/config.toml` at
activation. Declared keys win. Other keys, including project trust and TUI
state, survive. Removing a declaration also requires deleting the old key
from the local file. Start a new session to pick up changes.

The interactive CLI skips automatic startup of the shared background server.
In 0.177.4 the GCP sign-in wizard requires embedded mode, so attempting
automatic startup can produce a warning on every launch. This setting
leaves the sign-in wizards available.

Scroll directly in chat with `Ctrl+Alt+i` / `Ctrl+Alt+e` for single rows or
`Ctrl+Alt+y` / `Ctrl+Alt+u` for half pages in Ghostty. These send `PageUp` /
`PageDown` to any foreground application. `Ctrl+t` toggles command details and
keeps the composer focused. In 0.177.4 only unmodified page keys use pager
movement bindings in chat. The other pager shortcuts apply in separate
views such as static help.

Ghostty's `Alt+s` opens a snapshot in a new Helix tab. Close it with
`Space q` to return to the terminal. The snapshot includes normal shell
history. On the alternate screen only the visible output is available,
so scroll to the desired part of the conversation in Codex first.

[Auto-review](https://learn.chatgpt.com/docs/sandboxing/auto-review) handles
requests such as writing Nix cache locks outside the workspace. It can use
additional model calls and deny requests. Set `approvals_reviewer` to
`"user"` for manual review. Keep the workspace sandbox enabled.

The app server on desuwa warned when it had to fall back to the bundled
bubblewrap. Putting the Nixpkgs binary on PATH cleared the startup warning.
