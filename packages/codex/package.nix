{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  bubblewrap,
}:

let
  sources = lib.importJSON ./sources.json;
  target =
    {
      x86_64-linux = "x86_64-unknown-linux-musl";
      aarch64-linux = "aarch64-unknown-linux-musl";
    }
    .${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "codex";
  inherit (sources) version;

  src = fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${sources.version}/codex-package-${target}.tar.gz";
    hash = sources.hashes.${target};
  };

  sourceRoot = ".";

  nativeBuildInputs = [ makeWrapper ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  # codex locates its helpers from the canonical path of the running executable,
  # in a directory named bin/ whose parent holds codex-package.json. The
  # background server is installed by copying that whole tree into CODEX_HOME.
  installPhase = ''
    runHook preInstall
    install -d $out/libexec/codex $out/bin
    cp -r bin codex-path codex-resources codex-package.json $out/libexec/codex
    # The voice runtime is linked against glibc's /lib64/ld-linux-x86-64.so.2.
    # Its presence alone makes the TUI offer a voice mode that cannot start.
    rm -rf $out/libexec/codex/codex-resources/voice
    makeWrapper $out/libexec/codex/bin/codex $out/bin/codex \
      --prefix PATH : ${lib.makeBinPath [ bubblewrap ]}
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME=$TMPDIR
    test "$($out/bin/codex --version)" = "codex-cli ${sources.version}"
    for file in bin/codex bin/codex-code-mode-host codex-path/rg codex-resources/bwrap; do
      test -x $out/libexec/codex/$file
    done
    runHook postInstallCheck
  '';

  meta = {
    description = "OpenAI Codex CLI";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    mainProgram = "codex";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
