{ lib, ... }:
{
  imports = [ ./lxc.nix ];

  # The upstream k3s guests are privileged. This adjusts the NixOS side only;
  # Proxmox controls actual privileges, nesting, and device access.
  proxmoxLXC.privileged = lib.mkDefault true;
  services.k3s.enable = lib.mkDefault true;
}
