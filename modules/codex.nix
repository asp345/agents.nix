{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.codex;
  codex = config.programs.codex.package;
  codexHome =
    if config.home.preferXdgDirectories then
      "${config.xdg.configHome}/codex"
    else
      "${config.home.homeDirectory}/.codex";
in
{
  options.services.codex = {
    enable = lib.mkEnableOption "the Codex app-server user service";
    remoteControl = lib.mkEnableOption "Codex Remote Control for the app-server service";
  };

  config = lib.mkIf cfg.enable {
    programs.codex = {
      enable = true;
      package = lib.mkDefault (pkgs.callPackage ../packages/codex/package.nix { });
      mutableSettings = lib.mkDefault true;
      settings.features.daemon_auto_start = false;
    };

    home.activation.reloadSystemd = lib.hm.dag.entryAfter [ "codexMutableSettings" ] "";

    systemd.user.services.codex = {
      Unit.Description = "Codex app server";
      Service = {
        Type = "exec";
        ExecStart =
          "${lib.getExe codex} app-server --listen unix://"
          + lib.optionalString cfg.remoteControl " --remote-control";
        Environment = [
          (builtins.toJSON "CODEX_HOME=${lib.replaceStrings [ "%" ] [ "%%" ] codexHome}")
        ]
        ++ lib.optional (!cfg.remoteControl) "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED=1";
        Restart = "on-failure";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
