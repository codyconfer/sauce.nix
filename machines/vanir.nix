{
  config,
  lib,
  pkgs,
  ...
}:
let
  sshKeys = import ./ssh-keys.nix;
in
{
  imports = [
    ../flakes/sway/profile.nix
    ../flakes/sway/nixos.nix
    ../flakes/cosmic/profile.nix
    ../flakes/headless/ssh.nix
    ../flakes/workflows/default.nix
    ../flakes/workflows/dev.nix
    ../flakes/workflows/radio.nix
    ../flakes/workflows/video.nix
    ../flakes/workflows/music.nix
    ../flakes/workflows/photo.nix
    ../flakes/workflows/gaming.nix
    ../flakes/personal/default.nix
    ../flakes/headless/resilio-webui.nix
  ];

  # Disk layout, bootloader, and installation state belong in /etc/nixos.
  networking.hostName = lib.mkForce "vanir";
  sauce.enable = true;
  sauce.machineRole = "workstation";
  users.users.${config.sauce.system.user}.openssh.authorizedKeys.keys = [
    sshKeys.odin
    sshKeys.vanir
  ];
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

  sauce.system = {
    user = "codyconfer";
    homeStateVersion = "26.05";
    tailscale = true;
    fingerprint = true;
    nvidia = false;
    clamav.daemon = true;
    plymouthScale = 2;
  };

  # RustDesk client for connecting to remote desktops such as Odin.
  sauce.extraPackages = [ pkgs.rustdesk ];

  systemd.tmpfiles.rules = [
    "d /srv/sync 2770 rslsync rslsync -"
    "d /srv/sync/downloads 2770 rslsync rslsync -"
  ];

  services.fail2ban.enable = true;
  security.auditd.enable = true;
}
