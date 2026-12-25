{
  description = "Coding agent harnesses packaged from upstream releases";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  inputs.patchelf = {
    url = "github:NixOS/patchelf/0.19.3";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.flake-parts.follows = "";
    inputs.git-hooks-nix.follows = "";
  };

  outputs =
    { nixpkgs, patchelf, ... }:
    let
      inherit (nixpkgs) lib;
      forAllSystems = lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
      callPackages =
        pkgs:
        let
          # patchelf 0.19.3's ET_EXEC rewrite lowers PT_LOAD vaddr on aarch64
          # (NixOS/patchelf#622, #685); apply the pending EOF PT_LOAD fix.
          pinnedPatchelf =
            let
              base = patchelf.packages.${pkgs.stdenv.buildPlatform.system}.patchelf;
            in
            if pkgs.stdenv.hostPlatform.isAarch64 then
              base.overrideAttrs (old: {
                patches = (old.patches or [ ]) ++ [ ./patches/patchelf-0.19.3-eof-load.patch ];
                doCheck = false;
              })
            else
              base;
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
