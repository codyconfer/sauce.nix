{
  description = ".sauce personal workstation profile";

  outputs = { ... }: {
    nixosModules.default = ./default.nix;
    homeManagerModules.default = ./default.nix;
  };
}
