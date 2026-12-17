{ pkgs }:
let
  local = import ./default.nix { inherit pkgs; };
in
{
  inherit (pkgs) forecast;
  inherit (local)
    cosmic-ext-applet-workspace-icons
    cosmic-ext-applet-eyedropper
    cosmic-ext-applet-privacy-indicator
    kdeconnect
    caffeine-applet
    clipboard-manager
    cosmic-ext-applet-world-clock
    cosmic-ext-applet-trash
    cosmic-ext-applet-status-hub
    cosmic-ext-applet-weather
    ;
}
