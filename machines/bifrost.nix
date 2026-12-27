{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}:
let
  login = "codyconfer";
  passwordFile = "/var/lib/sauce/secrets/bifrost-code-server.env";
  devTools = with pkgs; [
    git
    go
    dotnet-sdk_10
    nodejs
    python3
  ];
in
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  networking.hostName = lib.mkDefault "bifrost";
  services.qemuGuest.enable = lib.mkDefault true;
  services.tailscale.enable = lib.mkDefault true;
  services.openssh = {
    enable = lib.mkDefault true;
    openFirewall = lib.mkDefault false;
    settings = {
      PasswordAuthentication = lib.mkDefault false;
      KbdInteractiveAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };

  users.users.${login} = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };
  services.code-server = {
    enable = lib.mkDefault true;
    user = login;
    group = config.users.users.${login}.group;
    # Heimdall uses the VM's LAN address. Allow TCP 8080 only from trusted
    # sources in the local firewall, or bind to loopback for SSH forwarding.
    host = lib.mkDefault "0.0.0.0";
    port = lib.mkDefault 8080;
    auth = "password";
    extraPackages = devTools;
  };
  systemd.services.code-server = lib.mkIf config.services.code-server.enable {
    unitConfig.ConditionFileNotEmpty = passwordFile;
    serviceConfig.EnvironmentFile = passwordFile;
  };
}
