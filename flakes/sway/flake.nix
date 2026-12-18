{
  description = ".sauce Sway desktop profile";

  outputs = { ... }: {
    nixosModules.profile = ./profile.nix;
    homeManagerModules.profile = ./profile.nix;
  };
}
