{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  enabled = cfg.enable && cfg.machineRole != "server" && builtins.elem "sway" cfg.desktopEnvironments;
  lyWaylandSessions = pkgs.runCommand "sauce-ly-wayland-sessions" { } ''
    mkdir -p "$out"
    cp -a ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions/. "$out/"
    chmod u+w "$out"
    for session in "$out"/*.desktop; do
      if [ -e "''${session%.desktop}-uwsm.desktop" ]; then
        rm "$session"
      fi
    done
    # NixOS's generic session wrapper starts a fake graphical-session target
    # for desktops it doesn't recognize as systemd-aware. That target conflicts
    # with UWSM, which starts and owns the real graphical-session targets.
    # Mark this entry systemd-aware so Ly's wrapper leaves those targets alone.
    if [ -e "$out/sway-uwsm.desktop" ]; then
      sed '/^Type=Application$/i DesktopNames=sway;X-NIXOS-SYSTEMD-AWARE;' \
        "$out/sway-uwsm.desktop" > "$out/sway-uwsm.desktop.tmp"
      mv "$out/sway-uwsm.desktop.tmp" "$out/sway-uwsm.desktop"
    fi
  '';
in
{
  config = lib.mkIf enabled {
    services.displayManager.defaultSession = lib.mkOverride 900 "sway";
    services.displayManager.ly.settings.waylandsessions = toString lyWaylandSessions;
    security.pam.services.swaylock = { };
    programs.sway = {
      enable = true;
      wrapperFeatures.gtk = true;
    };
    programs.uwsm = {
      enable = true;
      waylandCompositors.sway = {
        prettyName = "Sway";
        binPath = "/run/current-system/sw/bin/sway";
      };
    };
    security.polkit.enable = true;
    hardware.i2c.enable = true;
    users.users.${config.sauce.system.user}.extraGroups = [
      "video"
      "render"
      "i2c"
    ];
    fonts.packages = with pkgs; [
      nerd-fonts.hack
      nerd-fonts.terminess-ttf
      nerd-fonts.fira-code
      nerd-fonts.zed-mono
      nerd-fonts.jetbrains-mono
      nerd-fonts.ubuntu-mono
      nerd-fonts.shure-tech-mono
      nerd-fonts.sauce-code-pro
      (google-fonts.override {
        fonts = [
          "Bilbo"
          "Homemade Apple"
          "Over the Rainbow"
          "Grape Nuts"
          "Permanent Marker"
          "Lavishly Yours"
          "Italianno"
          "Quantico"
          "Titillium Web"
          "Playfair Display"
          "Newsreader"
          "Instrument Serif"
          "Forum"
          "Alegreya Sans SC"
        ];
      })
      rubik
      roboto
      cabin
      quicksand
      lato
      paratype-pt-serif
      font-awesome
    ];
  };
}
