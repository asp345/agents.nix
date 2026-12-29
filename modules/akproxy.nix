{
  pkgs,
  lib,
  config,
  ...
}:

let
  cfg = config.services.akproxy;
  akproxy = pkgs.callPackage ../packages/akproxy/package.nix { };
in
{
  options.services.akproxy = {
    enable = lib.mkEnableOption "akproxy proxy server";
    webKey = lib.mkOption {
      type = lib.types.str;
      description = "Management Basic auth password (any username, e.g. admin).";
    };
    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address the management web UI listens on.";
    };
    webPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port the management web UI listens on.";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8317;
      description = "Proxy listen port.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ akproxy ];

    systemd.user.services.akproxy = {
      Unit.Description = "akproxy";
      Service = {
        ExecStart = lib.getExe akproxy;
        Environment = [
          "WAILS_SERVER_HOST=${cfg.host}"
          "WAILS_SERVER_PORT=${toString cfg.webPort}"
          "AKPROXY_HOST=${cfg.host}"
          "AKPROXY_PORT=${toString cfg.port}"
          "AKPROXY_WEB_TOKEN=${cfg.webKey}"
        ];
        Restart = "on-failure";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
