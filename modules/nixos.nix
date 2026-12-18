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
  workstation = desktop && cfg.machineRole == "workstation";
  sway = desktop && builtins.elem "sway" cfg.desktopEnvironments;
  kde = desktop && builtins.elem "kde" cfg.desktopEnvironments;
  cosmic = desktop && builtins.elem "cosmic" cfg.desktopEnvironments;
  gnome = desktop && builtins.elem "gnome" cfg.desktopEnvironments;
  selected = name: desktop && builtins.elem name cfg.guiApps;
  emulator = name: desktop && builtins.elem name cfg.emulators;
in
{
  imports = [
    ./options.nix
    ./package-defaults.nix
    ./system-options.nix
    ./maintenance.nix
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
        programs.nix-ld.libraries = lib.optional workstation pkgs.fontconfig;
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
        services.clamav.updater.enable = sys.clamav.enable;
        services.clamav.daemon.enable = sys.clamav.enable && sys.clamav.daemon;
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
            imports = [ ./home.nix ];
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
      (mkIf (sys.clamav.enable) {
        systemd.services.sauce-clamav-scan = {
          description = "Report-only .sauce malware scan";
          # Let the timer schedule scans; do not restart a running scan and
          # block switch-to-configuration until the entire scan completes.
          restartIfChanged = false;
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${pkgs.clamav}/bin/clamscan --recursive --infected ${lib.escapeShellArgs sys.clamav.scanPaths}";
            SuccessExitStatus = [
              0
              1
            ];
            Nice = 19;
            IOSchedulingClass = "idle";
          };
        };
        systemd.timers.sauce-clamav-scan = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = sys.clamav.schedule;
            Persistent = true;
          };
        };
      })
      (mkIf (cfg.ssh.enable || cfg.devbox.enable) {
        assertions = lib.optional cfg.devbox.enable {
          assertion =
            lib.hasPrefix "/" sys.devbox.codeServerEnvironmentFile
            && !(lib.hasPrefix "/nix/store/" sys.devbox.codeServerEnvironmentFile);
          message = "sauce.system.devbox.codeServerEnvironmentFile must be an absolute runtime path outside /nix/store.";
        };
        networking.nftables.enable = true;
        networking.firewall = {
          enable = true;
          backend = "firewalld";
        };
        services.firewalld = {
          enable = true;
          settings = {
            DefaultZone = "drop";
            FirewallBackend = "nftables";
          };
          zones.tailscale = {
            target = "DROP";
            interfaces = [ "tailscale0" ];
            ports =
              map (port: {
                inherit port;
                protocol = "tcp";
              }) ((lib.optional cfg.ssh.enable 22) ++ (lib.optional cfg.devbox.enable 80))
              ++ lib.optional (cfg.devbox.enable && sys.devbox.lmstudio.enable) {
                port = 1234;
                protocol = "tcp";
              };
          };
        };
        services.openssh = {
          enable = cfg.ssh.enable;
          openFirewall = false;
          authorizedKeysFiles = [ sys.ssh.authorizedKeysFile ];
          settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
            PermitRootLogin = "no";
          };
        };
        services.caddy = lib.mkIf cfg.devbox.enable {
          enable = true;
          openFirewall = false;
          environmentFile = "/run/sauce-caddy/tailscale.env";
          virtualHosts = {
            ":80" = {
              listenAddresses = [ "{$TAILSCALE_IP}" ];
              extraConfig = ''
                reverse_proxy 127.0.0.1:8080
              '';
            };
          }
          // lib.optionalAttrs sys.devbox.lmstudio.enable {
            "http://:1234" = {
              listenAddresses = [ "{$TAILSCALE_IP}" ];
              extraConfig = ''
                reverse_proxy 127.0.0.1:1234 {
                  flush_interval -1
                }
              '';
            };
          };
        };
        systemd.services.sauce-caddy-tailscale-address = lib.mkIf cfg.devbox.enable {
          description = "Resolve the Tailscale address for Caddy";
          wantedBy = lib.optionals cfg.devbox.enable [ "multi-user.target" ];
          before = [ "caddy.service" ];
          onSuccess = [ "caddy.service" ];
          after = [ "tailscaled.service" ];
          requires = [ "tailscaled.service" ];
          path = [
            pkgs.coreutils
            pkgs.tailscale
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            Restart = "on-failure";
            RestartSec = "30s";
          };
          script = ''
            attempt=0
            while [ "$attempt" -lt 30 ]; do
              address="$(tailscale ip -4 2>/dev/null || true)"
              if [ -n "$address" ]; then
                install -d -m 0755 /run/sauce-caddy
                printf 'TAILSCALE_IP=%s\n' "$address" > /run/sauce-caddy/tailscale.env
                chmod 0644 /run/sauce-caddy/tailscale.env
                exit 0
              fi
              attempt=$((attempt + 1))
              sleep 2
            done
            echo "Tailscale IPv4 address not available yet" >&2
            exit 1
          '';
        };
        systemd.services.caddy = lib.mkIf cfg.devbox.enable {
          requires = [ "sauce-caddy-tailscale-address.service" ];
          after = [ "sauce-caddy-tailscale-address.service" ];
        };
        services.code-server = lib.mkIf cfg.devbox.enable {
          enable = true;
          user = sys.user;
          group = "users";
          host = "127.0.0.1";
          port = 8080;
          auth = "password";
        };
        systemd.services.code-server = lib.mkIf cfg.devbox.enable {
          serviceConfig.EnvironmentFile = sys.devbox.codeServerEnvironmentFile;
          preStart = ''
            if [ -z "''${HASHED_PASSWORD:-}" ] && [ -z "''${PASSWORD:-}" ]; then
              echo "Provision HASHED_PASSWORD or PASSWORD in the configured runtime EnvironmentFile" >&2
              exit 1
            fi
          '';
        };
      })
      (mkIf (selected "bitwarden") {
        security.polkit.enable = true;
        # Home Manager's package alone does not register system-wide polkit actions.
        environment.systemPackages = [ (cfg.packageOverrides.bitwarden or pkgs.bitwarden-desktop) ];
      })
      (mkIf (selected "balena-etcher") {
        security.polkit.enable = true;
      })
      (mkIf sys.rslsync {
        systemd.tmpfiles.rules = [ "d /var/lib/resilio-sync/sync 2770 rslsync rslsync -" ];
      })
      (mkIf workstation {
        hardware.rtl-sdr.enable = lib.mkDefault true;
        users.users.${sys.user}.extraGroups = lib.optional config.hardware.rtl-sdr.enable "plugdev";
        hardware.bluetooth = {
          enable = lib.mkDefault true;
          powerOnBoot = lib.mkDefault true;
        };
        # USB MIDI devices use the kernel's snd-usb-audio driver automatically.
        boot.kernelModules = [
          "snd-seq"
          "snd-rawmidi"
        ];
        environment.systemPackages = with pkgs; [
          alsa-utils
          pipewire.jack # Run JACK applications with pw-jack instead of a global LD_LIBRARY_PATH.
          qpwgraph
        ];
        services.pipewire = {
          wireplumber = {
            enable = true;
            extraConfig."51-sauce-audio" = {
              "monitor.bluez.properties"."bluez5.enable-msbc" = true;
              "wireplumber.settings"."bluetooth.autoswitch-to-headset-profile" = lib.mkDefault true;
              "wireplumber.profiles".main."monitor.alsa-midi" = "required";
            };
          };
          extraConfig.jack."20-sauce-midi"."jack.properties"."jack.show-midi" = true;
        };
      })
      (mkIf desktop {
        services.libinput.enable = true;
        environment.systemPackages = [ pkgs.xinput ];
        hardware.graphics.enable = true;
        security.rtkit.enable = true;
        services.pipewire = {
          enable = true;
          alsa.enable = true;
          pulse.enable = true;
        };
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
