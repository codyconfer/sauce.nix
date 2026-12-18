{
  description = ".sauce Sway desktop profile";

  outputs = { ... }: {
    nixosModules.profile = {
      imports = [
        ./profile.nix
        ./nixos.nix
      ];
    };
    homeManagerModules.profile = ./home-profile.nix;
  };
}
