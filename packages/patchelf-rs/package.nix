{
  lib,
  stdenv,
  fetchurl,
}:

let
  sources = lib.importJSON ./sources.json;
  platform =
    {
      x86_64-linux = "x86_64";
      aarch64-linux = "aarch64";
    }
    .${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "patchelf-rs";
  inherit (sources) version;

  src = fetchurl {
    url = "https://github.com/asp345/patchelf-rs/releases/download/v${sources.version}/patchelf-rs-${sources.version}-${platform}.tar.gz";
    hash = sources.hashes.${platform};
  };

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a bin share $out/
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/patchelf --version | grep -F "${sources.version}"
    runHook postInstallCheck
  '';

  meta = {
    description = "Unofficial fork of patchelf, rewritten in Rust";
    homepage = "https://github.com/asp345/patchelf-rs";
    license = lib.licenses.gpl3Plus;
    mainProgram = "patchelf";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
