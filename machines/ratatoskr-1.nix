{ lib, ... }:
{
  imports = [ ./yggdrasil/k3s-agent.nix ];

  networking.hostName = lib.mkDefault "ratatoskr-1";
  # Its read-only /srv/media and AMD render devices are passed in by Proxmox.
}
