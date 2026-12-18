{
  config,
  lib,
  pkgs,
  options,
  ...
}:
let
  integrated = options ? sauce.desktopEnvironments;
  enabled =
    !integrated
    || (
      config.sauce.enable
      && config.sauce.machineRole != "server"
      && lib.elem "sway" config.sauce.desktopEnvironments
    );
  cfg = if integrated then config.sauce.sway else config.sauceSway;
  latitude = cfg.latitude or null;
  longitude = cfg.longitude or null;
  locationConfigured = latitude != null && longitude != null;
  location = "${toString latitude},${toString longitude}";
  source = ./dotfiles/config;
  directories =
    names:
    lib.genAttrs names (name: {
      source = source + "/${name}";
      recursive = true;
    });
  swayConfig =
    lib.replaceStrings
      [
        "set $term foot"
        "set $bin ~/.local/bin"
        "$HOME/.config/waybar/config-sway.jsonc"
        "exec $app $bin/zofi clipd"
        "exec mkdir -p $EXPOSWAYDIR && $app $bin/exposwayd"
        "$bin/zofi launch"
        "$bin/zofi clipboard"
        "$bin/exposway"
        "$bin/swaycycle --prev"
        "$bin/swaycycle"
        "$bin/lumactl set +5%"
        "$bin/lumactl set -- -5%"
        "$bin/swaydim"
        "$bin/sway-screenshot -m output"
        "$bin/sway-screenshot -m region --clipboard-only"
        "$bin/sway-screenshot -m region"
        "$bin/sway-screenshot -m window"
        "flatpak run io.github.seadve.Kooha"
        "include sway-font-awesome/icons-wl"
        "include sway-font-awesome/icons-x11"
      ]
      [
        "set $term ${cfg.terminal}"
        "set $bin ${config.home.profileDirectory}/bin"
        (lib.escapeShellArg "${config.xdg.configHome}/waybar/config-sway.jsonc")
        "exec $app wl-paste --watch cliphist store"
        "exec $app swayrd"
        "fuzzel"
        "$bin/sauce-clipboard"
        "swayr switch-window"
        "swayr prev-window all"
        "swayr next-window all"
        "brightnessctl set +5%"
        "brightnessctl set 5%-"
        "brightnessctl set 15%"
        "grimshot save output"
        "grimshot copy area"
        "grimshot save area"
        "grimshot save active"
        "kooha"
        ""
        ""
      ]
      (builtins.readFile (source + /sway/config));
  waybarSource = builtins.fromJSON (builtins.readFile (source + /waybar/config.jsonc));
  waybarConfig =
    let
      config = waybarSource // {
        "modules-left" = [
          "sway/workspaces"
          "sway/mode"
        ];
        "modules-center" = [ "sway/window" ];
        "modules-right" = [
          "tray"
        ]
        ++ lib.optional locationConfigured "custom/weather"
        ++ [
          "pulseaudio"
          "battery"
          "clock"
        ];
      };
    in
    builtins.toJSON (
      if locationConfigured then
        config
        // {
          "custom/weather" = {
            exec = "${pkgs.wttrbar}/bin/wttrbar --nerd --mph --hide-conditions --location ${location} --custom-indicator '{ICON} {temp_C}°'";
            "return-type" = "json";
            format = "{}";
            interval = 1800;
            tooltip = true;
            "on-click" = "xdg-open https://wttr.in/${location}";
          };
        }
      else
        config
    );
  power = pkgs.writeShellScriptBin "sauce-power" (builtins.readFile ./dotfiles/bin/sauce-power);
  askpass = pkgs.writeShellScriptBin "sauce-askpass" (
    builtins.readFile (./dotfiles/bin + "/sauce-askpass")
  );
  clipboard = pkgs.writeShellApplication {
    name = "sauce-clipboard";
    runtimeInputs = [
      pkgs.cliphist
      pkgs.fuzzel
      pkgs.wl-clipboard
    ];
    text = ''
      selection=$(cliphist list | fuzzel --dmenu) || exit 0
      [ -n "$selection" ] || exit 0
      printf '%s\n' "$selection" | cliphist decode | wl-copy
    '';
  };
in
{
  config = lib.mkIf enabled {
    xdg.enable = lib.mkIf (!integrated) (lib.mkDefault true);
    fonts.fontconfig.enable = lib.mkIf (!integrated) (lib.mkDefault true);
    assertions = [
      {
        assertion = (latitude == null) == (longitude == null);
        message = "Set both sauce.sway.latitude and sauce.sway.longitude, or neither.";
      }
    ];
    home.packages =
      (with pkgs; [
        waybar
        fuzzel
        mako
        swayidle
        swaylock
        pavucontrol
        grim
        slurp
        wl-clipboard
        wl-clip-persist
        brightnessctl
        wlopm
        mpv
        swayimg
        waylogout
        uwsm
        libnotify
        imagemagick
        ddcutil
        cliphist
        kooha
        polkit_gnome
        pulseaudio
        procps
        util-linux
        gawk
        adwaita-icon-theme
        swaybg
        waypipe
        sway-contrib.grimshot
        sway-overfocus
        way-displays
        wayshot
        swayr
      ])
      ++ lib.optionals (!integrated) (
        with pkgs;
        [
          sway
          nerd-fonts.hack
          nerd-fonts.terminess-ttf
          rubik
          font-awesome
        ]
      )
      ++ lib.optional (!integrated || !(lib.elem cfg.terminal config.sauce.guiApps)) pkgs.${cfg.terminal}
      ++ lib.optionals locationConfigured [
        pkgs.wlsunset
        pkgs.wttrbar
      ]
      ++ (cfg.extraPackages or [ ])
      ++ [
        clipboard
        power
        askpass
      ];
    home.file = {
      ".local/bin/sauce-power".source = "${power}/bin/sauce-power";
      ".local/bin/sauce-askpass".source = "${askpass}/bin/sauce-askpass";
    };
    xdg.configFile =
      directories [
        "mako"
        "swayimg"
        "swaylock"
        "waylogout"
        "way-displays"
      ]
      // lib.optionalAttrs (cfg.terminal == "foot") (directories [ "foot" ])
      // lib.optionalAttrs (!integrated && cfg.terminal == "alacritty") (directories [ "alacritty" ])
      // lib.optionalAttrs (!integrated) (directories [ "mpv" ])
      // {
        "sway/config".text =
          swayConfig
          + lib.optionalString locationConfigured ''
            exec $app wlsunset -l ${toString latitude} -L ${toString longitude}
          ''
          + ''
            exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
          ''
          + (if integrated then "" else cfg.extraConfig);
        "fuzzel/fuzzel.ini".text =
          lib.replaceStrings [ "terminal=foot -e" ] [ "terminal=${cfg.terminal} -e" ]
            (builtins.readFile (source + /fuzzel/fuzzel.ini));
        "uwsm/env".source = source + /uwsm/env;
        "waybar/config-sway.jsonc".text = waybarConfig;
        "waybar/style.css".source = source + /waybar/style.css;
        "xdg-desktop-portal/sway-portals.conf".source = source + /xdg-desktop-portal/sway-portals.conf;
        "uwsm/env-sway".source = source + /uwsm/env-sway;
      };
  };
}
