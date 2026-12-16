{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

let
  sources = lib.importJSON ./sources.json;
  platform =
    {
      x86_64-linux = "linux-x64";
      aarch64-linux = "linux-arm64";
    }
    .${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "antigravity-cli";
  inherit (sources) version;

  src = fetchurl {
    url = sources.urls.${platform};
    hash = sources.hashes.${platform};
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  buildInputs = [ stdenv.cc.cc.lib ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 antigravity $out/libexec/antigravity
    install -d $out/bin
    # --disable-telemetry is only defined on the acp subcommand; the root
    # command rejects it when a subcommand is present.
    cat > $out/bin/agy <<EOF
    #!${stdenv.shell}
    export AGY_CLI_DISABLE_AUTO_UPDATE=true
    if [ "\''${1-}" = acp ]; then
      shift
      exec $out/libexec/antigravity acp --disable-telemetry "\$@"
    fi
    exec $out/libexec/antigravity "\$@"
    EOF
    chmod +x $out/bin/agy
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME=$TMPDIR $out/bin/agy --version | grep -F "${sources.version}"
    HOME=$TMPDIR $out/bin/agy acp --help 2>&1 | grep -F -- '--disable-telemetry'
    runHook postInstallCheck
  '';

  meta = {
    description = "Antigravity CLI";
    homepage = "https://antigravity.google/docs/cli/reference";
    license = lib.licenses.unfree;
    mainProgram = "agy";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
