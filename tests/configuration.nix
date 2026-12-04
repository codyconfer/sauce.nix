{
  pkgs,
  workstation,
  personal,
  server,
}:
let
  inherit (pkgs) lib;
  swayText = workstation.config.xdg.configFile."sway/config".text;
  waybarSwayText = workstation.config.xdg.configFile."waybar/config-sway.jsonc".text;
  flatpakText = lib.concatStringsSep " " workstation.config.systemd.user.services.sauce-flatpaks.Service.ExecStart;
  serverFiles = builtins.attrNames server.config.xdg.configFile;
  cosmicPackages = [
    pkgs.forecast
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-workspace-icons
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-eyedropper
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-privacy-indicator
    (import ../packages/cosmic { inherit pkgs; }).kdeconnect
    (import ../packages/cosmic { inherit pkgs; }).caffeine-applet
    (import ../packages/cosmic { inherit pkgs; }).clipboard-manager
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-world-clock
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-trash
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-status-hub
    (import ../packages/cosmic { inherit pkgs; }).cosmic-ext-applet-weather
  ];
in
assert lib.hasInfix "SIGNAL_PASSWORD_STORE=gnome-libsecret" (
  personal.config.xdg.dataFile."flatpak/overrides/org.signal.Signal".text
);
assert lib.elem "gimp" workstation.config.sauce.guiApps;
assert lib.elem pkgs.gimp workstation.config.home.packages;
assert lib.all (package: !(lib.elem package server.config.home.packages)) [
  pkgs.gimp
  personal.config.sauce.packageOverrides.byod
  pkgs.kdePackages.kdenlive
  pkgs.shotcut
  pkgs.davinci-resolve
];
assert workstation.config.home.activation ? seedPhotoGimp;
assert personal.config.home.activation ? seedPhotoGimp;
assert !(server.config.home.activation ? seedPhotoGimp);
assert lib.elem "affinity" workstation.config.sauce.guiApps;
assert lib.elem pkgs.affinity-v3 workstation.config.home.packages;
assert lib.elem pkgs.affinity-v3 personal.config.home.packages;
assert !(lib.elem pkgs.affinity-v3 server.config.home.packages);
assert personal.config.sauce.packageOverrides.bitwarden ? sauceTrayIcon;
assert lib.elem personal.config.sauce.packageOverrides.bitwarden personal.config.home.packages;
assert !(lib.elem personal.config.sauce.packageOverrides.bitwarden server.config.home.packages);
assert !(builtins.hasAttr "flatpak/overrides/org.signal.Signal" workstation.config.xdg.dataFile);
assert !(builtins.hasAttr "flatpak/overrides/org.signal.Signal" server.config.xdg.dataFile);
assert workstation.config.sauce.machineRole == "workstation";
assert
  (builtins.fromJSON workstation.config.home.file.".pi/web-search.json".text).summaryModel
  == "openai-codex/gpt-6-luna";
assert lib.elem "sway" workstation.config.sauce.desktopEnvironments;
assert lib.elem "kde" workstation.config.sauce.desktopEnvironments;
assert lib.elem "cosmic" workstation.config.sauce.desktopEnvironments;
assert lib.all (home: home.config.gtk.enable && home.config.gtk.colorScheme == "dark") [
  workstation
  personal
];
assert lib.all
  (
    version:
    lib.hasInfix "gtk-theme-name=Adwaita-dark" (
      personal.config.xdg.configFile."gtk-${version}.0/settings.ini".text
    )
    && lib.hasInfix "gtk-application-prefer-dark-theme=1" (
      personal.config.xdg.configFile."gtk-${version}.0/settings.ini".text
    )
  )
  [
    "3"
    "4"
  ];
assert personal.config.dconf.settings."org/gnome/desktop/interface".color-scheme == "prefer-dark";
assert lib.all
  (
    home:
    home.config.dconf.settings."org/gnome/desktop/wm/preferences".button-layout
    == ":minimize,maximize,close"
    &&
      lib.all
        (
          version:
          lib.hasInfix "gtk-decoration-layout=:minimize,maximize,close" (
            home.config.xdg.configFile."gtk-${version}.0/settings.ini".text
          )
        )
        [
          "3"
          "4"
        ]
  )
  [
    workstation
    personal
  ];
assert !(server.config.dconf.settings."org/gnome/desktop/wm/preferences" ? button-layout);
assert !server.config.gtk.enable;
assert !(builtins.hasAttr "gtk-3.0/settings.ini" server.config.xdg.configFile);
assert !(builtins.hasAttr "gtk-4.0/settings.ini" server.config.xdg.configFile);
assert builtins.length cosmicPackages == 11;
assert lib.all (package: lib.elem package workstation.config.home.packages) cosmicPackages;
assert lib.all (package: !(lib.elem package server.config.home.packages)) cosmicPackages;
assert !(builtins.hasAttr "cosmic" workstation.config.xdg.configFile);
assert !(builtins.hasAttr "cosmic" server.config.xdg.configFile);
assert lib.elem "gnome" workstation.config.sauce.desktopEnvironments;
assert lib.all (app: lib.elem app workstation.config.sauce.guiApps) [
  "firefox"
  "sway"
  "alacritty"
  "reaper"
  "nam"
  "guitarix"
  "ardour"
  "lmms"
  "zrythm"
  "qtractor"
  "helio"
  "byod"
  "gimp"
  "affinity"
  "kdenlive"
  "shotcut"
  "davinci-resolve"
  "obsidian"
  "typora"
  "libreoffice"
];
assert lib.all (package: lib.elem package workstation.config.home.packages) [
  pkgs.obsidian
  pkgs.typora
  pkgs.libreoffice
  pkgs.neural-amp-modeler-lv2
  pkgs.guitarix
  pkgs.zrythm
  pkgs.qtractor
  pkgs.helio-workstation
  pkgs.lmms
  pkgs.ardour
  pkgs.reaper
  personal.config.sauce.packageOverrides.byod
  pkgs.kdePackages.kdenlive
  pkgs.shotcut
  pkgs.davinci-resolve
  pkgs.gimp
  pkgs.affinity-v3
];
assert lib.all (app: lib.elem app workstation.config.sauce.flatpaks) [
  "slack"
  "easyeffects"
  "zen"
];
assert lib.all (app: lib.elem app workstation.config.sauce.media) [
  "vlc"
  "audacious"
  "quodlibet"
  "ffmpeg"
];
assert lib.all (app: lib.elem app workstation.config.sauce.guiApps) [
  "sourcegit"
  "vscode"
  "zed"
  "docker"
  "podman-desktop"
  "ghidra"
  "jetbrains-toolbox"
  "lmstudio"
];
assert lib.elem pkgs.podman-desktop workstation.config.home.packages;
assert lib.all (app: lib.elem app workstation.config.sauce.guiApps) [
  "gnuradio"
  "sdrpp"
  "gqrx"
  "qdmr"
];
assert lib.elem "chirp" workstation.config.sauce.flatpaks;
assert lib.elem "obs-studio" workstation.config.sauce.flatpaks;
assert lib.elem "sonic-pi" workstation.config.sauce.flatpaks;
assert lib.all (package: lib.elem package workstation.config.home.packages) [
  pkgs.sdrpp
  pkgs.gqrx
];
assert lib.all (package: !(lib.elem package server.config.home.packages)) [
  pkgs.sdrpp
  pkgs.gqrx
];
assert lib.elem pkgs.nil workstation.config.home.packages;
assert lib.elem pkgs.nixd workstation.config.home.packages;
assert lib.elem pkgs.direnv workstation.config.home.packages;
assert lib.elem pkgs.deadnix workstation.config.home.packages;
assert lib.elem pkgs.statix workstation.config.home.packages;
assert lib.elem pkgs.shellcheck workstation.config.home.packages;
assert lib.elem pkgs.shfmt workstation.config.home.packages;
assert lib.elem pkgs.pre-commit workstation.config.home.packages;
assert workstation.config.programs.direnv.enable;
assert workstation.config.programs.direnv.enableBashIntegration;
assert workstation.config.programs.direnv.enableZshIntegration;
assert workstation.config.programs.direnv.nix-direnv.enable;
assert
  (builtins.fromJSON (
    builtins.unsafeDiscardStringContext workstation.config.xdg.configFile."zed/settings.json".text
  )).theme == "Tokyo Night";
assert
  (builtins.fromJSON (
    builtins.unsafeDiscardStringContext workstation.config.xdg.configFile."zed/settings.json".text
  )).vim_mode == true;
assert
  (builtins.fromJSON (
    builtins.unsafeDiscardStringContext workstation.config.xdg.configFile."zed/settings.json".text
  )).buffer_font_size == 11;
assert
  (builtins.fromJSON (
    builtins.unsafeDiscardStringContext workstation.config.xdg.configFile."zed/settings.json".text
  )).buffer_font_family == "Hack Nerd Font";
assert
  (builtins.fromJSON (
    builtins.unsafeDiscardStringContext workstation.config.xdg.configFile."zed/settings.json".text
  )).lsp.nil.binary.path == lib.getExe pkgs.nil;
assert
  (builtins.fromJSON (
    builtins.unsafeDiscardStringContext workstation.config.xdg.configFile."zed/settings.json".text
  )).lsp.nixd.binary.path == lib.getExe pkgs.nixd;
assert !(builtins.hasAttr "zed/settings.json" server.config.xdg.configFile);
assert !(lib.elem pkgs.nil server.config.home.packages);
assert lib.hasInfix "swayr switch-window" swayText;
assert lib.hasInfix "set $term alacritty" swayText;
assert lib.hasInfix "sway/workspaces" waybarSwayText;
assert !(lib.hasInfix "40.6" (swayText + waybarSwayText));
assert lib.hasInfix "grimshot copy area" swayText;
assert lib.hasInfix "sauce-power" swayText;
assert !(lib.hasInfix "$bin/zofi" swayText);
assert !(lib.hasInfix "$bin/lumactl" swayText);
assert lib.hasInfix "sauce-flatpaks" flatpakText;
assert lib.hasInfix "com.github.wwmm.easyeffects --gapplication-service" (
  lib.concatStringsSep " " workstation.config.systemd.user.services.sauce-easyeffects.Service.ExecStart
);
assert
  workstation.config.systemd.user.services.sauce-easyeffects.Install.WantedBy == [
    "graphical-session.target"
  ];
assert !(builtins.hasAttr "sauce-easyeffects" server.config.systemd.user.services);
assert server.config.sauce.machineRole == "server";
assert builtins.elem "sway" server.config.sauce.guiApps;
assert server.config.sauce.flatpaks == [ "signal" ];
assert !(builtins.elem "sway/config" serverFiles);
assert !(builtins.hasAttr "sauce-flatpaks" server.config.systemd.user.services);
assert !(builtins.elem pkgs.vlc server.config.home.packages);
assert builtins.elem pkgs.ffmpeg server.config.home.packages;
pkgs.runCommand "sauce-configuration-tests" { } ''
  init=${lib.getExe (import ../packages/photogimp.nix { inherit pkgs; })}
  target="$TMPDIR/GIMP/3.2"
  mkdir -p "$target"
  echo original > "$target/gimprc"
  "$init" "$target"
  test -f "$target/shortcutsrc"
  test -w "$target/gimprc"
  grep -qx original "$target".photogimp-backup.*/gimprc
  echo customized > "$target/gimprc"
  "$init" "$target"
  grep -qx customized "$target/gimprc"
  "$init" "$TMPDIR/fresh/GIMP/3.2"
  test -f "$TMPDIR/fresh/GIMP/3.2/.sauce-photogimp-initialized"
  ln -s "$target" "$TMPDIR/symlink"
  # A symlink without our marker must be rejected rather than overwritten.
  mkdir "$TMPDIR/untouched"
  ln -s "$TMPDIR/untouched" "$TMPDIR/unsafe"
  if "$init" "$TMPDIR/unsafe"; then
    echo "PhotoGIMP unexpectedly accepted a symlink" >&2
    exit 1
  fi
  touch "$out"
''
