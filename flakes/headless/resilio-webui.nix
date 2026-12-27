{ config, ... }:
{
  imports = [
    ./resilio.nix
    ./resilio-auth.nix
  ];

  services.firewalld.zones.tailscale.ports = [
    {
      port = config.services.resilio.httpListenPort;
      protocol = "tcp";
    }
  ];
  services.resilio = {
    httpListenAddr = "0.0.0.0";
    httpListenPort = 9000;
  };
}
