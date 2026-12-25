{ lib, ... }:
{
  programs.gamemode.enable = true;

  sauce = {
    emulators = lib.mkDefault [
      "steam"
      "wine"
    ];
    flatpaks = lib.mkDefault [
      "lutris"
      "retroarch"
    ];
  };
}
