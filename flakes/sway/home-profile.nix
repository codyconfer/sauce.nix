{ lib, options, ... }:
{
  imports = [ ./home.nix ];

  options.sauceSway = {
    terminal = lib.mkOption {
      type = lib.types.enum [
        "foot"
        "alacritty"
      ];
      default = "alacritty";
      description = "Terminal for the standalone Sway Home Manager profile.";
    };
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Additional Sway configuration appended in standalone Home Manager.";
    };
  };

  config = if options ? sauce.desktopEnvironments then import ./profile.nix { inherit lib; } else { };
}
