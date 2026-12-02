# karukan

[karukan](https://github.com/togatoga/karukan) is a Japanese input method with
neural kana-kanji conversion (llama.cpp) and the only one fcitx5 offers on the
desktop hosts. `system.nix` adds the addon and seeds the fcitx5 profile with
karukan as the default; `home.nix` writes `~/.config/karukan-im/config.toml`.

## Decisions

- Default since December 2026, replacing Mozc (`fcitx5-mozc-ut`), which was
  removed rather than kept as a fallback: after the trial its conversion was
  judged more accurate than Mozc's, live conversion removes the need to pick
  candidates, and Mozc was never needed again.
- The default lives in fcitx5's system profile (`/etc/xdg/fcitx5/profile`),
  not a Home Manager file: fcitx5 rewrites its user profile, and an existing
  one wins, so hosts that already ran fcitx5 keep their own profile.
- Meltype (checked December 2026, 1.7.1) was not adopted: its Linux build is a
  preview without a Nix package, its fcitx5 addon is built for other
  distributions' fcitx5, its conversion (Mozc plus the Zenzai model) has no
  clear edge over karukan, and its main feature, switching between Japanese and
  English without the 半角/全角 key, matters little on a US layout.
- Packaged here instead of using a third-party flake: the only one,
  yuko1101/karukan-nix, had one star and no commit since July 2026, and a
  trial should not add a flake input. Also considered in November 2026:
  hazkey (upstream inactive since March 2026, needs Swift 6.1) and
  hazkey-community (one developer, several releases a week, rpm/deb only).
- Pinned to a commit on `main`: the only release, v0.1.0 (February 2026), lacks
  most of the documented features. Update `rev` and both hashes together.
- The system dictionary is the prebuilt `dict.tgz` of the v0.1.0 release,
  installed in the package and set as the default `dict_path`. Verified: its
  KRKN format version (1) is unchanged on the pinned commit.
- The default models (jinen-v2-small and jinen-v2-xsmall, Q8_0, about
  150 MB) are packaged, pinned to a Hugging Face commit, and set as local paths
  in the default config, so no host downloads them on first start. Update the
  commits and hashes together; `--replace-fail` breaks the build if upstream
  renames the default model entries. Verified on the packaged addon: with no
  network and an empty `HOME`, both models load from the store and convert,
  and nothing is written to `~/.cache/huggingface`, while the unpackaged build
  tried to download them.
- Learning is capped at 8-character surfaces (`[learning] max_surface_chars`,
  default 50). Live conversion commits whole clauses, and the learning cache
  ranks above the model and offers prefix matches, so learned one-off
  sentences, misconversions included, kept appearing as the first candidate.
  In the November 2026 cache (552 entries), surfaces of 9 or more characters
  were almost all clause fragments, while 8 and under still held reusable
  phrases such as 音楽再生ツール. Verified in the source: the cap applies only
  when recording, not when loading `learning.tsv`, so entries learned before
  the cap stay until removed (`Ctrl+Backspace` on the candidate, or by editing
  the file while fcitx5 is stopped, since karukan rewrites it from memory).
- Built for x86-64-v3; see the comment in `package.nix`. Verified: the addon
  contains AVX2/FMA instructions.

## Open

- Not yet tested on a fresh host whether the system profile makes karukan the
  default.
- Not yet checked how fcitx5 treats the `mozc` entry left in existing user
  profiles now that Mozc is gone; removing it in fcitx5's configuration is
  harmless either way.
