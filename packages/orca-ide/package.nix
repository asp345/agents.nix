{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  buildFHSEnv,
  makeWrapper,
}:

let
  sources = lib.importJSON ./sources.json;
  arch =
    {
      x86_64-linux = "amd64";
      aarch64-linux = "arm64";
    }
    .${stdenvNoCC.hostPlatform.system};

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "orca-ide-unwrapped";
    inherit (sources) version;

    src = fetchurl {
      url = "https://github.com/stablyai/orca/releases/download/v${sources.version}/orca-ide_${sources.version}_${arch}.deb";
      hash = sources.hashes.${arch};
    };

    nativeBuildInputs = [ dpkg ];
    unpackPhase = ''
      runHook preUnpack
      dpkg-deb --extract "$src" .
      runHook postUnpack
    '';

    dontConfigure = true;
    dontBuild = true;
    # Orca verifies the bundled runtime and helper files against its release manifest.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib"
      mv opt/Orca "$out/lib/orca-ide"
      mv usr/share "$out/share"
      runHook postInstall
    '';
  };

  app = "${unwrapped}/lib/orca-ide";
in
buildFHSEnv {
  pname = "orca-ide";
  inherit (sources) version;

  runScript = "env";
  dieWithParent = false;
  nativeBuildInputs = [ makeWrapper ];

  targetPkgs =
    pkgs: with pkgs; [
      alsa-lib
      at-spi2-core
      cairo
      cups
      dbus
      expat
      fontconfig
      gdk-pixbuf
      glib
      gobject-introspection-unwrapped
      gsettings-desktop-schemas
      gtk3
      libgbm
      libglvnd
      libnotify
      libpulseaudio
      libsecret
      libxcb
      libx11
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxkbcommon
      libxrandr
      libxscrnsaver
      libxtst
      nspr
      nss
      pango
      (python3.withPackages (ps: [ ps.pygobject3 ]))
      systemdLibs
      xclip
      xdg-utils
      xdotool
      xvfb
    ];

  profile = ''
    export GI_TYPELIB_PATH="/usr/lib/girepository-1.0''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
  '';

  extraInstallCommands = ''
    mkdir -p "$out/libexec" "$out/share/applications"
    mv "$out/bin/orca-ide" "$out/libexec/orca-ide-fhs"
    makeWrapper "$out/libexec/orca-ide-fhs" "$out/bin/orca-ide" \
      --add-flags ${app}/resources/bin/orca-ide
    makeWrapper "$out/libexec/orca-ide-fhs" "$out/bin/orca-ide-desktop" \
      --add-flags ${app}/orca-ide

    cp "${unwrapped}/share/applications/orca-ide.desktop" "$out/share/applications/"
    substituteInPlace "$out/share/applications/orca-ide.desktop" \
      --replace-fail 'Exec=/opt/Orca/orca-ide ' "Exec=$out/bin/orca-ide-desktop "
    ln -s "${unwrapped}/share/icons" "$out/share/icons"
  '';

  meta = {
    description = "Desktop IDE and command-line interface for running coding agents in parallel";
    homepage = "https://github.com/stablyai/orca";
    license = lib.licenses.mit;
    mainProgram = "orca-ide";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
