{ lib, ... }:
{
  sauce = {
    guiApps = lib.mkDefault [
      "sdrpp"
      "gqrx"
      "qdmr"
    ];
    flatpaks = lib.mkDefault [ "chirp" ];
  };
}
