{
  lib,
  pkgs,
  ...
}:
{
  sauce = {
    guiApps = lib.mkDefault (
      [
        "firefox"
        "sway"
        "alacritty"
        "obsidian"
        "typora"
        "libreoffice"
      ]
      ++ lib.optional (pkgs.stdenv.hostPlatform.system == "x86_64-linux") "balena-etcher"
    );
    flatpaks = lib.mkDefault [
      "slack"
      "easyeffects"
      "zen"
    ];
    media = lib.mkDefault [
      "vlc"
      "audacious"
      "quodlibet"
      "ffmpeg"
    ];
  };
}
