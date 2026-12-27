{ lib, ... }:
{
  imports = [ ./yggdrasil/lxc.nix ];

  networking.hostName = lib.mkDefault "heimdall";
  services.tailscale.enable = lib.mkDefault true;
  services.nginx = {
    enable = lib.mkDefault true;
    recommendedProxySettings = lib.mkDefault true;
    recommendedTlsSettings = lib.mkDefault true;
    # Define virtual hosts, certificates and ingress rules locally. This
    # profile deliberately does not publish routes or open firewall ports.
  };
}
