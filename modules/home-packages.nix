{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  catalog = import ../lib/catalog.nix;
  desktop = cfg.machineRole != "server";
  resolve =
    category: name:
    if builtins.hasAttr name cfg.packageOverrides then
      cfg.packageOverrides.${name}
    else
      let
        path = catalog.${category}.${name};
      in
      if path == null then
        throw "sauce: ${name} requires sauce.packageOverrides.${name}; see nix/README.md"
      else
        lib.attrByPath path
          (throw "sauce: nixpkgs has no package for ${name}; set sauce.packageOverrides.${name}")
          pkgs;
  packages = category: names: map (resolve category) names;
in
{
  config = lib.mkIf cfg.enable {
    home.packages =
      (with pkgs; [
        git
        gnupg
        curl
        wget
        unzip
        jq
        figlet
        gcc
        gnumake
        xz
        oh-my-posh
        nodejs
      ])
      ++ lib.optionals cfg.extras (
        with pkgs;
        [
          gh
          pipx
          htop
          btop
          iftop
          iotop
          s-tui
          wavemon
        ]
      )
      ++ lib.optionals cfg.netTools (
        with pkgs;
        [
          nmap
          traceroute
          mtr
          tcpdump
          whois
          socat
          net-tools
          bind
          netcat-openbsd
          iputils
          iw
        ]
      )
      ++ packages "tools" (
        lib.filter (
          name:
          !(lib.elem name [
            "nvim"
            "nvm"
          ])
        ) cfg.tools
      )
      ++ packages "media" (lib.filter (name: desktop || name == "ffmpeg") cfg.media)
      ++ lib.optionals desktop (packages "guiApps" cfg.guiApps ++ packages "emulators" cfg.emulators)
      ++ lib.optionals (desktop && builtins.elem "qemu" cfg.emulators) [ pkgs.virt-manager ]
      ++ lib.optionals (desktop && builtins.elem "cosmic" cfg.desktopEnvironments) (
        [
          pkgs.wlopm
          pkgs.swayidle
          pkgs.brightnessctl
        ]
        ++ builtins.attrValues (import ../flakes/cosmic/applets.nix { inherit pkgs; })
      )
      ++ cfg.extraPackages;
  };
}
