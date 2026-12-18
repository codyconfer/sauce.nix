{
  config,
  lib,
  pkgs,
  ...
}:
let
  environmentFile = "/var/lib/sauce/secrets/resilio-webui.env";
  start = pkgs.writeShellScript "resilio-start-authenticated" ''
    set -eu
    : "''${RESILIO_WEBUI_LOGIN:?Set RESILIO_WEBUI_LOGIN in ${environmentFile}}"
    : "''${RESILIO_WEBUI_PASSWORD_HASH:?Set RESILIO_WEBUI_PASSWORD_HASH in ${environmentFile}}"
    config=/run/rslsync/config.json
    # Keep the daemon's original umask for files it syncs.
    (
      umask 077
      tmp=$(${lib.getExe' pkgs.coreutils "mktemp"} -- "$config.authenticated.XXXXXXXX")
      trap '${lib.getExe' pkgs.coreutils "rm"} -f -- "$tmp"' EXIT
      ${lib.getExe pkgs.jq} '.webui.login = env.RESILIO_WEBUI_LOGIN | .webui.password_hash = env.RESILIO_WEBUI_PASSWORD_HASH | del(.webui.password, .webui.password_hash_unified)' "$config" > "$tmp"
      ${lib.getExe' pkgs.coreutils "chmod"} 0400 -- "$tmp"
      ${lib.getExe' pkgs.coreutils "mv"} -fT -- "$tmp" "$config.authenticated"
    )
    unset RESILIO_WEBUI_LOGIN RESILIO_WEBUI_PASSWORD_HASH
    exec ${lib.getExe' config.services.resilio.package "rslsync"} --nodaemon --config "$config.authenticated"
  '';
in
{
  imports = [ ./resilio.nix ];

  services.firewalld.zones.tailscale.ports = [
    {
      port = config.services.resilio.httpListenPort;
      protocol = "tcp";
    }
  ];
  services.resilio = {
    httpListenAddr = "0.0.0.0";
    httpListenPort = 9000;
  };
  systemd.services.resilio.serviceConfig = {
    EnvironmentFile = environmentFile;
    ExecStart = lib.mkForce "${start}";
  };
}
