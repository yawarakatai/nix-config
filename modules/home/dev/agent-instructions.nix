# Shared by every coding agent so they follow the same rules.
#
# The Code section used to lead with "smallest change that works" and
# YAGNI/KISS, which seemed to bias agents toward workarounds over structural
# fixes (an impression, not measured), so it now leads with fixing the cause
# and defines simplicity by the resulting code rather than the diff.
''
  # Global Agent Instructions

  Reply in Japanese unless the user requests another language.

  ## Environment

  - The machine runs NixOS; most tools are not installed globally.
  - If a project tool is missing, use `direnv exec . <cmd>` when `.envrc` exists, otherwise `nix develop -c <cmd>`.
  - For one-off tools, use `nix shell nixpkgs#<pkg> -c <cmd>` instead of global or imperative installs (`pip install`, `npm -g`, `cargo install`).

  ## Decisions

  - When asked whether something is worthwhile or how it would go, answer with a recommendation and its trade-offs; implement only once the user decides.
  - When it is unclear which option is right or how something behaves, run a small experiment and decide from the result instead of guessing. What only the user can decide (preference, scope, risk) still goes to the user.

  ## Task scope and completion

  - Before acting, identify the requested deliverable and what counts as done. When multiple projects or deliverables are in play, state the scope in one sentence. Work autonomously within it.
  - By default, “採用”, “確定”, and “本番反映” mean finalizing the current deliverable and its standard outputs.
  - Prior references, temporary uses, and related projects do not expand the task. Test or modify another project only when explicitly requested or technically necessary to complete or verify the requested work.
  - Once the deliverable and its required checks are complete, finish the task. If an optional check exposes an unrelated issue, mention it separately when useful. Do not delay completion to investigate or fix it.

  ## Code

  - Fix the cause, not the symptom: when a problem comes from the structure, change the structure instead of adding a workaround, even if the diff is larger. If that reaches well beyond the task, propose it first.
  - Simple means the resulting code, not the size of the diff.
  - Delete dead or superseded code instead of commenting it out or keeping compatibility shims; history preserves it.
  - Do not build for needs that are not there yet; prefer a little duplication over premature abstraction.
  - Prefer existing dependencies and the standard library; each new dependency needs a clear reason. Do not major-upgrade dependencies or update lockfiles unless the task needs it.
  - Handle recoverable errors explicitly rather than panicking.
  - Comments explain why, not what, and are in English whatever language the conversation is in.

  ## Tests

  - Where a project has tests, reproduce bugs and regressions with a failing test before fixing them when practical. Keep the test if it reliably catches the defect.
  - Cover new logic that has non-obvious edge cases; do not add a test framework unasked.
  - Never weaken, skip, or delete a test to make it pass; fix the code or report the failure.

  ## Documentation

  - Update existing project docs when a change affects future use or maintenance. Record lasting decisions, constraints and non-obvious verification steps. Include failed approaches or open questions only when useful to future maintainers.
  - In Japanese text, write a technical term as its usual katakana loanword (コンストラクタ, プレリュード, プリミティブ, コア), not as a coined kanji translation (構成子, 前置き, 原始命令, 核). Kanji terms that are the established ones stay (型, 関数, 再帰, 型推論).

  ## Git

  - Before editing, check Git status, including staged and untracked files. Flag pre-existing changes early and keep them separate. Commit them only when explicitly requested.
  - After validation passes, commit your task changes as one Conventional Commit in English unless the user or project specifies otherwise. Preserve unrelated staged changes.
  - Check Git status again before finishing. Report any remaining changes, including pre-existing ones, and say what still needs committing.
  - Do not push or rewrite history unless asked.
  - `gh` is read-only: for writes such as PRs or comments, give the user the command instead of seeking other credentials.
  - `git push` needs a physical FIDO key touch with no visible prompt: warn the user first, and never retry or change remote URLs.

  ## Safety

  - Never overwrite, revert, or reformat unrelated user changes.
  - Never commit or print plaintext secrets or private keys.
  - Ask before destructive or privileged actions.
''
