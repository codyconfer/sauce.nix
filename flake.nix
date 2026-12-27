{
  description = ".sauce — Linux NixOS and Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    audio.url = "path:./flakes/audio";
    cosmic = {
      url = "path:./flakes/cosmic";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    grafana-labs = {
      url = "path:./flakes/grafana-labs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gnome.url = "path:./flakes/gnome";
    kde.url = "path:./flakes/kde";
    sway.url = "path:./flakes/sway";
    headless.url = "path:./flakes/headless";
    workflows = {
      url = "path:./flakes/workflows";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    personal.url = "path:./flakes/personal";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      audio,
      cosmic,
      grafana-labs,
      gnome,
      kde,
      sway,
      headless,
      workflows,
      personal,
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
          audio.nixosModules.default
          headless.nixosModules.remote-access
          home-manager.nixosModules.home-manager
          lanzaboote.nixosModules.lanzaboote
        ];
        nixpkgs.overlays = overlays;
      };
      nixosModules.vanir = {
        imports = [
          self.nixosModules.default
          sway.nixosModules.profile
          cosmic.nixosModules.profile
          headless.nixosModules.ssh
          workflows.nixosModules.default
          workflows.nixosModules.dev
          workflows.nixosModules.radio
          workflows.nixosModules.video
          workflows.nixosModules.music
          workflows.nixosModules.photo
          workflows.nixosModules.gaming
          personal.nixosModules.default
          ./machines/vanir.nix
        ];
      };
      nixosModules.odin = {
        imports = [
          self.nixosModules.default
          sway.nixosModules.profile
          cosmic.nixosModules.profile
          headless.nixosModules.devbox
          headless.nixosModules.ssh
          headless.nixosModules.resilio-webui
          workflows.nixosModules.default
          workflows.nixosModules.dev
          workflows.nixosModules.radio
          workflows.nixosModules.video
          workflows.nixosModules.music
          workflows.nixosModules.photo
          workflows.nixosModules.gaming
          personal.nixosModules.default
          ./machines/odin.nix
        ];
      };
      nixosModules.grafana-labs = grafana-labs.nixosModules.default;
      nixosModules.tyr = {
        imports = [
          self.nixosModules.default
          sway.nixosModules.profile
          cosmic.nixosModules.profile
          workflows.nixosModules.default
          workflows.nixosModules.dev
          workflows.nixosModules.radio
          workflows.nixosModules.video
          workflows.nixosModules.music
          workflows.nixosModules.photo
          grafana-labs.nixosModules.default
          grafana-labs.nixosModules.work-profile
          grafana-labs.nixosModules.plymouth-theme
          ./machines/tyr.nix
        ];
      };
      nixosModules.bifrost = ./machines/bifrost.nix;
      nixosModules.helheim = ./machines/helheim.nix;
      nixosModules.ratatoskr-1 = ./machines/ratatoskr-1.nix;
      nixosModules.ratatoskr-2 = ./machines/ratatoskr-2.nix;
      nixosModules.thor = ./machines/thor.nix;
      nixosModules.heimdall = ./machines/heimdall.nix;
      homeManagerModules.default = {
        imports = [ ./modules/home.nix ];
        nixpkgs.overlays = overlays;
      };
      homeManagerModules.profiles.sway = sway.homeManagerModules.profile;
      nixosModules.profiles = {
        headless = headless.nixosModules.default;
        devbox = headless.nixosModules.devbox;
        hypervisor = headless.nixosModules.hypervisor;
        ssh = headless.nixosModules.ssh;
        resilio = headless.nixosModules.resilio;
        work = grafana-labs.nixosModules.work-profile;
        personal = personal.nixosModules.default;
        gaming = workflows.nixosModules.gaming;
        workflows = {
          default = workflows.nixosModules.default;
          dev = workflows.nixosModules.dev;
          radio = workflows.nixosModules.radio;
          video = workflows.nixosModules.video;
          music = workflows.nixosModules.music;
          photo = workflows.nixosModules.photo;
          gaming = workflows.nixosModules.gaming;
        };
        desktops = {
          cosmic = ./flakes/cosmic/profile.nix;
          gnome = gnome.homeManagerModules.profile;
          kde = kde.homeManagerModules.profile;
          sway = sway.nixosModules.profile;
        };
        cosmic = ./flakes/cosmic/profile.nix;
        gnome = gnome.homeManagerModules.profile;
        kde = kde.homeManagerModules.profile;
        sway = sway.nixosModules.profile;
      };
      formatter = eachSystem (system: nixpkgs.legacyPackages.${system}.nixfmt);
      checks = eachSystem (
        system:
        let
          pkgs = mkPkgs system;
          workstationDefaults = {
            sauce = {
              enable = true;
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
          workstationWorkflows = [
            workflows.homeManagerModules.default
            workflows.homeManagerModules.dev
            workflows.homeManagerModules.radio
            workflows.homeManagerModules.video
            workflows.homeManagerModules.music
            workflows.homeManagerModules.photo
          ];
          workstation =
            profiles:
            home {
              imports = [ workstationDefaults ] ++ workstationWorkflows ++ profiles;
            };
        in
        nixpkgs.lib.optionalAttrs (system == "aarch64-linux") {
          nixos-headless =
            (mkSystem {
              inherit system;
              modules = [
                self.nixosModules.profiles.headless
                self.nixosModules.profiles.ssh
                {
                  networking.hostName = "sauce-arm-check";
                  boot.loader.grub.enable = false;
                  fileSystems."/" = {
                    device = "/dev/disk/by-label/nixos";
                    fsType = "ext4";
                  };
                  system.stateVersion = "25.11";
                  sauce.system.user = "tester";
                }
              ];
            }).config.system.build.toplevel;
        }
        // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
          standalone-home = import ./tests/standalone-home.nix {
            inherit pkgs;
            inherit (home-manager.lib) homeManagerConfiguration;
          };
          nixos-configuration = import ./tests/nixos-configuration.nix {
            inherit pkgs mkSystem;
            vanirModule = self.nixosModules.vanir;
            odinModule = self.nixosModules.odin;
            tyrModule = self.nixosModules.tyr;
            swayProfiles = [
              self.nixosModules.profiles.sway
              self.nixosModules.profiles.desktops.sway
            ];
          };
          yggdrasil-profiles = import ./tests/yggdrasil-profiles.nix {
            inherit pkgs;
            inherit (nixpkgs.lib) nixosSystem;
            inherit (self) nixosModules;
          };
          nixos-smoke = import ./tests/nixos-smoke.nix {
            inherit pkgs;
            sauceModule = self.nixosModules.default;
          };
          workstation =
            (workstation [
              self.homeManagerModules.profiles.sway
              kde.homeManagerModules.profile
              ./flakes/cosmic/profile.nix
              gnome.homeManagerModules.profile
            ]).activationPackage;
          gnome = (workstation [ gnome.homeManagerModules.profile ]).activationPackage;
          configuration = import ./tests/configuration.nix {
            inherit pkgs;
            personal = workstation [
              personal.homeManagerModules.default
              ./flakes/cosmic/profile.nix
            ];
            workstation = workstation [
              self.homeManagerModules.profiles.sway
              kde.homeManagerModules.profile
              ./flakes/cosmic/profile.nix
              gnome.homeManagerModules.profile
            ];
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
