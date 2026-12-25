{
  description = "Coding agent harnesses packaged from upstream releases";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  inputs.patchelf-rs = {
    url = "github:asp345/patchelf-rs/v0.1.0";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { nixpkgs, patchelf-rs, ... }:
    let
      inherit (nixpkgs) lib;
      forAllSystems = lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
      callPackages =
        pkgs:
        let
          pinnedPatchelf = patchelf-rs.packages.${pkgs.stdenv.buildPlatform.system}.patchelf-rs;
        in
        {
          pi = pkgs.callPackage ./packages/pi/package.nix { };
          pig = pkgs.callPackage ./packages/pig/package.nix { };
          omp = pkgs.callPackage ./packages/omp/package.nix { };
          dsh = pkgs.callPackage ./packages/dsh/package.nix { };
          claude-code = pkgs.callPackage ./packages/claude-code/package.nix { };
          opencode = pkgs.callPackage ./packages/opencode/package.nix {
            patchelf = pinnedPatchelf;
          };
          magpie = pkgs.callPackage ./packages/magpie/package.nix { };
          codex = pkgs.callPackage ./packages/codex/package.nix { };
          cua-driver = pkgs.callPackage ./packages/cua-driver/package.nix { };
          rtk = pkgs.callPackage ./packages/rtk/package.nix { };
          antigravity-cli = pkgs.callPackage ./packages/antigravity-cli/package.nix { };
          alma = pkgs.callPackage ./packages/alma/package.nix { patchelf = pinnedPatchelf; };
          alma-server = pkgs.callPackage ./packages/alma-server/package.nix { patchelf = pinnedPatchelf; };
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
    };
}
