{ config, lib, ... }:
{
  imports = [
    ./yggdrasil/lxc.nix
    ../flakes/headless/resilio-auth.nix
  ];

  networking.hostName = lib.mkDefault "thor";
  proxmoxLXC.privileged = lib.mkDefault true;
  services.tailscale.enable = lib.mkDefault true;
  nixpkgs.config.allowUnfreePackages = [ "resilio-sync" ];
  services.resilio = {
    enable = lib.mkDefault true;
    enableWebUI = lib.mkDefault true;
    httpListenAddr = lib.mkDefault "0.0.0.0";
    httpListenPort = lib.mkDefault 8888;
    listeningPort = lib.mkDefault 55555;
    directoryRoot = lib.mkDefault "/srv/media/sync";
    useUpnp = lib.mkDefault false;
    checkForUpdates = lib.mkDefault false;
  };

  # Never sync into a fallback directory on the container's root disk.
  systemd.services.resilio.unitConfig.ConditionPathIsMountPoint =
    lib.mkIf config.services.resilio.enable "/srv/media";
}
