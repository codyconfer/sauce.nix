{
  pkgs,
  mkSystem,
  vanirModule,
  odinModule,
  tyrModule,
  swayProfiles,
}:
let
  inherit (pkgs) lib;
  base = {
    system.stateVersion = "25.11";
    boot.loader.grub.enable = false;
    fileSystems."/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "ext4";
    };
    sauce.system.user = "tester";
  };
  evaluate = modules: (mkSystem { modules = [ base ] ++ modules; }).config;
  workstation = evaluate [
    vanirModule
    { sauce.system.user = lib.mkForce "tester"; }
  ];
  odin = evaluate [
    odinModule
    { sauce.system.user = lib.mkForce "tester"; }
  ];
  tyr = evaluate [
    tyrModule
    { sauce.system.user = lib.mkForce "tester"; }
  ];
  serverSsh = evaluate [
    ../flakes/headless/default.nix
    ../flakes/headless/ssh.nix
  ];
  k3sServer = evaluate [
    ../flakes/headless/default.nix
    { sauce.system.k3s.enable = true; }
  ];
  swaySystems = map (
    profile:
    evaluate [
      profile
      { sauce.enable = true; }
    ]
  ) swayProfiles;
  sshKeys = import ../machines/ssh-keys.nix;
  hostKeys = [
    sshKeys.odin
    sshKeys.vanir
  ];
  plasma = evaluate [
    ../flakes/kde/profile.nix
    {
      sauce = {
        enable = true;
        machineRole = "workstation";
        desktopEnvironments = lib.mkForce [ "kde" ];
      };
    }
  ];
  backup = evaluate [
    ../flakes/headless/default.nix
    {
      sauce.system.backup = {
        enable = true;
        repository = "sftp:backup@example.invalid:/backups/tester";
      };
    }
  ];
  withoutMaintenance = evaluate [
    ../flakes/headless/default.nix
    { sauce.system.maintenance.enable = false; }
  ];
  invalidCredentials = evaluate [
    ../flakes/headless/default.nix
    ../flakes/headless/ssh.nix
    ../flakes/headless/devbox.nix
    { sauce.system.devbox.codeServerEnvironmentFile = "/nix/store/unsafe-env"; }
  ];
  invalidBackup = evaluate [
    ../flakes/headless/default.nix
    {
      sauce.system.backup.enable = true;
    }
  ];
  assertSsh =
    c:
    assert c.networking.firewall.enable;
    assert c.networking.firewall.backend == "firewalld";
    assert c.services.firewalld.settings.DefaultZone == "drop";
    assert c.services.firewalld.zones.tailscale.interfaces == [ "tailscale0" ];
    assert c.services.openssh.settings.PasswordAuthentication == false;
    assert c.services.openssh.settings.KbdInteractiveAuthentication == false;
    assert c.services.openssh.settings.PermitRootLogin == "no";
    assert c.services.openssh.openFirewall == false;
    assert c.sauce.system.ssh.authorizedKeysFile == "/etc/ssh/sauce-authorized-keys/%u";
    assert lib.elem c.sauce.system.ssh.authorizedKeysFile c.services.openssh.authorizedKeysFiles;
    true;
  checkPlymouthScale =
    c: scale:
    assert c.boot.plymouth.enable;
    ''
      for config in \
        ${c.boot.initrd.systemd.contents."/etc/plymouth/plymouthd.conf".source} \
        ${c.environment.etc."plymouth/plymouthd.conf".source}; do
        test "$(grep '^DeviceScale=' "$config")" = 'DeviceScale=${toString scale}'
      done
    '';
  assertDevbox =
    c:
    let
      service = c.systemd.services.code-server.serviceConfig;
      account = c.users.users.${service.User};
    in
    assert c.services.caddy.enable;
    assert c.services.code-server.enable;
    assert c.services.code-server.auth == "password";
    assert c.services.code-server.host == "127.0.0.1";
    assert service.EnvironmentFile == c.sauce.system.devbox.codeServerEnvironmentFile;
    assert service.User != c.sauce.system.user;
    assert service.Group == service.User;
    assert account.isSystemUser;
    assert account.extraGroups == [ ];
    assert account.home == "/var/lib/${service.StateDirectory}";
    assert service.StateDirectoryMode == "0700";
    assert service.ProtectHome;
    assert service.NoNewPrivileges;
    assert lib.elem "-${c.sauce.system.homeDirectory}" service.InaccessiblePaths;
    true;
in
assert workstation.nixpkgs.config.allowUnfree;
assert workstation.services.displayManager.ly.enable;
assert workstation.xdg.portal.config.cosmic."org.freedesktop.impl.portal.Settings" == "gtk";
assert workstation.xdg.portal.config.cosmic.default == "cosmic;gtk";
assert lib.elem pkgs.xdg-desktop-portal-gtk workstation.xdg.portal.extraPortals;
assert workstation.security.pam.services.ly.rules.auth.login.modulePath == "login";
assert workstation.services.fprintd.enable;
assert workstation.security.pam.services.login.rules.auth.unix.control == "sufficient";
assert workstation.security.pam.services.login.rules.auth.fprintd.control == "sufficient";
assert workstation.security.pam.services.login.rules.auth.fprintd.enable;
assert
  workstation.security.pam.services.login.rules.auth.unix.order
  < workstation.security.pam.services.login.rules.auth.fprintd.order;
assert
  workstation.security.pam.services.login.rules.auth.fprintd.order
  < workstation.security.pam.services.login.rules.auth.deny.order;
assert !(serverSsh.services.fprintd.enable);
assert !serverSsh.boot.plymouth.enable;
assert workstation.hardware.rtl-sdr.enable;
assert lib.elem "plugdev" workstation.users.users.tester.extraGroups;
assert lib.elem workstation.hardware.rtl-sdr.package workstation.services.udev.packages;
assert lib.elem workstation.hardware.rtl-sdr.package workstation.environment.systemPackages;
assert lib.all (module: lib.elem module workstation.boot.blacklistedKernelModules) [
  "dvb_usb_rtl28xxu"
  "e4000"
  "rtl2832"
];
assert !(serverSsh.hardware.rtl-sdr.enable);
assert !(lib.elem "plugdev" serverSsh.users.users.tester.extraGroups);
assert workstation.hardware.bluetooth.enable;
assert workstation.hardware.bluetooth.powerOnBoot;
assert !(workstation.services.blueman.enable);
assert workstation.services.pipewire.enable;
assert workstation.services.pipewire.alsa.enable;
assert workstation.services.pipewire.pulse.enable;
assert !(workstation.services.pipewire.jack.enable);
assert lib.elem pkgs.pipewire.jack workstation.environment.systemPackages;
assert workstation.services.pipewire.wireplumber.enable;
assert workstation.security.rtkit.enable;
assert lib.all (module: lib.elem module workstation.boot.kernelModules) [
  "snd-seq"
  "snd-rawmidi"
  "snd_hda_intel"
  "snd_hda_codec_hdmi"
];
assert
  workstation.services.pipewire.wireplumber.extraConfig."51-sauce-audio"."wireplumber.settings"."bluetooth.autoswitch-to-headset-profile";
assert
  workstation.services.pipewire.wireplumber.extraConfig."51-sauce-audio"."monitor.bluez.properties"."bluez5.enable-msbc";
assert
  workstation.services.pipewire.wireplumber.extraConfig."51-sauce-audio"."wireplumber.profiles".main."monitor.alsa-midi"
  == "required";
assert
  workstation.services.pipewire.extraConfig.jack."20-sauce-midi"."jack.properties"."jack.show-midi";
assert lib.all (name: lib.elem name (map lib.getName workstation.environment.systemPackages)) [
  "alsa-utils"
  "qpwgraph"
];
assert !(serverSsh.services.pipewire.jack.enable);
assert !(lib.elem pkgs.pipewire.jack serverSsh.environment.systemPackages);
assert !(serverSsh.hardware.bluetooth.enable);
assert !(serverSsh.services.pipewire.wireplumber.extraConfig ? "51-sauce-audio");
assert lib.elem pkgs.fontconfig workstation.programs.nix-ld.libraries;
assert !(lib.elem pkgs.fontconfig serverSsh.programs.nix-ld.libraries);
assert workstation.systemd.services.sauce-clamav-scan.restartIfChanged == false;
assert workstation.systemd.services.sauce-clamav-scan.wantedBy == [ ];
assert workstation.systemd.timers.sauce-clamav-scan.wantedBy == [ "timers.target" ];
assert workstation.security.polkit.enable;
assert lib.elem workstation.sauce.packageOverrides.bitwarden workstation.environment.systemPackages;
assert lib.elem workstation.sauce.packageOverrides.bitwarden
  workstation.home-manager.users.tester.home.packages;
assert workstation.sauce.packageOverrides.bitwarden ? sauceTrayIcon;
assert lib.elem "bitwarden-desktop" (map lib.getName workstation.environment.systemPackages);
assert lib.elem "/share/polkit-1" workstation.environment.pathsToLink;
assert !(lib.elem "bitwarden-desktop" (map lib.getName serverSsh.environment.systemPackages));
assert lib.hasInfix "SIGNAL_PASSWORD_STORE=gnome-libsecret"
  workstation.home-manager.users.tester.xdg.dataFile."flatpak/overrides/org.signal.Signal".text;
assert
  !(builtins.hasAttr "flatpak/overrides/org.signal.Signal" serverSsh.home-manager.users.tester.xdg.dataFile);
assert workstation.services.libinput.enable;
assert lib.elem "xinput" (map lib.getName workstation.environment.systemPackages);
assert !(lib.elem "xinput" (map lib.getName serverSsh.environment.systemPackages));
assert workstation.services.xserver.videoDrivers == [ "modesetting" ];
assert lib.all (name: lib.elem name (map lib.getName workstation.hardware.graphics.extraPackages)) [
  "intel-media-driver"
  "vpl-gpu-rt"
];
assert workstation.sauce.machineRole == "workstation";
assert workstation.services.displayManager.defaultSession == "sway";
assert lib.elem "k3s" workstation.sauce.tools;
assert !workstation.services.k3s.enable;
assert !(lib.elem "k3s" k3sServer.sauce.tools);
assert k3sServer.services.k3s.enable;
assert workstation.services.desktopManager.cosmic.enable;
assert !(workstation.home-manager.users.tester.xdg.configFile ? "autostart/sauce-power.desktop");
assert !workstation.services.desktopManager.plasma6.enable;
assert workstation.sauce.sway.terminal == "alacritty";
assert !(lib.elem "foot" workstation.sauce.guiApps);
assert !(builtins.hasAttr "foot" workstation.home-manager.users.tester.xdg.configFile);
assert lib.hasInfix "set $term alacritty"
  workstation.home-manager.users.tester.xdg.configFile."sway/config".text;
assert lib.hasInfix "terminal=alacritty -e"
  workstation.home-manager.users.tester.xdg.configFile."fuzzel/fuzzel.ini".text;
assert workstation.programs.sway.enable;
assert workstation.programs.uwsm.enable;
assert lib.hasInfix "export NVM_DIR=\"$HOME/.nvm\""
  workstation.home-manager.users.tester.programs.bash.initExtra;
assert lib.hasInfix "/nvm.sh" workstation.home-manager.users.tester.programs.bash.initExtra;
assert lib.hasInfix "/nvm.sh" workstation.home-manager.users.tester.programs.zsh.initContent;
assert !(lib.hasInfix "fnm env" workstation.home-manager.users.tester.programs.bash.initExtra);
assert !(lib.elem "fnm" (map lib.getName workstation.home-manager.users.tester.home.packages));
assert workstation.sauce.system.tailscale;
assert workstation.home-manager.users.tester.services.tailscale-systray.enable;
assert workstation.home-manager.users.tester.services.tailscale-systray.theme == "dark:nobg";
assert lib.any (lib.hasInfix "--theme dark:nobg")
  workstation.home-manager.users.tester.systemd.user.services.tailscale-systray.Service.ExecStart;
assert assertSsh workstation;
assert !workstation.services.caddy.enable;
assert !workstation.services.code-server.enable;
assert
  workstation.sauce.system.devbox.codeServerEnvironmentFile == "/run/secrets/sauce-code-server.env";
assert lib.all (name: lib.elem name workstation.sauce.tools) [
  "bitwarden-cli"
  "wrangler"
  "nvim"
  "docker"
  "rustup"
  "pi"
];
assert lib.all (name: lib.elem name workstation.sauce.guiApps) [
  "obsidian"
  "reaper"
  "nam"
  "guitarix"
  "ardour"
  "lmms"
  "zrythm"
  "qtractor"
  "helio"
  "byod"
  "kdenlive"
  "shotcut"
  "davinci-resolve"
  "gimp"
  "bitwarden"
  "firefox"
  "alacritty"
];
assert lib.all (name: lib.elem name workstation.sauce.flatpaks) [
  "discord"
  "signal"
  "lutris"
  "retroarch"
  "easyeffects"
];
assert workstation.programs.steam.enable;
assert odin.programs.steam.enable;
assert odin.networking.hostName == "odin";
assert lib.elem "m-flasher" (map lib.getName workstation.home-manager.users.tester.home.packages);
assert lib.elem "m-flasher" (map lib.getName odin.home-manager.users.tester.home.packages);
assert lib.elem "sg" workstation.boot.kernelModules;
assert lib.elem "sg" odin.boot.kernelModules;
assert lib.elem "m-flasher" (map lib.getName workstation.services.udev.packages);
assert lib.elem "m-flasher" (map lib.getName odin.services.udev.packages);
assert odin.sauce.machineRole == "workstation";
assert
  odin.sauce.system.devbox.codeServerEnvironmentFile == "/var/lib/sauce/secrets/code-server.env";
assert !workstation.services.resilio.enable;
assert !(workstation.systemd.services ? resilio);
assert odin.services.resilio.enable;
assert odin.services.resilio.enableWebUI;
assert odin.services.resilio.httpListenAddr == "0.0.0.0";
assert odin.services.resilio.httpListenPort == 9000;
assert
  odin.systemd.services.resilio.serviceConfig.EnvironmentFile
  == "/var/lib/sauce/secrets/resilio-webui.env";
assert
  let
    webPort = {
      port = 9000;
      protocol = "tcp";
    };
    zones = odin.services.firewalld.zones;
  in
  lib.elem webPort zones.tailscale.ports
  && !(zones ? resilio-lan)
  && lib.all (zone: !(lib.elem webPort zone.ports)) (
    lib.attrValues (removeAttrs zones [ "tailscale" ])
  )
  && lib.all (zone: !(lib.elem webPort zone.ports)) (
    lib.attrValues workstation.services.firewalld.zones
  );
assert lib.all (rule: lib.elem rule odin.systemd.tmpfiles.rules) [
  "d /srv/sync 2770 rslsync rslsync -"
  "d /srv/sync/downloads 2770 rslsync rslsync -"
];
assert odin.time.timeZone == workstation.time.timeZone;
assert odin.sauce.desktopEnvironments == workstation.sauce.desktopEnvironments;
assert odin.services.displayManager.defaultSession == "sway";
assert odin.sauce.sway.terminal == "alacritty";
assert odin.sauce.system.nvidia;
assert odin.sauce.system.plymouthScale == 1;
assert odin.boot.plymouth.extraConfig == "DeviceScale=1";
assert odin.sauce.system.keepAwakeOnAC;
assert odin.home-manager.users.tester.home.sessionVariables.SAUCE_POWER_KEEP_AWAKE_ON_AC == "1";
assert odin.home-manager.users.tester.services.tailscale-systray.enable;
assert odin.nixpkgs.config.allowUnfree;
assert lib.elem "nvidia" odin.services.xserver.videoDrivers;
assert lib.elem "modesetting" odin.services.xserver.videoDrivers;
assert lib.all (name: lib.elem name (map lib.getName odin.hardware.graphics.extraPackages)) [
  "intel-media-driver"
  "vpl-gpu-rt"
];
assert odin.hardware.nvidia.modesetting.enable;
assert lib.elem "--unsupported-gpu" odin.programs.sway.extraOptions;
assert assertSsh odin;
assert assertDevbox odin;
assert odin.services.openssh.enable;
assert odin.services.caddy.enable;
assert !odin.services.caddy.openFirewall;
assert odin.services.caddy.virtualHosts.":80".listenAddresses == [ "{$TAILSCALE_IP}" ];
assert lib.hasInfix "handle_path /strata/*" odin.services.caddy.virtualHosts.":80".extraConfig;
assert lib.hasInfix "reverse_proxy 127.0.0.1:8792"
  odin.services.caddy.virtualHosts.":80".extraConfig;
assert lib.hasInfix "reverse_proxy 127.0.0.1:8080"
  odin.services.caddy.virtualHosts.":80".extraConfig;
assert
  !(lib.elem {
    port = 8792;
    protocol = "tcp";
  } odin.services.firewalld.zones.tailscale.ports);
assert lib.hasInfix
  "@strataApi path /health /v1/models /v1/chat/completions /v1/messages /v1/responses"
  odin.services.caddy.virtualHosts.":80".extraConfig;
assert odin.virtualisation.docker.enable;
assert odin.virtualisation.oci-containers.backend == "docker";
assert odin.hardware.nvidia-container-toolkit.enable;
assert odin.virtualisation.oci-containers.containers.strata.ports == [ "127.0.0.1:8792:8080" ];
assert odin.virtualisation.oci-containers.containers.strata.devices == [ "nvidia.com/gpu=all" ];
assert
  odin.virtualisation.oci-containers.containers.strata.environment.API_KEY_FILE
  == "/run/strata-api-key";
assert
  odin.systemd.services.docker-strata.unitConfig.ConditionFileNotEmpty
  == "/var/lib/sauce/secrets/strata-api-key";
assert !(workstation.virtualisation.oci-containers.containers ? strata);
assert !(tyr.virtualisation.oci-containers.containers ? strata);
assert odin.sauce.system.devbox.lmstudio.enable;
assert odin.services.caddy.virtualHosts."http://:1234".listenAddresses == [ "{$TAILSCALE_IP}" ];
assert lib.hasInfix "reverse_proxy 127.0.0.1:1234"
  odin.services.caddy.virtualHosts."http://:1234".extraConfig;
assert lib.elem {
  port = 1234;
  protocol = "tcp";
} odin.services.firewalld.zones.tailscale.ports;
assert !(serverSsh.services.caddy.virtualHosts ? "http://:1234");
assert
  !(lib.elem {
    port = 1234;
    protocol = "tcp";
  } serverSsh.services.firewalld.zones.tailscale.ports);
assert !tyr.services.caddy.enable;
assert tyr.networking.hostName == "tyr";
assert tyr.services.kolide-launcher.enable;
assert
  tyr.systemd.services.kolide-launcher.unitConfig.ConditionPathExists == "/etc/kolide-k2/secret";
assert tyr.programs.nix-ld.enable;
assert
  tyr.systemd.services.orbit.environment.ORBIT_FLEET_URL == "https://grafanalabs.cloud.fleetdm.com";
assert tyr.systemd.services.orbit.environment.ORBIT_FLEET_DESKTOP == "true";
assert
  tyr.systemd.services.orbit.serviceConfig.LoadCredential
  == "enroll-secret:/var/lib/sauce/secrets/fleet-enroll-secret";
assert !(workstation.systemd.services ? orbit);
assert !(odin.systemd.services ? orbit);
assert !(workstation.systemd.services ? kolide-launcher);
assert !(odin.systemd.services ? kolide-launcher);
assert !tyr.services.resilio.enable;
assert !(tyr.systemd.services ? resilio);
assert tyr.sauce.machineRole == "workstation";
assert tyr.time.timeZone == workstation.time.timeZone;
assert tyr.sauce.desktopEnvironments == workstation.sauce.desktopEnvironments;
assert tyr.services.displayManager.defaultSession == "sway";
assert tyr.sauce.sway.terminal == "alacritty";
assert tyr.services.fprintd.enable;
assert !tyr.services.fprintd.enablePam;
assert tyr.security.pam.services.sudo.rules.auth.fprintd.enable;
assert tyr.security.pam.services.sudo.rules.auth.fprintd.control == "sufficient";
assert tyr.security.pam.services.sudo.rules.auth.unix.enable;
assert !tyr.security.pam.services.login.rules.auth.fprintd.enable;
assert tyr.sauce.system.nvidia;
assert lib.elem "nvidia" tyr.services.xserver.videoDrivers;
assert lib.elem "modesetting" tyr.services.xserver.videoDrivers;
assert tyr.hardware.nvidia.modesetting.enable;
assert lib.elem "--unsupported-gpu" tyr.programs.sway.extraOptions;
assert lib.all (name: lib.elem name (map lib.getName tyr.hardware.graphics.extraPackages)) [
  "intel-media-driver"
  "vpl-gpu-rt"
];
assert tyr.sauce.system.tailscale;
assert tyr.boot.plymouth.theme == "grafana";
assert lib.elem "grafana-plymouth-theme" (map lib.getName tyr.boot.plymouth.themePackages);
assert tyr.sauce.pi.extensions == workstation.sauce.pi.extensions;
assert lib.elem "sauce-pi-extensions" (map lib.getName tyr.home-manager.users.tester.home.packages);
assert !tyr.services.openssh.enable;
assert !tyr.services.caddy.enable;
assert !tyr.services.code-server.enable;
assert !tyr.programs.steam.enable;
assert !(lib.elem "wine" tyr.sauce.emulators);
assert !(lib.elem "lutris" tyr.sauce.flatpaks);
assert !(lib.elem "retroarch" tyr.sauce.flatpaks);
assert lib.all (name: lib.elem name tyr.sauce.tools) [
  "aws"
  "azure-cli"
  "gcloud"
  "gcx"
  "claude-code"
];
assert lib.elem pkgs.gcx tyr.home-manager.users.tester.home.packages;
assert lib.all (name: lib.elem name tyr.sauce.guiApps) [
  "codex"
];
assert lib.all (name: lib.elem name tyr.sauce.flatpaks) [
  "slack"
  "zoom"
];
assert assertSsh serverSsh;
assert serverSsh.users.users.tester.openssh.authorizedKeys.keys == [ ];
assert workstation.users.users.tester.openssh.authorizedKeys.keys == hostKeys;
assert odin.users.users.tester.openssh.authorizedKeys.keys == hostKeys;
assert lib.all (c: c.programs.sway.enable && c.programs.uwsm.enable) swaySystems;
assert !serverSsh.services.caddy.enable;
assert !(serverSsh.home-manager.users.tester.home.activation ? seedPhotoGimp);
assert workstation.home-manager.users.tester.home.activation ? seedPhotoGimp;
assert !serverSsh.services.code-server.enable;
assert
  serverSsh.services.firewalld.zones.tailscale.ports == [
    {
      port = 22;
      protocol = "tcp";
    }
  ];
assert
  serverSsh.sauce.system.devbox.codeServerEnvironmentFile == "/run/secrets/sauce-code-server.env";
assert !serverSsh.home-manager.users.tester.services.tailscale-systray.enable;
assert !plasma.home-manager.users.tester.services.tailscale-systray.enable;
assert plasma.services.displayManager.defaultSession == "plasma";
assert serverSsh.nix.gc.automatic;
assert serverSsh.nix.gc.options == "--delete-older-than 30d";
assert serverSsh.nix.optimise.automatic;
assert serverSsh.services.restic.backups == { };
assert backup.services.restic.backups.sauce.runCheck;
assert backup.services.restic.backups.sauce.checkOpts == [ "--read-data-subset=1/10" ];
assert lib.elem "--keep-monthly 12" backup.services.restic.backups.sauce.pruneOpts;
assert !withoutMaintenance.nix.gc.automatic;
assert !withoutMaintenance.nix.optimise.automatic;
assert lib.any (
  a: !a.assertion && a.message == "Set sauce.system.backup.repository before enabling backups."
) invalidBackup.assertions;
assert lib.any (
  a:
  !a.assertion
  &&
    a.message
    == "sauce.system.devbox.codeServerEnvironmentFile must be an absolute runtime path outside /nix/store."
) invalidCredentials.assertions;
builtins.deepSeq
  (map (c: c.system.build.toplevel.drvPath) [
    serverSsh
    plasma
    withoutMaintenance
    backup
    workstation
    odin
  ])
  (
    pkgs.runCommand "sauce-nixos-configuration-tests" { } ''
      ${checkPlymouthScale workstation 2}
      ${checkPlymouthScale odin 1}
      ${checkPlymouthScale tyr 1}
      touch "$out"
    ''
  )
