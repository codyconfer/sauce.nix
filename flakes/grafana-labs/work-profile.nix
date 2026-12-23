{ lib, ... }:
{
  sauce = {
    tools = lib.mkDefault [
      "aws"
      "azure-cli"
      "gcloud"
      "gcx"
      "claude-code"
    ];
    guiApps = lib.mkDefault [
      "codex"
    ];
    flatpaks = lib.mkDefault [
      "zoom"
    ];
  };
}
