{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf;
  cfg = config.sauce;
  sys = cfg.system;
  desktop = cfg.machineRole != "server";
  sway = desktop && builtins.elem "sway" cfg.desktopEnvironments;
  kde = desktop && builtins.elem "kde" cfg.desktopEnvironments;
  cosmic = desktop && builtins.elem "cosmic" cfg.desktopEnvironments;
  gnome = desktop && builtins.elem "gnome" cfg.desktopEnvironments;
  emulator = name: desktop && builtins.elem name cfg.emulators;
in
{
  imports = [
    ./options.nix
    ./package-defaults.nix
    ./system-options.nix
    ./maintenance.nix
    ./clamav.nix
    ../flakes/workflows/desktop-apps.nix
  ];
  config = mkIf cfg.enable (
    lib.mkMerge [
      {
        assertions = [
          {
            assertion = pkgs.stdenv.hostPlatform.isLinux;
            message = ".sauce supports Linux only.";
          }
        ];
        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
        nixpkgs.config.allowUnfree = true;
        boot.loader.systemd-boot.configurationLimit = lib.mkForce 3;
        security.apparmor = {
          enable = true;
          packages = [ pkgs.apparmor-profiles ];
        };
        security.auditd.enable = true;
        networking.networkmanager = {
          enable = lib.mkDefault true;
          wifi.powersave = sys.wifiPowerSave;
        };
        programs.zsh.enable = true;
        programs.nix-ld.enable = sys.nixLd;
        programs.nix-ld.libraries = lib.optional (
          desktop && cfg.machineRole == "workstation"
        ) pkgs.fontconfig;
        users.users.${sys.user} = {
          isNormalUser = true;
          home = sys.homeDirectory;
          shell = pkgs.zsh;
          extraGroups = [
            "wheel"
            "networkmanager"
          ]
          ++ lib.optional (builtins.elem "docker" cfg.tools) "docker"
          ++ lib.optional (emulator "qemu") "libvirtd"
          ++ lib.optional sys.rslsync "rslsync";
        };
        console = {
          font = sys.consoleFont;
          packages = [ pkgs.terminus_font ];
        };
        services.desktopManager.plasma6.enable = kde;
        services.desktopManager.cosmic.enable = cosmic;
        services.desktopManager.gnome.enable = gnome;
        services.displayManager.ly = {
          enable = desktop && sys.displayManager;
          settings.tty = 1;
        };
        services.displayManager.sddm.enable = lib.mkForce false;
        services.displayManager.gdm.enable = lib.mkForce false;
        services.displayManager.cosmic-greeter.enable = lib.mkForce false;
        xdg.portal = {
          enable = desktop;
          wlr.enable = sway;
          extraPortals = lib.mkForce (
            lib.unique (
              [ pkgs.xdg-desktop-portal-gtk ]
              ++ lib.optional sway pkgs.xdg-desktop-portal-wlr
              ++ lib.optional kde pkgs.kdePackages.xdg-desktop-portal-kde
              ++ lib.optional gnome pkgs.xdg-desktop-portal-gnome
              ++ lib.optional cosmic pkgs.xdg-desktop-portal-cosmic
            )
          );
          config = {
            common.default = [ "gtk" ];
            kde.default = [
              "kde"
              "gtk"
            ];
            gnome.default = [
              "gnome"
              "gtk"
            ];
            cosmic = {
              default = [
                "cosmic"
                "gtk"
              ];
              # Export GTK title-bar preferences to sandboxed applications.
              "org.freedesktop.impl.portal.Settings" = [ "gtk" ];
            };
            sway = {
              default = [ "gtk" ];
              "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
              "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
            };
          };
        };
        services.tailscale.enable = sys.tailscale;
        services.resilio.enable = sys.rslsync;
        services.fwupd.enable = sys.fwupd;
        services.fprintd.enable = sys.fingerprint;
        # Ly authenticates through the login PAM stack. Let a valid password
        # succeed without waiting for fprintd; an empty/incorrect password can
        # fall through to fingerprint authentication. This also applies to TTYs.
        security.pam.services.login.rules.auth.fprintd.order = lib.mkIf (
          desktop && sys.displayManager && sys.fingerprint
        ) (config.security.pam.services.login.rules.auth.unix.order + 10);
        services.upower.enable = sys.powerManagement;
        services.power-profiles-daemon.enable = sys.powerManagement;
        services.k3s.enable = sys.k3s.enable;
        virtualisation.docker.enable = builtins.elem "docker" cfg.tools;
        virtualisation.libvirtd.enable = emulator "qemu";
        programs.virt-manager.enable = emulator "qemu";
        programs.steam.enable = emulator "steam";
        services.flatpak.enable = desktop && cfg.flatpaks != [ ];

        boot.plymouth = {
          enable = sys.plymouthTheme != "none";
          theme = lib.mkIf (sys.plymouthTheme != "none") sys.plymouthTheme;
          extraConfig = "DeviceScale=${toString sys.plymouthScale}";
        };
        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;
          users.${sys.user} = {
            imports = [
              ./home.nix
              ../flakes/workflows/photogimp.nix
            ];
            services.tailscale-systray = {
              enable = desktop && sys.tailscale;
              theme = "dark:nobg";
            };
            sauce = removeAttrs cfg [ "system" ];
            home = {
              sessionVariables.SAUCE_POWER_KEEP_AWAKE_ON_AC = if sys.keepAwakeOnAC then "1" else "0";
              username = sys.user;
              homeDirectory = sys.homeDirectory;
              stateVersion = sys.homeStateVersion;
            };
          };
        };
      }
      (mkIf sys.rslsync {
        systemd.tmpfiles.rules = [ "d /var/lib/resilio-sync/sync 2770 rslsync rslsync -" ];
      })
      (mkIf sys.nvidia {
        services.xserver.videoDrivers = [ "nvidia" ];
        hardware.nvidia = {
          modesetting.enable = true;
          open = lib.mkDefault false;
        };
      })
    ]
  );
}
