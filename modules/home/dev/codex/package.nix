{
  lib,
  stdenv,
  fetchurl,
  patchelf,
  zstd,
}:

let
  version = "0.180.0";
  platform =
    {
      x86_64-linux = {
        target = "x86_64-unknown-linux-musl";
        hash = "sha256-3Ml6vAo29XfJcF+ZBuP9+wQVYTidrPHh7Rjj8J8BKKE=";
      };
      aarch64-linux = {
        target = "aarch64-unknown-linux-musl";
        hash = "sha256-WDk7d7W5boz9txPAleAi0diugw6ySk/shX5d46HZ/Bo=";
      };
    }
    .${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "codex";
  inherit version;

  src = fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-${platform.target}.tar.zst";
    inherit (platform) hash;
  };

  nativeBuildInputs = [
    patchelf
    zstd
  ];
  dontUnpack = true;
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    # Codex discovers its helpers and resources relative to the executable.
    tar --zstd -xf "$src" -C "$out"
    # The voice host uses glibc even in the musl CLI bundle.
    patchelf --set-interpreter "$(< "$NIX_CC/nix-support/dynamic-linker")" \
      "$out/codex-resources/voice/bin/codex-voice-host"
    runHook postInstall
  '';

  doInstallCheck = stdenv.buildPlatform.canExecute stdenv.hostPlatform;
  installCheckPhase = ''
    runHook preInstallCheck
    test "$("$out/bin/codex" --version)" = "codex-cli ${version}"
    runHook postInstallCheck
  '';

  meta = {
    description = "OpenAI Codex CLI from the official standalone release";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "codex";
  };
}
