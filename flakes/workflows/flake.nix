{
  description = ".sauce desktop workflow profiles";

  outputs = { ... }: {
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
      photo = ./photo.nix;
      radio = ./radio.nix;
      video = ./video.nix;
    };
  };
}
