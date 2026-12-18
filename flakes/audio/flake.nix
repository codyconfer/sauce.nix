{
  description = ".sauce workstation audio and desktop hardware support";

  outputs = { ... }: {
    nixosModules.default = ./default.nix;
  };
}
