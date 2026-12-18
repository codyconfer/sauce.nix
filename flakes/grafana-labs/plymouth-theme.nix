{ pkgs, ... }:
let
  grafanaPlymouthTheme = pkgs.runCommand "grafana-plymouth-theme" { } ''
    mkdir -p "$out/share/plymouth/themes"
    cp -r ${./assets/plymouth-theme} "$out/share/plymouth/themes/grafana"
    chmod -R u+w "$out"
    substituteInPlace "$out/share/plymouth/themes/grafana/grafana.plymouth" \
      --replace-fail "/usr/share/plymouth/themes/grafana" "$out/share/plymouth/themes/grafana"
  '';
in
{
  boot.plymouth.themePackages = [ grafanaPlymouthTheme ];
}
