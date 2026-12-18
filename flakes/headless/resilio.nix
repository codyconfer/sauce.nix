{ lib, ... }:
{
  sauce.system.rslsync = lib.mkDefault true;
  services.resilio.enableWebUI = lib.mkDefault true;
}
