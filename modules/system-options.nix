{ config, lib, ... }:
let
  inherit (lib) mkOption types;
  cfg = config.sauce;
  sys = cfg.system;
in
{
  options.sauce.system = {
    user = mkOption {
      type = types.str;
      default = "codyconfer";
      description = "Login user managed by .sauce.";
    };
    homeDirectory = mkOption {
      type = types.str;
      default = "/home/${sys.user}";
      description = "User home directory.";
    };
    homeStateVersion = mkOption {
      type = types.str;
      default = "25.11";
      description = "Initial Home Manager state version; do not bump on upgrades.";
    };
    tailscale = mkOption {
      type = types.bool;
      default = cfg.ssh.enable || cfg.devbox.enable;
      description = "Tailscale; enabled by default for SSH and devbox profiles.";
    };
    rslsync = lib.mkEnableOption "Resilio Sync (enabled by the resilio profile)";
    nvidia = lib.mkEnableOption "proprietary NVIDIA driver (configure PRIME bus IDs in your host module if needed)";
    fingerprint = lib.mkEnableOption "fprintd authentication";
    fwupd = mkOption {
      type = types.bool;
      default = true;
      description = "Firmware updates through fwupd.";
    };
    powerManagement = mkOption {
      type = types.bool;
      default = true;
      description = "UPower and power-profiles-daemon.";
    };
    keepAwakeOnAC = mkOption {
      type = types.bool;
      default = false;
      description = "Disable Sway idle suspend while connected to AC power.";
    };
    wifiPowerSave = mkOption {
      type = types.bool;
      default = false;
      description = "NetworkManager Wi-Fi power save (disabled like the shell setup).";
    };
    displayManager = mkOption {
      type = types.bool;
      default = true;
      description = "Enable Ly as the desktop session selector.";
    };
    consoleFont = mkOption {
      type = types.str;
      default = "ter-124n";
      description = "Linux VT font.";
    };
    plymouthTheme = mkOption {
      type = types.str;
      default = if cfg.machineRole == "workstation" then "bgrt" else "none";
      description = "none, grafana, bgrt, spinner, or a separately installed theme.";
    };
    plymouthScale = mkOption {
      type = types.ints.positive;
      default = 1;
      description = "Plymouth device scale.";
    };
    nixLd = mkOption {
      type = types.bool;
      default = true;
      description = "Compatibility loader for upstream runtime binaries (fnm/rustup).";
    };
    clamav = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Freshclam updates and report-only weekly scans.";
      };
      daemon = lib.mkEnableOption "resident clamd";
      scanPaths = mkOption {
        type = types.listOf types.str;
        default = [ "/home" ];
        description = "Paths scanned; never automatically quarantined or deleted.";
      };
      schedule = mkOption {
        type = types.str;
        default = "Sun *-*-* 03:00:00";
        description = "systemd OnCalendar expression.";
      };
    };
    ssh.authorizedKeysFile = mkOption {
      type = types.str;
      default = "/etc/ssh/sauce-authorized-keys/%u";
      description = "Runtime authorized_keys file; %u expands to the login name. Provision before enabling SSH access.";
    };
    devbox = {
      codeServerEnvironmentFile = mkOption {
        type = types.str;
        default = "/run/secrets/sauce-code-server.env";
        description = "Root-readable runtime EnvironmentFile containing HASHED_PASSWORD (preferred) or PASSWORD. Never use a Nix path literal for secrets.";
      };
      lmstudio.enable = mkOption {
        type = types.bool;
        default = builtins.elem "lmstudio" cfg.guiApps;
        description = "Proxy loopback LM Studio on port 1234 through the Tailscale IPv4 address. Start LM Studio's local server separately; restrict access with tailnet ACLs.";
      };
    };
    k3s.enable = mkOption {
      type = types.bool;
      default = false;
      description = "Run a k3s server independently of CLI selection in sauce.tools. Override services.k3s for cluster-specific settings.";
    };
  };
}
