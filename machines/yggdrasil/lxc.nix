{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/virtualisation/proxmox-lxc.nix") ];

  # Keep the profile's name, but let Proxmox supply the IP and gateway.
  proxmoxLXC.manageHostName = lib.mkDefault true;
  services.openssh = {
    openFirewall = lib.mkDefault false;
    settings = {
      PasswordAuthentication = lib.mkDefault false;
      KbdInteractiveAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };
}
