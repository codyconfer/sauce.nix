{ lib, ... }:
{
  sauce = {
    tools = lib.mkDefault [
      "wrangler"
    ];
    guiApps = lib.mkDefault [
      "winbox"
    ];
    signalKeyring = lib.mkDefault true;
    flatpaks = lib.mkDefault [
      "discord"
      "signal"
    ];
  };

}
