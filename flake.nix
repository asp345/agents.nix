{
  description = "Coding agent harnesses packaged from upstream releases";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
      forAllSystems = lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
      callPackages =
        pkgs:
        let
          patchelfRs = pkgs.callPackage ./packages/patchelf-rs/package.nix { };
        in
        {
          patchelf-rs = patchelfRs;
          pi = pkgs.callPackage ./packages/pi/package.nix { };
          pig = pkgs.callPackage ./packages/pig/package.nix { };
          omp = pkgs.callPackage ./packages/omp/package.nix { };
          dsh = pkgs.callPackage ./packages/dsh/package.nix { };
          claude-code = pkgs.callPackage ./packages/claude-code/package.nix { };
          opencode = pkgs.callPackage ./packages/opencode/package.nix {
            patchelf = patchelfRs;
          };
          magpie = pkgs.callPackage ./packages/magpie/package.nix { };
          codex = pkgs.callPackage ./packages/codex/package.nix { };
          cua-driver = pkgs.callPackage ./packages/cua-driver/package.nix { };
          rtk = pkgs.callPackage ./packages/rtk/package.nix { };
          antigravity-cli = pkgs.callPackage ./packages/antigravity-cli/package.nix { };
          alma = pkgs.callPackage ./packages/alma/package.nix { patchelf = patchelfRs; };
          orca-ide = pkgs.callPackage ./packages/orca-ide/package.nix { };
          alma-server = pkgs.callPackage ./packages/alma-server/package.nix { patchelf = patchelfRs; };
          akproxy = pkgs.callPackage ./packages/akproxy/package.nix { };
        };
    in
    {
      packages = forAllSystems (
        system:
        callPackages (
          import nixpkgs {
            inherit system;
            config.allowUnfreePredicate =
              pkg:
              lib.elem (lib.getName pkg) [
                "claude-code"
                "rtk"
                "antigravity-cli"
              ];
          }
        )
      );

      overlays.default = final: _prev: callPackages final;

      homeManagerModules.codex = import ./modules/codex.nix;
      homeManagerModules.magpie = import ./modules/magpie.nix;
      homeManagerModules.alma-server = import ./modules/alma-server.nix;
      homeManagerModules.akproxy = import ./modules/akproxy.nix;
    };
}
