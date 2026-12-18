{
  description = ".sauce — Linux NixOS and Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-25.11";
    grafana-labs = {
      url = "path:./flakes/grafana-labs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gnome.url = "path:./flakes/gnome";
    kde.url = "path:./flakes/kde";
    sway.url = "path:./flakes/sway";
    headless.url = "path:./flakes/headless";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v0.4.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      grafana-labs,
      gnome,
      kde,
      sway,
      headless,
      home-manager,
      lanzaboote,
      ...
    }:
    let
      # The unstable snapshot has a broken fabric/invoke dependency in Azure CLI.
      azureOverlay = final: prev: {
        azure-cli =
          (import nixpkgs-stable {
            system = final.stdenv.hostPlatform.system;
            config.allowUnfree = true;
          }).azure-cli;
      };
      overlays = [ azureOverlay ];
      mkPkgs =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          inherit overlays;
        };
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      eachSystem = nixpkgs.lib.genAttrs systems;
      mkSystem =
        {
          system ? "x86_64-linux",
          modules ? [ ],
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [ self.nixosModules.default ] ++ modules;
        };
    in
    {
      lib.mkSystem = mkSystem;
      nixosModules.default = {
        imports = [
          ./modules/nixos.nix
          home-manager.nixosModules.home-manager
          lanzaboote.nixosModules.lanzaboote
        ];
        nixpkgs.overlays = overlays;
      };
      nixosModules.vanir = {
        imports = [
          self.nixosModules.default
          ./machines/vanir.nix
        ];
      };
      nixosModules.odin = {
        imports = [
          self.nixosModules.default
          ./machines/odin.nix
        ];
      };
      nixosModules.grafana-labs = grafana-labs.nixosModules.default;
      nixosModules.tyr = {
        imports = [
          self.nixosModules.default
          ./machines/tyr.nix
          self.nixosModules.grafana-labs
        ];
      };
      homeManagerModules.default = {
        imports = [ ./modules/home.nix ];
        nixpkgs.overlays = overlays;
      };
      nixosModules.profiles =
        builtins.listToAttrs (
          map
            (file: {
              name = nixpkgs.lib.removeSuffix ".nix" file;
              value = ./profiles + "/${file}";
            })
            (
              builtins.filter (name: nixpkgs.lib.hasSuffix ".nix" name) (
                builtins.attrNames (builtins.readDir ./profiles)
              )
            )
        )
        // {
          headless = headless.nixosModules.default;
          devbox = headless.nixosModules.devbox;
          hypervisor = headless.nixosModules.hypervisor;
          ssh = headless.nixosModules.ssh;
          resilio = headless.nixosModules.resilio;
          work = ./profiles/work.nix;
          gaming = ./profiles/workflows/gaming.nix;
          workflows = {
            default = ./profiles/workflows/default.nix;
            dev = ./profiles/workflows/dev.nix;
            radio = ./profiles/workflows/radio.nix;
            video = ./profiles/workflows/video.nix;
            music = ./profiles/workflows/music.nix;
            photo = ./profiles/workflows/photo.nix;
            gaming = ./profiles/workflows/gaming.nix;
            remote-vnc = ./profiles/workflows/remote-vnc.nix;
            client-vnc = ./profiles/workflows/client-vnc.nix;
          };
          desktops = {
            cosmic = ./flakes/cosmic/profile.nix;
            gnome = gnome.homeManagerModules.profile;
            kde = kde.homeManagerModules.profile;
            sway = sway.homeManagerModules.profile;
          };
          cosmic = ./flakes/cosmic/profile.nix;
          gnome = gnome.homeManagerModules.profile;
          kde = kde.homeManagerModules.profile;
          sway = sway.homeManagerModules.profile;
        };
      formatter = eachSystem (system: nixpkgs.legacyPackages.${system}.nixfmt);
      checks = eachSystem (
        system:
        let
          pkgs = mkPkgs system;
          workstationDefaults = {
            sauce = {
              enable = true;
              machineRole = "workstation";
              desktopEnvironments = nixpkgs.lib.mkDefault [ "sway" ];
            };
          };
          home =
            profile:
            home-manager.lib.homeManagerConfiguration {
              inherit pkgs;
              modules = [
                ./modules/home.nix
                profile
                {
                  home.username = "codyconfer";
                  home.homeDirectory = "/home/codyconfer";
                  home.stateVersion = "25.11";
                }
              ];
            };
        in
        {
        }
        // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
          nixos-configuration = import ./tests/nixos-configuration.nix {
            inherit pkgs mkSystem;
            tyrModule = self.nixosModules.tyr;
          };
          nixos-smoke = import ./tests/nixos-smoke.nix {
            inherit pkgs;
            sauceModule = self.nixosModules.default;
          };
          workstation =
            (home {
              imports = [
                workstationDefaults
                ./profiles/workflows/default.nix
                ./profiles/workflows/dev.nix
                ./profiles/workflows/radio.nix
                ./profiles/workflows/video.nix
                ./profiles/workflows/music.nix
                ./profiles/workflows/photo.nix
                sway.homeManagerModules.profile
                kde.homeManagerModules.profile
                ./flakes/cosmic/profile.nix
                gnome.homeManagerModules.profile
              ];
            }).activationPackage;
          remote-vnc = (home ./profiles/workflows/remote-vnc.nix).activationPackage;
          client-vnc = (home ./profiles/workflows/client-vnc.nix).activationPackage;
          gnome =
            (home {
              imports = [
                workstationDefaults
                ./profiles/workflows/default.nix
                ./profiles/workflows/dev.nix
                ./profiles/workflows/radio.nix
                ./profiles/workflows/video.nix
                ./profiles/workflows/music.nix
                ./profiles/workflows/photo.nix
                gnome.homeManagerModules.profile
              ];
            }).activationPackage;
          configuration = import ./tests/configuration.nix {
            inherit pkgs;
            personal = home {
              imports = [
                workstationDefaults
                ./profiles/workflows/default.nix
                ./profiles/workflows/dev.nix
                ./profiles/workflows/radio.nix
                ./profiles/workflows/video.nix
                ./profiles/workflows/music.nix
                ./profiles/workflows/photo.nix
                ./profiles/personal.nix
                ./flakes/cosmic/profile.nix
              ];
            };
            workstation = home {
              imports = [
                workstationDefaults
                ./profiles/workflows/default.nix
                ./profiles/workflows/dev.nix
                ./profiles/workflows/radio.nix
                ./profiles/workflows/video.nix
                ./profiles/workflows/music.nix
                ./profiles/workflows/photo.nix
                sway.homeManagerModules.profile
                kde.homeManagerModules.profile
                ./flakes/cosmic/profile.nix
                gnome.homeManagerModules.profile
              ];
            };
            server = home {
              imports = [ ./flakes/headless/default.nix ];
              sauce = {
                desktopEnvironments = [ "sway" ];
                guiApps = [ "sway" ];
                flatpaks = [ "signal" ];
                media = [
                  "vlc"
                  "ffmpeg"
                ];
              };
            };
          };
        }
      );
    };
}
