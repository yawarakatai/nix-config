{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  rustPlatform,
  cargo,
  rustc,
  cmake,
  kdePackages,
  pkg-config,
  fcitx5,
  libxkbcommon,
  aws-lc,
  oniguruma,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "fcitx5-karukan";
  # v0.1.0 (February 2026) predates most features; main is where releases are cut from.
  version = "0.1.0-unstable-2026-11-21";

  src = fetchFromGitHub {
    owner = "togatoga";
    repo = "karukan";
    rev = "2f0a00a1802538b668e11b49760d4a97f717b637";
    hash = "sha256-Qkubj92MZM7EfoWJKg0mCCrPDxNWkjz/YYsEa7Fs6JY=";
  };

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src;
    hash = "sha256-ZsO9FZ2GotgsoB9Nb9mSqZzGCIkfc3tX5XUWv5rqzFg=";
  };

  # The IME ships no system dictionary and runs without one, with a much
  # smaller vocabulary. This is the prebuilt SudachiDict build its docs point
  # to; its KRKN format version is unchanged on main.
  dict = fetchurl {
    url = "https://github.com/togatoga/karukan/releases/download/v0.1.0/dict.tgz";
    hash = "sha256-8ZTSUmv4JmIrxbr3wH51Ja2b3i3GOJbNkpBFKDpK7M0=";
  };

  # The default main and light models, which karukan would otherwise download
  # from Hugging Face on first start, pinned to a repository commit. Both
  # repositories ship the same tokenizer.json.
  modelSmall = fetchurl {
    url = "https://huggingface.co/togatogah/jinen-v2-small.gguf/resolve/3461d0573ab447985badde3174165b967d06076c/jinen-v2-small-Q8_0.gguf";
    hash = "sha256-IV/lpRP//cfJVwqL8a1FQ52A3H2ysvQ6HFXyj/yfupk=";
  };
  modelXsmall = fetchurl {
    url = "https://huggingface.co/togatogah/jinen-v2-xsmall.gguf/resolve/3910fd01bf4ba86eca89617f18db9b0c1c5b2283/jinen-v2-xsmall-Q8_0.gguf";
    hash = "sha256-vHWgJRK9uypHhv7CgaV9TVisPC8RjDopwqm0HypImLc=";
  };
  tokenizer = fetchurl {
    url = "https://huggingface.co/togatogah/jinen-v2-small.gguf/resolve/3461d0573ab447985badde3174165b967d06076c/tokenizer.json";
    hash = "sha256-R3yRp4i/l+ftmTpEQc+yxNYAM+UFreF9bDZ7wJ7W5ro=";
  };

  # The embedded default config is merged under the user's config.toml, so
  # pointing it at the store keeps dict_path and the models overridable there.
  # A local model path needs tokenizer.json in the same directory.
  postPatch = ''
    substituteInPlace karukan-im/core/config/default.toml \
      --replace-fail '[conversion]' "[conversion]
    dict_path = \"$out/share/karukan/dict.bin\"" \
      --replace-fail 'jinen-v2-small-q8 = { repo = "togatogah/jinen-v2-small.gguf", filename = "jinen-v2-small-Q8_0.gguf" }' \
        "jinen-v2-small-q8 = \"$out/share/karukan/models/jinen-v2-small/jinen-v2-small-Q8_0.gguf\"" \
      --replace-fail 'jinen-v2-xsmall-q8 = { repo = "togatogah/jinen-v2-xsmall.gguf", filename = "jinen-v2-xsmall-Q8_0.gguf" }' \
        "jinen-v2-xsmall-q8 = \"$out/share/karukan/models/jinen-v2-xsmall/jinen-v2-xsmall-Q8_0.gguf\""
  '';

  # CMake drives the cargo build of the Rust library from the workspace root.
  cmakeDir = "../karukan-im/fcitx5/fcitx5-addon";
  # A set RUSTFLAGS replaces the addon's default target-cpu=native, which
  # would tie the binary to the build machine. llama-cpp-sys-2 passes the
  # same -march to llama.cpp; without one it builds for baseline SSE2 and
  # infers much slower. Every desktop host supports x86-64-v3 (AVX2, FMA);
  # a host without it would crash fcitx5 when the addon loads.
  env.RUSTFLAGS = "-C target-cpu=x86-64-v3";

  nativeBuildInputs = [
    cmake
    kdePackages.extra-cmake-modules
    pkg-config
    cargo
    rustc
    rustPlatform.cargoSetupHook
    rustPlatform.bindgenHook
  ];

  buildInputs = [
    fcitx5
    libxkbcommon
    # cargoSetupHook makes aws-lc-sys and onig_sys link these instead of vendored copies.
    aws-lc
    oniguruma
  ];

  postInstall = ''
    mkdir -p $out/share/karukan
    tar -xzf $dict -C $out/share/karukan dict.bin
    install -Dm444 $modelSmall $out/share/karukan/models/jinen-v2-small/jinen-v2-small-Q8_0.gguf
    install -Dm444 $modelXsmall $out/share/karukan/models/jinen-v2-xsmall/jinen-v2-xsmall-Q8_0.gguf
    for m in small xsmall; do
      install -Dm444 $tokenizer $out/share/karukan/models/jinen-v2-$m/tokenizer.json
    done
  '';

  meta = {
    description = "Japanese input method for fcitx5 with neural kana-kanji conversion";
    homepage = "https://github.com/togatoga/karukan";
    license = with lib.licenses; [
      mit
      asl20
    ];
    platforms = [ "x86_64-linux" ];
  };
})
