# Codex CLI

The desktop Home Manager profile installs the official OpenAI standalone
release. The pinned nixpkgs had Codex 0.174.0 when this aspect was added; the
upstream 0.177.4 release includes `gpt-6.3-astra` in its bundled model catalog.
Update the version and both archive hashes in `package.nix` from the
[latest stable release](https://github.com/openai/codex/releases/latest), or
switch back to `pkgs.codex` once nixpkgs ships the required version. Keep the
upstream bundle layout so the CLI can discover its companion tools.

Run `codex login` if needed, then `codex -m gpt-6.3-astra`. The module leaves
`~/.codex` alone: it neither manages credentials nor changes the default model.
The bundled catalog confirms the model ID; account-side access is separate.

On `desuwa`, the packaged CLI reported 0.177.4, its app server returned the model
in `model/list` with an isolated `CODEX_HOME`, and `codex sandbox` ran a local
command with the bundled bubblewrap. The app server warns when `bwrap` is not
on `PATH`, but falls back to that bundled binary. No authenticated model
request was made. `nh os build -H desuwa` succeeded, and `diff-config`
showed the Codex addition on the three desktops with `dayo` and the portable
shell unchanged.
