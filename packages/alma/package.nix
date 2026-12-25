{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  patchelf,
  unzip,
  wrapGAppsHook3,
  alsa-lib,
  atk,
  cairo,
  fontconfig,
  gdk-pixbuf,
  glib,
  glib-networking,
  gsettings-desktop-schemas,
  gtk-layer-shell,
  gtk3,
  harfbuzz,
  libX11,
  libXScrnSaver,
  libXtst,
  libayatana-appindicator,
  libdbusmenu,
  libdbusmenu-gtk3,
  libepoxy,
  libglvnd,
  libgcc,
  libpulseaudio,
  libsecret,
  libsoup_3,
  pango,
  webkitgtk_4_1,
}:

let
  sources = lib.importJSON ./sources.json;
  platform =
    {
      x86_64-linux = "linux-x64";
      aarch64-linux = "linux-arm64";
    }
    .${stdenv.hostPlatform.system};

  runtimeLibs = [
    alsa-lib
    atk
    cairo
    fontconfig
    gdk-pixbuf
    glib
    gtk-layer-shell
    gtk3
    harfbuzz
    libX11
    libXScrnSaver
    libXtst
    libayatana-appindicator
    libdbusmenu
    libdbusmenu-gtk3
    libepoxy
    libglvnd
    libpulseaudio
    libsecret
    libsoup_3
    pango
    webkitgtk_4_1
  ];
in
stdenv.mkDerivation {
  pname = "alma";
  inherit (sources) version;

  src = fetchurl {
    url = "https://github.com/yetone/alma-releases/releases/download/v${sources.version}/alma-${sources.version}-${platform}.zip";
    hash = sources.hashes.${platform};
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    patchelf
    unzip
    wrapGAppsHook3
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    libgcc
    glib-networking
    gsettings-desktop-schemas
  ]
  ++ runtimeLibs;

  autoPatchelfIgnoreMissingDeps = [
    "libc.musl-x86_64.so.1"
    "libc.musl-aarch64.so.1"
  ];

  sourceRoot = "Alma";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/alma $out/bin $out/share/applications
    mkdir -p $out/share/icons/hicolor/256x256/apps $out/share/icons/hicolor/512x512/apps
    mkdir -p $out/share/doc/alma
    cp -a ./. $out/lib/alma/

    install -Dm644 alma.desktop $out/share/applications/alma.desktop
    substituteInPlace $out/share/applications/alma.desktop \
      --replace-fail 'Exec=alma %U' 'Exec=${placeholder "out"}/bin/alma %U'
    install -Dm644 alma.png $out/share/icons/hicolor/512x512/apps/alma.png
    install -Dm644 alma-256x256.png $out/share/icons/hicolor/256x256/apps/alma.png
    install -Dm644 THIRD_PARTY_NOTICES.md $out/share/doc/alma/THIRD_PARTY_NOTICES.md

    runHook postInstall
  '';

  preFixup = ''
    export PATH=${lib.makeBinPath [ patchelf ]}:$PATH
  '';

  # alma loads GTK/WebKit and other GUI libraries with purego dlopen, so they are not in DT_NEEDED.
  postFixup = ''
    makeWrapper $out/lib/alma/alma $out/bin/alma \
      "''${gappsWrapperArgs[@]}"
    ${lib.getExe' patchelf "patchelf"} --set-rpath ${lib.makeLibraryPath runtimeLibs} $out/lib/alma/alma
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME=$TMPDIR
    $out/bin/alma --self-test
    runHook postInstallCheck
  '';

  meta = {
    description = "AI agent harness and GUI client for herdr";
    homepage = "https://github.com/yetone/alma";
    license = lib.licenses.mit;
    mainProgram = "alma";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
