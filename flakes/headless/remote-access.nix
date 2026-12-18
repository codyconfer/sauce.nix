{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  sys = cfg.system;
  codeServerUser = "sauce-code-server";
  codeServerHome = "/var/lib/${codeServerUser}";
in
{
  config = lib.mkIf (cfg.enable && (cfg.ssh.enable || cfg.devbox.enable)) {
    assertions = lib.optional cfg.devbox.enable {
      assertion =
        lib.hasPrefix "/" sys.devbox.codeServerEnvironmentFile
        && !(lib.hasPrefix "/nix/store/" sys.devbox.codeServerEnvironmentFile);
      message = "sauce.system.devbox.codeServerEnvironmentFile must be an absolute runtime path outside /nix/store.";
    };
    networking.nftables.enable = true;
    networking.firewall = {
      enable = true;
      backend = "firewalld";
    };
    services.firewalld = {
      enable = true;
      settings = {
        DefaultZone = "drop";
        FirewallBackend = "nftables";
      };
      zones.tailscale = {
        target = "DROP";
        interfaces = [ "tailscale0" ];
        ports =
          map (port: {
            inherit port;
            protocol = "tcp";
          }) ((lib.optional cfg.ssh.enable 22) ++ (lib.optional cfg.devbox.enable 80))
          ++ lib.optional (cfg.devbox.enable && sys.devbox.lmstudio.enable) {
            port = 1234;
            protocol = "tcp";
          };
      };
    };
    services.openssh = {
      enable = cfg.ssh.enable;
      openFirewall = false;
      authorizedKeysFiles = [ sys.ssh.authorizedKeysFile ];
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };
    services.caddy = lib.mkIf cfg.devbox.enable {
      enable = true;
      openFirewall = false;
      environmentFile = "/run/sauce-caddy/tailscale.env";
      virtualHosts = {
        ":80" = {
          listenAddresses = [ "{$TAILSCALE_IP}" ];
          extraConfig = ''
            reverse_proxy 127.0.0.1:8080
          '';
        };
      }
      // lib.optionalAttrs sys.devbox.lmstudio.enable {
        "http://:1234" = {
          listenAddresses = [ "{$TAILSCALE_IP}" ];
          extraConfig = ''
            reverse_proxy 127.0.0.1:1234 {
              flush_interval -1
            }
          '';
        };
      };
    };
    systemd.services.sauce-caddy-tailscale-address = lib.mkIf cfg.devbox.enable {
      description = "Resolve the Tailscale address for Caddy";
      wantedBy = [ "multi-user.target" ];
      before = [ "caddy.service" ];
      onSuccess = [ "caddy.service" ];
      after = [ "tailscaled.service" ];
      requires = [ "tailscaled.service" ];
      path = [
        pkgs.coreutils
        pkgs.tailscale
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "30s";
      };
      script = ''
        attempt=0
        while [ "$attempt" -lt 30 ]; do
          address="$(tailscale ip -4 2>/dev/null || true)"
          if [ -n "$address" ]; then
            install -d -m 0755 /run/sauce-caddy
            printf 'TAILSCALE_IP=%s\n' "$address" > /run/sauce-caddy/tailscale.env
            chmod 0644 /run/sauce-caddy/tailscale.env
            exit 0
          fi
          attempt=$((attempt + 1))
          sleep 2
        done
        echo "Tailscale IPv4 address not available yet" >&2
        exit 1
      '';
    };
    systemd.services.caddy = lib.mkIf cfg.devbox.enable {
      requires = [ "sauce-caddy-tailscale-address.service" ];
      after = [ "sauce-caddy-tailscale-address.service" ];
    };
    users.groups.${codeServerUser} = lib.mkIf cfg.devbox.enable { };
    users.users.${codeServerUser} = lib.mkIf cfg.devbox.enable {
      isSystemUser = true;
      group = codeServerUser;
      home = codeServerHome;
    };
    services.code-server = lib.mkIf cfg.devbox.enable {
      enable = true;
      user = codeServerUser;
      group = codeServerUser;
      host = "127.0.0.1";
      port = 8080;
      auth = "password";
    };
    systemd.services.code-server = lib.mkIf cfg.devbox.enable {
      serviceConfig = {
        EnvironmentFile = sys.devbox.codeServerEnvironmentFile;
        StateDirectory = codeServerUser;
        StateDirectoryMode = "0700";
        WorkingDirectory = codeServerHome;
        NoNewPrivileges = true;
        ProtectHome = true;
        InaccessiblePaths = [ "-${sys.homeDirectory}" ];
      };
      preStart = ''
        if [ -z "''${HASHED_PASSWORD:-}" ] && [ -z "''${PASSWORD:-}" ]; then
          echo "Provision HASHED_PASSWORD or PASSWORD in the configured runtime EnvironmentFile" >&2
          exit 1
        fi
      '';
    };
  };
}
