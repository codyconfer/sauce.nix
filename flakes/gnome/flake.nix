{
  description = ".sauce GNOME desktop profile";

  outputs = { ... }: {
    homeManagerModules.profile = ./profile.nix;
  };
}
