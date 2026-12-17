{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./fleet-orbit.nix ];

  assertions = [
    {
      assertion = pkgs.stdenv.hostPlatform.system == "x86_64-linux";
      message = "The Grafana Labs module uses an x86_64-linux Fleet Orbit seed.";
    }
    {
      assertion = config.programs.nix-ld.enable;
      message = "Grafana Labs Fleet requires nix-ld for upstream osquery binaries.";
    }
  ];
  programs.nix-ld.enable = lib.mkDefault true;
  nixpkgs.config.allowUnfreePredicate = lib.mkDefault (pkg: lib.getName pkg == "kolide-launcher");

  # 1Password Device Trust (Kolide) supplies device posture to Okta.
  services.kolide-launcher.enable = true;
  systemd.services.kolide-launcher.unitConfig.ConditionPathExists =
    "${config.services.kolide-launcher.enrollSecretDirectory}/secret";
}
