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

  services.fail2ban.enable = true;
  security.auditd.enable = true;
}
