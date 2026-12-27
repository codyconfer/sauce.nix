{
  lib,
  pkgs,
  ...
}:
{
  sauce = {
    machineRole = lib.mkDefault "workstation";
    tools = lib.mkDefault [
      "bitwarden-cli"
    ];
    guiApps = lib.mkDefault (
      [
        "firefox"
        "sway"
        "alacritty"
        "obsidian"
        "typora"
        "libreoffice"
        "bitwarden"
        "remmina"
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
