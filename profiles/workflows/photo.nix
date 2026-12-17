{ lib, ... }:
{
  sauce = {
    guiApps = lib.mkDefault [
      "gimp"
      "digikam"
    ];
    photoGimp = lib.mkDefault true;
  };
}
