{pkgs, ...}: let
  sleepInhibit = pkgs.writeShellApplication {
    name = "sleep-inhibit";
    runtimeInputs = with pkgs; [coreutils libnotify systemd];
    text = ''
      show_osd() {
        local enabled="$1" icon="$2" title="$3" body="$4"
        if busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService \
          powerManagementInhibitedChanged b "$enabled" >/dev/null 2>&1; then
          return 0
        fi
        if busctl --user call org.gnome.Shell /org/gnome/Shell org.gnome.Shell \
          ShowOSD "a{sv}" 2 icon s "$icon" label s "$title" >/dev/null 2>&1; then
          return 0
        fi
        notify-send -i "$icon" "$title" "$body"
      }

      if systemctl --user is-active --quiet sleep-inhibit.service; then
        systemctl --user stop sleep-inhibit.service
        case "''${XDG_CURRENT_DESKTOP:-}" in
          *Hyprland*) systemctl --user start hypridle.service || true ;;
        esac
        show_osd false system-suspend 'Sleep block disabled' 'Normal idle and sleep resumed'
      else
        case "''${XDG_CURRENT_DESKTOP:-}" in
          *Hyprland*) systemctl --user stop hypridle.service || true ;;
        esac
        systemd-run --user --collect --unit=sleep-inhibit --description="Block idle and sleep" \
          systemd-inhibit --what=idle:sleep --who="Sleep Block" --why="Manual toggle" --mode=block \
          sleep infinity >/dev/null
        show_osd true caffeine 'Sleep block enabled' 'Press Super+Ctrl+Z again to re-enable sleep'
      fi
    '';
  };
in {
  home.packages = [sleepInhibit];

  xdg.desktopEntries.sleep-inhibit = {
    name = "Toggle Sleep Block";
    exec = "${sleepInhibit}/bin/sleep-inhibit";
    icon = "caffeine";
    categories = ["Utility"];
    noDisplay = true;
  };
}
