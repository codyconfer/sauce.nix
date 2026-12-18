{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  desktop = cfg.enable && cfg.machineRole != "server";
  sway = desktop && builtins.elem "sway" cfg.desktopEnvironments;
  source = ../dotfiles/config;
  swaySource = ../flakes/sway/dotfiles/config;
  directories =
    root: names:
    lib.genAttrs names (name: {
      source = root + "/${name}";
      recursive = true;
    });
in
{
  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        xdg.enable = true;
        xdg.configFile = lib.optionalAttrs (builtins.elem "tmux" cfg.tools) (directories source [ "tmux" ]);
      }
      (lib.mkIf desktop {
        home.packages = with pkgs; [
          nerd-fonts.hack
          nerd-fonts.terminess-ttf
          nerd-fonts.fira-code
          nerd-fonts.zed-mono
          nerd-fonts.jetbrains-mono
          nerd-fonts.ubuntu-mono
          nerd-fonts.shure-tech-mono
          nerd-fonts.sauce-code-pro
          (google-fonts.override {
            fonts = [
              "Bilbo"
              "Homemade Apple"
              "Over the Rainbow"
              "Grape Nuts"
              "Permanent Marker"
              "Lavishly Yours"
              "Italianno"
              "Quantico"
              "Titillium Web"
              "Playfair Display"
              "Newsreader"
              "Instrument Serif"
              "Forum"
              "Alegreya Sans SC"
            ];
          })
          rubik
          roboto
          cabin
          quicksand
          lato
          paratype-pt-serif
          font-awesome
        ];
        xdg.configFile =
          lib.optionalAttrs (builtins.elem "alacritty" cfg.guiApps) (directories swaySource [ "alacritty" ])
          // lib.optionalAttrs (builtins.elem "mpv" cfg.media || sway) (directories swaySource [ "mpv" ]);
      })
      (lib.mkIf (builtins.elem "zed" cfg.guiApps) {
        home.packages = [
          pkgs.zed-editor
          pkgs.nil
          pkgs.nixd
        ];
        xdg.configFile."zed/settings.json".text = builtins.toJSON {
          theme = "Tokyo Night";
          vim_mode = true;
          buffer_font_size = 11;
          buffer_font_family = "Hack Nerd Font";
          lsp.nil.binary.path = lib.getExe pkgs.nil;
          lsp.nixd.binary.path = lib.getExe pkgs.nixd;
        };
      })
      (lib.mkIf (builtins.elem "cosmic" cfg.desktopEnvironments) {
        xdg.configFile."cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom".source =
          ../flakes/cosmic/dotfiles/config-cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom;
      })
    ]
  );
}
