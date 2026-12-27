{
  nixosSystem,
  nixosModules,
  pkgs,
}:
let
  inherit (pkgs) lib;
  evaluate =
    name: local:
    (nixosSystem {
      system = pkgs.stdenv.hostPlatform.system;
      modules = [
        nixosModules.${name}
        { system.stateVersion = "26.05"; }
        local
      ];
    }).config;
  names = [
    "helheim"
    "ratatoskr-1"
    "ratatoskr-2"
    "thor"
    "heimdall"
  ];
  endpoint = "https://helheim.example.test:6443";
  agent = {
    services.k3s.serverAddr = endpoint;
  };
  lxcs = lib.genAttrs names (
    name: evaluate name (lib.optionalAttrs (lib.hasPrefix "ratatoskr-" name) agent)
  );
  bifrost = evaluate "bifrost" {
    boot.loader.grub.enable = false;
    fileSystems."/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "ext4";
    };
  };
  inherit (lxcs) helheim thor heimdall;
  checkAgent =
    guest:
    guest.services.k3s.enable
    && guest.services.k3s.role == "agent"
    && guest.services.k3s.serverAddr == endpoint
    && guest.services.k3s.tokenFile == "/var/lib/sauce/secrets/k3s-agent-token";
  checkLxc =
    name:
    let
      guest = lxcs.${name};
    in
    guest.networking.hostName == name
    && guest.boot.isContainer
    && !guest.proxmoxLXC.manageNetwork
    && guest.proxmoxLXC.privileged == (name != "heimdall")
    && !guest.services.openssh.openFirewall
    && !guest.services.openssh.settings.PasswordAuthentication
    && guest.system.build.tarball.drvPath != "";
in
assert lib.all checkLxc names;
assert bifrost.networking.hostName == "bifrost";
assert !bifrost.boot.isContainer && bifrost.services.qemuGuest.enable;
assert bifrost.services.code-server.enable && bifrost.services.code-server.port == 8080;
assert
  bifrost.systemd.services.code-server.serviceConfig.EnvironmentFile
  == "/var/lib/sauce/secrets/bifrost-code-server.env";
assert bifrost.system.build.toplevel.drvPath != "";
assert helheim.services.k3s.enable && helheim.services.k3s.role == "server";
assert
  helheim.services.k3s.disable == [
    "traefik"
    "servicelb"
  ];
assert checkAgent lxcs.ratatoskr-1 && checkAgent lxcs.ratatoskr-2;
assert thor.services.resilio.enable && thor.services.resilio.httpListenPort == 8888;
assert thor.systemd.services.resilio.unitConfig.ConditionPathIsMountPoint == "/srv/media";
assert
  thor.systemd.services.resilio.serviceConfig.EnvironmentFile
  == "/var/lib/sauce/secrets/resilio-webui.env";
assert heimdall.services.nginx.enable && heimdall.services.nginx.virtualHosts == { };
pkgs.runCommand "yggdrasil-profile-evaluation" { } "touch $out"
