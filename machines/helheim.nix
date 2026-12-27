{ lib, ... }:
{
  imports = [ ./yggdrasil/k3s.nix ];

  networking.hostName = lib.mkDefault "helheim";
  services.k3s = {
    role = "server";
    disable = [
      "traefik"
      "servicelb"
    ];
  };
}
