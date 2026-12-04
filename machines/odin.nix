{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../profiles/desktops/sway.nix
    ../profiles/desktops/cosmic.nix
    ../profiles/headless/devbox.nix
    ../profiles/headless/ssh.nix
    ../profiles/workflows/default.nix
    ../profiles/workflows/dev.nix
    ../profiles/workflows/radio.nix
    ../profiles/workflows/video.nix
    ../profiles/workflows/music.nix
    ../profiles/workflows/photo.nix
    ../profiles/workflows/gaming.nix
    ../profiles/personal.nix
  ];

  # Disk layout, bootloader, and installation state belong in /etc/nixos.
  networking.hostName = lib.mkForce "odin";
  sauce.enable = true;
  # Route Strata inference through the existing Tailscale-only Caddy listener.
  # The upstream share listener stays unexposed by firewalld (no 8792 rule).
  services.caddy.virtualHosts.":80".extraConfig = lib.mkForce ''
    handle_path /strata/* {
      reverse_proxy 127.0.0.1:8792
    }
    handle {
      reverse_proxy 127.0.0.1:8080
    }
  '';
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
    plymouthScale = 1;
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
