{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  sys = cfg.system;
in
{
  config = lib.mkIf cfg.enable {
    services.clamav.updater.enable = sys.clamav.enable;
    services.clamav.daemon.enable = sys.clamav.enable && sys.clamav.daemon;
    systemd.services.sauce-clamav-scan = lib.mkIf sys.clamav.enable {
      description = "Report-only .sauce malware scan";
      # Let the timer schedule scans; do not restart a running scan and
      # block switch-to-configuration until the entire scan completes.
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.clamav}/bin/clamscan --recursive --infected ${lib.escapeShellArgs sys.clamav.scanPaths}";
        SuccessExitStatus = [
          0
          1
        ];
        Nice = 19;
        IOSchedulingClass = "idle";
      };
    };
    systemd.timers.sauce-clamav-scan = lib.mkIf sys.clamav.enable {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = sys.clamav.schedule;
        Persistent = true;
      };
    };
  };
}
