{ lib, pkgs, ... }:
{
  sauce = {
    netTools = true;
    extraPackages = with pkgs; [
      libargon2
      openssl
      protobuf
    ];
    tools = lib.mkDefault [
      "deadnix"
      "direnv"
      "dotnet"
      "go"
      "k3s"
      "llama.cpp"
      "nvim"
      "nvm"
      "poetry"
      "pre-commit"
      "pyenv"
      "pnpm"
      "rustup"
      "shellcheck"
      "shfmt"
      "statix"
      "adb"
      "k9s"
      "pi"
      "tmux"
      "docker"
    ];
    guiApps = lib.mkDefault [
      "sourcegit"
      "vscode"
      "zed"
      "docker"
      "podman-desktop"
      "ghidra"
      "jetbrains-toolbox"
      "lmstudio"
    ];
  };
}
