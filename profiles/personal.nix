{ lib, ... }:
{
  sauce = {
    tools = lib.mkDefault [
      "bitwarden-cli"
      "wrangler"
    ];
    guiApps = lib.mkDefault [
      "bitwarden"
      "gimp"
      "winbox"
    ];
    photoGimp = lib.mkDefault true;
    signalKeyring = lib.mkDefault true;
    flatpaks = lib.mkDefault [
      "discord"
      "signal"
    ];
  };

}
