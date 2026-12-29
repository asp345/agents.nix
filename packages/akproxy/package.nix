{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpm_12,
  pnpmConfigHook,
  pnpmBuildHook,
  nodejs,
  buildGoModule,
}:

let
  sources = lib.importJSON ./sources.json;
  pnpm = pnpm_12;

  src = fetchFromGitHub {
    owner = "aghub-app";
    repo = "akproxy";
    tag = "v${sources.version}";
    hash = sources.srcHash;
  };

  pnpmDeps = fetchPnpmDeps {
    pname = "akproxy-frontend";
    inherit (sources) version;
    inherit src pnpm;
    sourceRoot = "${src.name}/frontend";
    fetcherVersion = 5;
    hash = sources.pnpmDepsHash;
  };

  frontend = stdenv.mkDerivation {
    pname = "akproxy-frontend";
    inherit (sources) version;
    inherit src pnpmDeps;

    nativeBuildInputs = [
      nodejs
      pnpm
      pnpmConfigHook
      pnpmBuildHook
    ];

    pnpmRoot = "frontend";

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r frontend/dist $out/dist
      runHook postInstall
    '';
  };
in
buildGoModule {
  pname = "akproxy";
  inherit (sources) version;
  inherit src;

  vendorHash = sources.vendorHash;
  deleteVendor = true;
  tags = [
    "server"
    "gtk3"
  ];
  subPackages = [ "." ];
  ldflags = [
    "-s"
    "-w"
    "-X"
    "main.version=${sources.version}"
  ];

  env.CGO_ENABLED = 0;

  postConfigure = ''
    rm -rf frontend/dist
    cp -r ${frontend}/dist frontend/dist
  '';

  passthru = {
    inherit frontend pnpmDeps;
  };

  meta = {
    description = "Local proxy for coding agent subscriptions (headless server)";
    homepage = "https://github.com/aghub-app/akproxy";
    license = lib.licenses.mit;
    mainProgram = "akproxy";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
