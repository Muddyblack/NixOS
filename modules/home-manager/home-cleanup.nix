{pkgs, ...}: let
  # /home is a persistent subvolume, so nothing in ~ is ever wiped on boot.
  # This timer sweeps known throwaway files so they don't pile up forever.
  cleanup = pkgs.writeShellScript "home-cleanup" ''
    find=${pkgs.findutils}/bin/find

    # Claude Code writes ~/.claude.json via tmp-file + rename; a session killed
    # mid-save (reboot, closed terminal) leaves .claude.json.tmp.<pid>.<rand>.
    $find "$HOME" -maxdepth 1 -name '.claude.json.tmp.*' -type f -mmin +60 -delete

    # Crash dumps from DrKonqi (KDE crash handler).
    $find "$HOME/.cache/drkonqi" -mindepth 1 -mtime +14 -delete 2>/dev/null || true

    # Trash older than 30 days.
    $find "$HOME/.local/share/Trash/files" "$HOME/.local/share/Trash/info" \
      -mindepth 1 -maxdepth 1 -mtime +30 -exec rm -rf {} + 2>/dev/null || true
  '';
in {
  systemd.user.services.home-cleanup = {
    Unit.Description = "Remove stale temp files from home";
    Service = {
      Type = "oneshot";
      ExecStart = "${cleanup}";
      Nice = 19;
      IOSchedulingClass = "idle";
    };
  };

  systemd.user.timers.home-cleanup = {
    Unit.Description = "Daily home cleanup";
    Timer = {
      OnCalendar = "daily";
      OnBootSec = "15min";
      Persistent = true;
    };
    Install.WantedBy = ["timers.target"];
  };
}
