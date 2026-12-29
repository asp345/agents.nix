{
  pkgs,
  lib,
  config,
  ...
}:

let
  cfg = config.services.magpie;
  magpie = pkgs.callPackage ../packages/magpie/package.nix { };
  startScript = pkgs.writeShellApplication {
    name = "magpie-web";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      ${lib.optionalString (cfg.webKeyFile != null) ''
        MAGPIE_WEB_KEY="$(tr -d '\n' < "${cfg.webKeyFile}")"
        export MAGPIE_WEB_KEY
      ''}
      exec ${lib.getExe magpie} serve --web
    '';
  };
in
{
  options.services.magpie = {
    enable = lib.mkEnableOption "magpie";
    webKey = lib.mkOption {
      type = lib.types.str;
      default = "";
    };
    webKeyFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ magpie ];

    assertions = [
      {
        assertion = (cfg.webKey != "") != (cfg.webKeyFile != null);
        message = "services.magpie requires exactly one of webKey or webKeyFile.";
      }
    ];

    systemd.user.services.magpie = {
      Unit.Description = "magpie gateway";
      Service = {
        ExecStart =
          if cfg.webKeyFile != null then
            lib.getExe startScript
          else
            "${lib.getExe magpie} serve --web";
        Environment =
          lib.optional (cfg.webKey != "") "MAGPIE_WEB_KEY=${cfg.webKey}"
          ++ [ "MAGPIE_BUN=${lib.getExe pkgs.bun}" ];
        Restart = "on-failure";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
