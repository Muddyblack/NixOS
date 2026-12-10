{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.portmaster;
in {
  config = lib.mkIf cfg.enable {
    networking.networkmanager.dispatcherScripts = [
      {
        type = "basic";
        source = pkgs.writeShellScript "portmaster-captive-portal" ''
          set -euo pipefail

          [[ "''${2:-}" == connectivity-change ]] || exit 0
          marker=/run/portmaster-captive-portal.paused
          systemctl=${pkgs.systemd}/bin/systemctl

          case "''${CONNECTIVITY_STATE:-}" in
            PORTAL)
              if "$systemctl" is-active --quiet portmaster.service; then
                "$systemctl" stop --no-block portmaster.service
                touch "$marker"
              fi
              ;;
            FULL)
              if [[ -e "$marker" ]]; then
                "$systemctl" reset-failed portmaster.service
                "$systemctl" start --no-block portmaster.service
                rm -f "$marker"
              fi
              ;;
          esac
        '';
      }
    ];
  };
}
