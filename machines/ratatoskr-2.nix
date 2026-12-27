{ lib, ... }:
{
  imports = [ ./yggdrasil/k3s-agent.nix ];

  networking.hostName = lib.mkDefault "ratatoskr-2";
}
