{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.alma-server;
  alma-server = pkgs.callPackage ../packages/alma-server/package.nix { };
in
{
  options.services.alma-server = {
    enable = lib.mkEnableOption "the Alma server user service";
    port = lib.mkOption {
      type = lib.types.port;
      default = 23001;
      description = "Port the Alma server listens on.";
    };
    toolApproval = lib.mkOption {
      type = lib.types.enum [
        "auto"
        "ask"
        "deny"
      ];
      default = "auto";
      description = "How the Alma server handles tool approvals.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ alma-server ];

    systemd.user.services.alma-server = {
      Unit.Description = "Alma server";
      Service = {
        ExecStart = "${lib.getExe alma-server} --port ${toString cfg.port}";
        Environment = [ "ALMA_TOOL_APPROVAL=${cfg.toolApproval}" ];
        Restart = "on-failure";
        RestartSec = 3;
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
