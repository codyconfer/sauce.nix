{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  desktop = cfg.machineRole != "server";
  auth = pkgs.writeShellApplication {
    name = "sauce-auth";
    runtimeInputs = [
      pkgs.gh
      pkgs.git
      pkgs.tailscale
      pkgs.bitwarden-cli
    ];
    text = ''
      set -euo pipefail
      echo "Logging in to GitHub..."
      gh auth login
      gh auth setup-git

      read -r -p "Git commit author name: " git_name
      read -r -p "Git commit author email: " git_email
      if [[ -z "$git_name" || -z "$git_email" ]]; then
        echo "Git name and email must not be empty." >&2
        exit 1
      fi
      git config --global user.name "$git_name"
      git config --global user.email "$git_email"

      echo "Connecting to Tailscale..."
      sudo tailscale up

      echo "Logging in to Bitwarden..."
      bw login
    '';
  };
in
{
  imports = [
    ./options.nix
    ./package-defaults.nix
    ./home-packages.nix
    ./shell.nix
    ./files.nix
    ./flatpak.nix
    ./pi.nix
    ../flakes/editor/home.nix
    ../flakes/sway/home.nix
  ];

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        assertions = [
          {
            assertion = pkgs.stdenv.hostPlatform.isLinux;
            message = ".sauce supports Linux only.";
          }
        ];
        home.packages = [ auth ];
        home.activation.createHomeDirectories = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          mkdir -p "$HOME/repos"
          if [ ! -e "$HOME/sync" ] && [ ! -L "$HOME/sync" ]; then
            ln -s /srv/sync "$HOME/sync"
          fi
        '';
        home.sessionPath = [
          "$HOME/.local/bin"
          "$HOME/go/bin"
          "$HOME/.cargo/bin"
          "$HOME/.dotnet/tools"
        ];
        home.sessionVariables =
          lib.optionalAttrs (builtins.elem "nvim" cfg.tools) {
            EDITOR = "nvim";
            VISUAL = "nvim";
          }
          // lib.optionalAttrs (builtins.elem "dotnet" cfg.tools) {
            DOTNET_ROOT = "${pkgs.dotnet-sdk}/share/dotnet";
          };
        fonts.fontconfig.enable = desktop;
        # GTK dialogs (including authentication prompts) need generated settings,
        # not just theme values on an otherwise disabled Home Manager module.
        gtk.enable = desktop;
        gtk.colorScheme = lib.mkIf desktop "dark";
        gtk.theme.name = lib.mkIf desktop "Adwaita-dark";
        gtk.gtk4.theme = lib.mkIf desktop config.gtk.theme;
        gtk.gtk3.extraConfig = lib.mkIf desktop {
          gtk-application-prefer-dark-theme = 1;
          gtk-decoration-layout = lib.mkIf (builtins.elem "cosmic" cfg.desktopEnvironments) ":minimize,maximize,close";
        };
        gtk.gtk4.extraConfig = lib.mkIf desktop {
          gtk-application-prefer-dark-theme = 1;
          gtk-decoration-layout = lib.mkIf (builtins.elem "cosmic" cfg.desktopEnvironments) ":minimize,maximize,close";
        };
        # Export client-side title-bar controls through the GTK Settings portal.
        dconf.settings."org/gnome/desktop/wm/preferences".button-layout = lib.mkIf (
          desktop && builtins.elem "cosmic" cfg.desktopEnvironments
        ) ":minimize,maximize,close";
        home.file.".gnupg/gpg-agent.conf".text =
          builtins.readFile ../dotfiles/gnupg/gpg-agent.conf
          + "\npinentry-program ${
            if desktop then pkgs.pinentry-gnome3 else pkgs.pinentry-curses
          }/bin/pinentry\n";
        programs.home-manager.enable = true;
      }
    ]
  );
}
