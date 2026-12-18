{
  description = ".sauce desktop workflow profiles and packages";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }: {
    packages.x86_64-linux =
      let
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      in
      {
        balena-etcher = pkgs.callPackage ./packages/balena-etcher.nix { };
        bitwarden = import ./packages/bitwarden.nix { inherit pkgs; };
        byod = pkgs.callPackage ./packages/byod.nix { };
        loglit = pkgs.callPackage ./packages/loglit.nix { };
        photogimp = import ./packages/photogimp.nix { inherit pkgs; };
      };

    nixosModules = {
      default = ./default.nix;
      dev = ./dev.nix;
      gaming = ./gaming.nix;
      music = ./music.nix;
      photo = ./photo.nix;
      radio = ./radio.nix;
      video = ./video.nix;
    };
    homeManagerModules = {
      default = ./default.nix;
      dev = ./dev.nix;
      gaming = ./gaming.nix;
      music = ./music.nix;
      photo = ./photo-home.nix;
      radio = ./radio.nix;
      video = ./video.nix;
    };
  };
}
