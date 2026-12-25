{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  patchelf,
  libgcc,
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
  pname = "alma-server";
  inherit (sources) version;

  src = fetchurl {
    url = "https://github.com/yetone/alma-releases/releases/download/v${sources.version}/alma-server-${sources.version}-${platform}.tar.gz";
    hash = sources.hashes.${platform};
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    patchelf
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    libgcc
  ];

  autoPatchelfIgnoreMissingDeps = [
    "libc.musl-x86_64.so.1"
    "libc.musl-aarch64.so.1"
  ];

  sourceRoot = "alma-server-${sources.version}-${platform}";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  preFixup = ''
    export PATH=${lib.makeBinPath [ patchelf ]}:$PATH
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/alma-server $out/bin
    cp -a ./. $out/lib/alma-server/

    makeWrapper $out/lib/alma-server/bin/alma-server $out/bin/alma-server \
      --set ALMA_AUTO_UPDATE 0

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME=$TMPDIR
    $out/bin/alma-server --version | grep -F "${sources.version}"
    runHook postInstallCheck
  '';

  meta = {
    description = "Headless Alma server";
    homepage = "https://github.com/yetone/alma";
    license = lib.licenses.mit;
    mainProgram = "alma-server";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
