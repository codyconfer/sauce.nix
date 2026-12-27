{
  description = ".sauce headless, SSH, devbox, and hypervisor profiles";

  outputs = { ... }: {
    nixosModules = {
      default = ./default.nix;
      devbox = ./devbox.nix;
      hypervisor = ./hypervisor.nix;
      ssh = ./ssh.nix;
      resilio = ./resilio.nix;
      remote-access = ./remote-access.nix;
    };
    homeManagerModules = {
      default = ./default.nix;
      devbox = ./devbox.nix;
      hypervisor = ./hypervisor.nix;
      ssh = ./ssh.nix;
      resilio = ./resilio.nix;
    };
  };
}
