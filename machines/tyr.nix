{ lib, pkgs, ... }:
{
  imports = [
    ../flakes/sway/profile.nix
    ../flakes/sway/nixos.nix
    ../flakes/cosmic/profile.nix
    ../flakes/workflows/default.nix
    ../flakes/workflows/dev.nix
    ../flakes/workflows/radio.nix
    ../flakes/workflows/video.nix
    ../flakes/workflows/music.nix
    ../flakes/workflows/photo.nix
    ../flakes/grafana-labs/work-profile.nix
    ../flakes/grafana-labs/plymouth-theme.nix
  ];

  # Disk layout, bootloader, and installation state belong in /etc/nixos.
  networking.hostName = lib.mkForce "tyr";
  sauce.enable = true;
  sauce.machineRole = "workstation";
  networking.firewall.enable = true;
  time.timeZone = "America/Denver";
  i18n.defaultLocale = "en_US.UTF-8";

  boot.kernelModules = [ "kvm-intel" ];
  hardware.bluetooth.enable = true;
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
    tailscale = true;
    nvidia = true;
    fingerprint = true;
    clamav.daemon = true;
    plymouthTheme = "grafana";
  };

  # Use the fingerprint reader for sudo without changing login authentication.
  services.fprintd.enablePam = false;
  security.pam.services.sudo.fprintAuth = true;

  services.fail2ban.enable = true;
  security.auditd.enable = true;
}
