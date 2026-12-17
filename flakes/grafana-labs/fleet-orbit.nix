{ lib, pkgs, ... }:
let
  enrollSecretPath = "/var/lib/sauce/secrets/fleet-enroll-secret";
  orbitSeed = pkgs.fetchurl {
    name = "orbit-1.65.0";
    url = "https://updates.fleetdm.com/targets/orbit/linux/1.65.0/orbit";
    executable = true;
    hash = "sha256-qBEwQIs7nc/0T6lEaowiiLd1rnZOS9KSJiPt6hZM2h0=";
  };
in
{
  # The locked nixpkgs packages Orbit 1.55.0, before upstream NixOS support.
  systemd.services.orbit = {
    description = "Fleet Orbit osquery";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.xdg-utils ];
    unitConfig.ConditionPathExists = enrollSecretPath;
    environment = {
      ORBIT_ROOT_DIR = "/var/lib/orbit";
      ORBIT_FLEET_URL = lib.mkDefault "https://grafanalabs.cloud.fleetdm.com";
      ORBIT_FLEET_CERTIFICATE = "/etc/ssl/certs/ca-certificates.crt";
      ORBIT_ENROLL_SECRET_PATH = "%d/enroll-secret";
      ORBIT_FLEET_DESKTOP = "true";
      ORBIT_ENABLE_SCRIPTS = "true";
      ORBIT_DISABLE_SETUP_EXPERIENCE = "true";
      # Upstream osquery needs the compatibility loader provided by nix-ld.
      NIX_LD = "/run/current-system/sw/share/nix-ld/lib/ld.so";
      NIX_LD_LIBRARY_PATH = "/run/current-system/sw/share/nix-ld/lib";
    };
    # Seed only an empty installation so rebuilds don't undo Fleet updates.
    preStart = ''
      cd "$STATE_DIRECTORY"
      if [ ! -x bin/orbit/linux/stable/orbit ]; then
        install -Dm755 ${orbitSeed} bin/orbit/linux/stable/orbit
      fi
      if [ ! -x bin/orbit/orbit ]; then
        ln -sfn linux/stable/orbit bin/orbit/orbit
      fi
    '';
    serviceConfig = {
      StateDirectory = "orbit";
      LoadCredential = "enroll-secret:${enrollSecretPath}";
      ExecStart = "/var/lib/orbit/bin/orbit/orbit";
      TimeoutStartSec = 0;
      Restart = "always";
      RestartSec = 1;
      CPUQuota = "20%";
    };
  };
}
