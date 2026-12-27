{ lib, ... }:
{
  imports = [ ./k3s.nix ];

  services.k3s = {
    role = "agent";
    # Set serverAddr to Helheim's HTTPS endpoint in the local guest config.
    tokenFile = lib.mkDefault "/var/lib/sauce/secrets/k3s-agent-token";
  };
}
