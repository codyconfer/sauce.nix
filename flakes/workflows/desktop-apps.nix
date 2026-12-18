{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  selected = name: lib.elem name cfg.guiApps;
in
{
  config = lib.mkIf (cfg.enable && cfg.machineRole != "server") {
    security.polkit.enable = lib.mkIf (selected "bitwarden" || selected "balena-etcher") true;
    # Home Manager's package alone does not register system-wide polkit actions.
    environment.systemPackages = lib.mkIf (selected "bitwarden") [
      (cfg.packageOverrides.bitwarden or pkgs.bitwarden-desktop)
    ];
  };
}
