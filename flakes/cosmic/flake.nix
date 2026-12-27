{
  description = "Standalone .sauce COSMIC applet bundle";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    {
      nixosModules.profile = ./profile.nix;

      packages =
        nixpkgs.lib.genAttrs
          [
            "x86_64-linux"
            "aarch64-linux"
          ]
          (
            system:
            let
              pkgs = nixpkgs.legacyPackages.${system};
              applets = import ./applets.nix { inherit pkgs; };
            in
            applets
            // {
              default = pkgs.symlinkJoin {
                name = "sauce-cosmic-applets";
                paths = builtins.attrValues applets;
                meta.description = "Additional COSMIC applets from .sauce";
              };
            }
          );
    };
}
