{
  config,
  lib,
  pkgs,
  ...
}:
let
  strataKeyFile = "/var/lib/sauce/secrets/strata-api-key";
  sshKeys = import ./ssh-keys.nix;
in
{
  imports = [
    ../flakes/sway/profile.nix
    ../flakes/sway/nixos.nix
    ../flakes/cosmic/profile.nix
    ../flakes/headless/devbox.nix
    ../flakes/headless/ssh.nix
    ../flakes/workflows/default.nix
    ../flakes/workflows/dev.nix
    ../flakes/workflows/radio.nix
    ../flakes/workflows/video.nix
    ../flakes/workflows/music.nix
    ../flakes/workflows/photo.nix
    ../flakes/workflows/gaming.nix
    ../flakes/personal/default.nix
    ../flakes/headless/resilio.nix
  ];

  # Disk layout, bootloader, and installation state belong in /etc/nixos.
  networking.hostName = lib.mkForce "odin";
  sauce.enable = true;
  users.users.${config.sauce.system.user}.openssh.authorizedKeys.keys = [
    sshKeys.odin
    sshKeys.vanir
  ];
  # Route Strata inference through the existing Tailscale-only Caddy listener.
  # Docker publishes the inference listener on loopback only.
  services.caddy.virtualHosts.":80".extraConfig = lib.mkForce ''
    handle_path /strata/* {
      @strataApi path /health /v1/models /v1/chat/completions /v1/messages /v1/responses
      handle @strataApi {
        reverse_proxy 127.0.0.1:8792
      }
      handle {
        respond 404
      }
    }
    handle {
      reverse_proxy 127.0.0.1:8080
    }
  '';
  hardware.nvidia-container-toolkit.enable = true;
  virtualisation.oci-containers = {
    backend = "docker";
    containers.strata = {
      image = "ghcr.io/niko1221/strata:0.2.29-cuda13@sha256:a6a07436053436eda13ee8b6905b149ba6e466eb68a8a3180ee4f3238198cb8e";
      ports = [ "127.0.0.1:8792:8080" ];
      devices = [ "nvidia.com/gpu=all" ];
      volumes = [ "strata-data:/data" ];
      environment = {
        FAMILY = lib.mkDefault "qwen";
        MODEL = lib.mkDefault "IQ3_XXS";
        API_KEY_FILE = "/run/strata-api-key";
      };
      extraOptions = [
        "--ulimit=memlock=-1:-1"
        "--shm-size=2g"
        "--stop-timeout=120"
        "--mount=type=bind,source=${strataKeyFile},target=/run/strata-api-key,readonly"
      ];
    };
  };
  systemd.services.docker-strata = {
    requires = [ "nvidia-container-toolkit-cdi-generator.service" ];
    after = [ "nvidia-container-toolkit-cdi-generator.service" ];
    unitConfig.ConditionFileNotEmpty = strataKeyFile;
    serviceConfig.TimeoutStopSec = lib.mkForce 150;
  };

  sauce.machineRole = "workstation";
  networking.firewall.enable = true;
  # Vanir's Wi-Fi interface is machine-specific; expose the UI only on Tailscale.
  services.firewalld.zones.tailscale.ports = [
    {
      port = 9000;
      protocol = "tcp";
    }
  ];
  services.resilio = {
    enableWebUI = true;
    httpListenAddr = "0.0.0.0";
    httpListenPort = 9000;
  };
  systemd.services.resilio.serviceConfig = {
    EnvironmentFile = "/var/lib/sauce/secrets/resilio-webui.env";
    ExecStart = lib.mkForce (
      let
        start = pkgs.writeShellScriptBin "resilio-start-authenticated" ''
          set -eu
          : "''${RESILIO_WEBUI_LOGIN:?Set RESILIO_WEBUI_LOGIN in /var/lib/sauce/secrets/resilio-webui.env}"
          : "''${RESILIO_WEBUI_PASSWORD_HASH:?Set RESILIO_WEBUI_PASSWORD_HASH in /var/lib/sauce/secrets/resilio-webui.env}"
          config=/run/rslsync/config.json
          ${pkgs.jq}/bin/jq '.webui.login = env.RESILIO_WEBUI_LOGIN | .webui.password_hash = env.RESILIO_WEBUI_PASSWORD_HASH | del(.webui.password, .webui.password_hash_unified)' "$config" > "$config.authenticated"
          chmod 0400 "$config.authenticated"
          exec ${config.services.resilio.package}/bin/rslsync --nodaemon --config "$config.authenticated"
        '';
      in
      "${start}/bin/resilio-start-authenticated"
    );
  };
  time.timeZone = "America/Denver";
  i18n.defaultLocale = "en_US.UTF-8";

  boot.kernelModules = [ "kvm-intel" ];
  hardware.bluetooth.enable = true;
  services.hardware.openrgb.enable = true;
  services.xserver.videoDrivers = [ "modesetting" ];
  hardware.graphics.extraPackages = with pkgs; [
    intel-media-driver
    vpl-gpu-rt
  ];
  # Sway requires an explicit opt-in for the proprietary NVIDIA driver.
  programs.sway.extraOptions = [ "--unsupported-gpu" ];

  sauce.system = {
    user = "codyconfer";
    homeStateVersion = "26.05";
    devbox.codeServerEnvironmentFile = "/var/lib/sauce/secrets/code-server.env";
    tailscale = true;
    nvidia = true;
    keepAwakeOnAC = true;
    clamav.daemon = true;
  };

  # RustDesk is an optional remote-control client/server; verify COSMIC portal
  # screen sharing and input work before relying on unattended access.
  sauce.extraPackages = [ pkgs.rustdesk ];

  systemd.tmpfiles.rules = [
    "d /srv/sync 2770 rslsync rslsync -"
    "d /srv/sync/downloads 2770 rslsync rslsync -"
  ];

  services.fail2ban.enable = true;
  security.auditd.enable = true;
}
