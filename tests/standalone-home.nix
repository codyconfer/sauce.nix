{
  pkgs,
  homeManagerConfiguration,
}:
let
  inherit (pkgs) lib;
  isolatedOutputs =
    name: path:
    let
      source = builtins.path { inherit name path; };
    in
    (import "${source}/flake.nix").outputs { };
  editor = (isolatedOutputs "standalone-editor" ../flakes/editor).homeManagerModules.default;
  sway = (isolatedOutputs "standalone-sway" ../flakes/sway).homeManagerModules.profile;
  evaluate =
    modules:
    homeManagerConfiguration {
      inherit pkgs;
      modules = modules ++ [
        {
          home.username = "tester";
          home.homeDirectory = "/home/tester";
          home.stateVersion = "25.11";
        }
      ];
    };
  editorOnly = evaluate [ editor ];
  swayOnly = evaluate [ sway ];
  combined = evaluate [
    editor
    sway
    {
      xdg.configHome = "/home/tester/settings";
      sauceSway.terminal = "foot";
      sauceSway.extraConfig = "# local Sway config";
      programs.neovim.defaultEditor = false;
    }
  ];
  swayConfig = combined.config.xdg.configFile."sway/config".text;
in
assert editorOnly.config.programs.neovim.enable;
assert editorOnly.config.xdg.configFile ? "nvim/lua/sauce/generated.lua";
assert !(editorOnly.config.xdg.configFile ? "sway/config");
assert editorOnly.activationPackage.drvPath != "";
assert lib.elem pkgs.sway swayOnly.config.home.packages;
assert lib.elem pkgs.alacritty swayOnly.config.home.packages;
assert swayOnly.config.xdg.configFile ? alacritty;
assert !swayOnly.config.programs.neovim.enable;
assert swayOnly.activationPackage.drvPath != "";
assert combined.config.programs.neovim.enable;
assert !combined.config.programs.neovim.defaultEditor;
assert lib.elem pkgs.foot combined.config.home.packages;
assert lib.hasInfix "set $term foot" swayConfig;
assert lib.hasInfix "/home/tester/settings/waybar/config-sway.jsonc" swayConfig;
assert lib.hasInfix "# local Sway config" swayConfig;
assert lib.hasInfix "terminal=foot -e" combined.config.xdg.configFile."fuzzel/fuzzel.ini".text;
assert combined.config.home.file ? ".local/bin/sauce-power";
assert !(combined.config.home.activation ? createHomeDirectories);
combined.activationPackage
