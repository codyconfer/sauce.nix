{
  description = "Grafana Labs device management and Okta Device Trust for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    kolide-agent = {
      url = "github:kolide/nix-agent";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      kolide-agent,
      ...
    }:
    {
      nixosModules.work-profile = ./work-profile.nix;
      nixosModules.plymouth-theme = ./plymouth-theme.nix;

      nixosModules.default = {
        imports = [
          ./device-trust.nix
          kolide-agent.nixosModules.kolide-launcher
        ];
      };

      checks.x86_64-linux =
        let
          system = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            modules = [
              self.nixosModules.default
              { system.stateVersion = "25.11"; }
            ];
          };
          inherit (system.config.systemd) units;
        in
        {
          orbit = units."orbit.service".unit;
          kolide-launcher = units."kolide-launcher.service".unit;
        };
    };
}
