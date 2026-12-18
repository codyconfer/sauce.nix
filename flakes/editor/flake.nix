{
  description = ".sauce Neovim Home Manager configuration";

  outputs = { ... }: {
    homeManagerModules.default = ./home.nix;
  };
}
