{
  description = ".sauce KDE Plasma desktop profile";

  outputs = { ... }: {
    nixosModules.profile = ./profile.nix;
    homeManagerModules.profile = ./profile.nix;
  };
}
