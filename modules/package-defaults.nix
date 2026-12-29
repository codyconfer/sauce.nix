{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
in
{
  config = lib.mkIf cfg.enable {
    sauce.packageOverrides = {
      bitwarden = lib.mkDefault (import ../flakes/workflows/packages/bitwarden.nix { inherit pkgs; });
      loglit = lib.mkDefault (pkgs.callPackage ../flakes/workflows/packages/loglit.nix { });
      byod = lib.mkDefault (pkgs.callPackage ../flakes/workflows/packages/byod.nix { });
      balena-etcher = lib.mkDefault (pkgs.callPackage ../flakes/workflows/packages/balena-etcher.nix { });
      m-flasher = lib.mkDefault (pkgs.callPackage ../flakes/m-flasher/default.nix { });
    };
  };
}
