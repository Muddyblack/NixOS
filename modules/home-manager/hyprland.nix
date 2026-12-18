{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  ibusEnabled = osConfig.i18n.inputMethod.enable && osConfig.i18n.inputMethod.type == "ibus";
in {
  xdg.configFile."autostart/ibus-daemon.desktop" = lib.mkIf ibusEnabled {
    text = ''
      [Desktop Entry]
      Name=IBus
      Type=Application
      Exec=${osConfig.i18n.inputMethod.package}/bin/ibus-daemon --daemonize --xim ${lib.optionalString (osConfig.i18n.inputMethod.ibus.panel != null) "--panel=${osConfig.i18n.inputMethod.ibus.panel}"}
      NotShowIn=GNOME;KDE;Hyprland;
    '';
  };

  # Hyprland frontend of Tidesi; ships the org.quickshell desktop
  # entry the portal daemon needs to resolve the shell's windows.
  home.packages = [
    pkgs.tidesi-hyprland
    pkgs.gitpulse-hyprland
    pkgs.nixdatifier-hyprland
  ];

  # Shared by $screenshotEdit and caelestia's swappy shim
  xdg.configFile."satty/config.toml".text = ''
    [general]
    output-filename = "${config.home.homeDirectory}/Pictures/Screenshots/%Y-%m-%d_%H%M%S_satty.png"
    early-exit = true
    copy-command = "wl-copy"
    disable-notifications = true
  '';

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        font = "JetBrainsMono Nerd Font:size=11";
        lines = 12;
        width = 70;
        horizontal-pad = 20;
        vertical-pad = 14;
        inner-pad = 8;
      };
      border = {
        radius = 14;
        width = 2;
      };
      colors = {
        background = "1e1e2edd";
        text = "cdd6f4ff";
        match = "cba6f7ff";
        selection = "313244ff";
        selection-text = "cdd6f4ff";
        selection-match = "89b4faff";
        border = "89b4faff";
      };
    };
  };

  # Seed the widget's own settings file with the same provider defaults the
  # Plasma widget ships (claude/antigravity/openai/kiro/grok on; mistral and
  # openrouter off — see package/contents/config/main.xml upstream), plus a
  # pill on every monitor, revealed on hover. Only when the file does not
  # exist yet: the settings page writes to this same path, and a `home.file`/
  # `xdg.configFile` declaration would overwrite the user's later in-app
  # changes on every `home-manager switch`. The folder was ai-usage-widget
  # before the rename and Tidesi moves it over on first run, so seeding the
  # new path while the old one still exists would shadow those settings.
  home.activation.tidesiDefaults = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cfg="$HOME/.config/tidesi/hyprland-settings.json"
    if [ ! -e "$cfg" ] && [ ! -e "$HOME/.config/ai-usage-widget/hyprland-settings.json" ]; then
      $DRY_RUN_CMD mkdir -p "$(dirname "$cfg")"
      $DRY_RUN_CMD printf '%s' '{"providers":{"mistral":false,"openrouter":false},"keys":{},"pollSec":300,"showChart":true,"pillMode":"hover","position":"top-right","monitor":"all","pythonPath":""}' > "$cfg"
    fi
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    configType = "hyprlang"; # explicit: suppress 26.05 default→lua warning (stateVersion < 26.05)
    systemd.variables = ["--all"];

    settings = {
      "$mod" = "SUPER";
      "$terminal" = "ghostty";
      "$fileManager" = "dolphin";
      "$menu" = "caelestia shell drawers toggle launcher";
      # Snip into satty editor: annotate/crop, Ctrl+C copies, Ctrl+S saves, Esc discards
      "$screenshotEdit" = toString (pkgs.writeShellScript "screenshot-edit" ''
        mkdir -p "$HOME/Pictures/Screenshots"
        hyprshot -m "$1" -z --raw | satty --filename -
      '');

      # Scale stays pinned at 1. `auto` derives a scale from the panel's
      # physical size and picks 1.5x on this laptop's eDP-1, which blows up
      # every client. Try `auto` again only behind a per-output line, after
      # checking `hyprctl monitors` for what it actually chose.
      #
      # Positions are pinned because `auto` places outputs in connect order,
      # which put the laptop panel leftmost. Physical order, left to right:
      # DP-7, AOC, DP-6, laptop. Both Samsungs share one description, so they
      # are matched by port; if the dock renumbers its ports, fix them here.
      monitor = [
        "DP-7,preferred,0x0,1"
        "desc:AOC AG251FWG2 0x0000031E,preferred,1920x0,1"
        "DP-6,preferred,3840x0,1"
        "eDP-1,preferred,5760x0,1"
        ",preferred,auto,1"
      ];

      exec-once =
        [
          "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_MENU_PREFIX"
          # Rebuild KService cache with this session's env so KDE app lists are populated
          "${pkgs.kdePackages.kservice}/bin/kbuildsycoca6"
          "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent"
          "${pkgs.networkmanagerapplet}/bin/nm-applet --indicator"
          "nwg-dock-hyprland -d -p bottom -l overlay -a center -i 48"
          # Needs Kirigami's QML module (StatsSection's tooltip) — caelestia's
          # own systemd service sets this same var; exec-once processes don't
          # inherit it, so without this the widget fails to load and exits silently.
          "env NIXPKGS_QT6_QML_IMPORT_PATH=${pkgs.kdePackages.kirigami.unwrapped}/lib/qt-6/qml ${pkgs.tidesi-hyprland}/bin/tidesi-hyprland"
          "${pkgs.gitpulse-hyprland}/bin/gitpulse-hyprland"
          "env NIXPKGS_QT6_QML_IMPORT_PATH=${pkgs.kdePackages.kirigami.unwrapped}/lib/qt-6/qml ${pkgs.nixdatifier-hyprland}/bin/nixdatifier-hyprland"
        ]
        ++ lib.optional ibusEnabled "${osConfig.i18n.inputMethod.package}/bin/ibus start --type wayland"
        # Same desktop widgets as the Plasma session (plasma-settings.nix).
        # Caelestia's own desktop clock is switched off in caelestia.nix while
        # this one runs.
        ++ lib.optional config.desktop.widgets.modernClock.enable
        "${pkgs.modern-clock-hyprland.override {
          inherit (config.desktop.widgets.modernClock) wallpaperColors;
        }}/bin/modern-clock-hyprland";

      env = [
        "XCURSOR_SIZE,24"
        "QT_QPA_PLATFORM,wayland;xcb"
        "QT_WAYLAND_DISABLE_WINDOWDECORATION,1"
        "NIXOS_OZONE_WL,1"
        "XDG_CURRENT_DESKTOP,Hyprland"
        "XDG_SESSION_TYPE,wayland"
        "XDG_SESSION_DESKTOP,Hyprland"
        "KDE_SESSION_VERSION,6"
        # KDE open-with dialog / app lists read ''${XDG_MENU_PREFIX}applications.menu;
        # only plasma-applications.menu exists, and Plasma sets this itself. Without
        # it the "Choose an application" dialog is empty under Hyprland.
        "XDG_MENU_PREFIX,plasma-"
      ];

      general = {
        gaps_in = 6;
        gaps_out = 12;
        border_size = 2;
        "col.active_border" = "rgba(89b4faee) rgba(cba6f7ee) 45deg";
        "col.inactive_border" = "rgba(1e1e2eaa)";
        layout = "dwindle";
        resize_on_border = true;
        allow_tearing = false;
      };

      decoration = {
        rounding = 14;
        active_opacity = 1.0;
        inactive_opacity = 0.96;

        shadow = {
          enabled = true;
          range = 20;
          render_power = 3;
          color = "rgba(1a1a1aee)";
        };

        blur = {
          enabled = true;
          size = 14;
          passes = 4;
          new_optimizations = true;
          xray = false;
          vibrancy = 0.5;
          vibrancy_darkness = 0.0;
          ignore_opacity = true;
        };
      };

      animations = {
        enabled = true;
        bezier = [
          "easeOutQuint,0.23,1,0.32,1"
          "easeInOutCubic,0.65,0.05,0.36,1"
          "linear,0,0,1,1"
          "almostLinear,0.5,0.5,0.75,1.0"
          "quick,0.15,0,0.1,1"
        ];
        animation = [
          "global, 1, 10, default"
          "border, 1, 5.39, easeOutQuint"
          "windows, 1, 4.79, easeOutQuint"
          "windowsIn, 1, 4.1, easeOutQuint, popin 87%"
          "windowsOut, 1, 1.49, linear, popin 87%"
          "fadeIn, 1, 1.73, almostLinear"
          "fadeOut, 1, 1.46, almostLinear"
          "fade, 1, 3.03, quick"
          "layers, 1, 3.81, easeOutQuint"
          "layersIn, 1, 4, easeOutQuint, fade"
          "layersOut, 1, 1.5, linear, fade"
          "fadeLayersIn, 1, 1.79, almostLinear"
          "fadeLayersOut, 1, 1.39, almostLinear"
          "workspaces, 1, 1.94, almostLinear, fade"
          "workspacesIn, 1, 1.21, almostLinear, fade"
          "workspacesOut, 1, 1.94, almostLinear, fade"
        ];
      };

      dwindle = {
        preserve_split = true;
        smart_split = false;
      };

      master.new_status = "master";

      misc = {
        force_default_wallpaper = 0;
        disable_hyprland_logo = true;
        vrr = 0;
        disable_xdg_env_checks = true;
        disable_watchdog_warning = true;
      };

      debug.vfr = true;

      input = {
        kb_layout = osConfig.keyboardLayout;
        follow_mouse = 1;
        sensitivity = 0;
        touchpad = {
          natural_scroll = true;
          tap-to-click = true;
          clickfinger_behavior = true; # two-finger click = right click
          disable_while_typing = true;
        };
      };

      # Touchpad gestures. These were commented out as
      # `gestures { workspace_swipe = true }`, which Hyprland 0.51 replaced
      # with a generic `gesture` list of FINGERS, DIRECTION, ACTION — so the
      # old form would not have parsed even if it had been uncommented.
      # If Hyprland reports "unknown keyword gesture", the build predates 0.51
      # and the old syntax is the one to use.
      gesture = [
        "3, horizontal, workspace"
        "4, up, fullscreen"
        "4, down, close"
      ];

      bind = [
        "$mod, Return, exec, $terminal"
        "$mod, Q, killactive"
        "$mod SHIFT, E, exec, loginctl terminate-session $XDG_SESSION_ID"
        "$mod, E, exec, $fileManager"
        "$mod, V, togglefloating"
        "$mod SHIFT, V, exec, copyq toggle"
        "$mod, Space, exec, $menu"
        "$mod, A, exec, ${lib.getExe pkgs.software-library}"
        "$mod, P, pseudo"
        "$mod, J, layoutmsg, togglesplit"
        "$mod, G, togglegroup"
        "$mod SHIFT, G, moveoutofgroup"
        "$mod, Tab, changegroupactive, f"
        "$mod SHIFT, Tab, changegroupactive, b"
        "$mod, F, fullscreen, 0"
        "$mod SHIFT, F, fullscreen, 1"
        "$mod, L, global, caelestia:lock"
        "$mod ALT, P, exec, hyprctl activewindow -j | jq -e '.floating' >/dev/null || hyprctl dispatch togglefloating; hyprctl dispatch pin"

        "$mod,Left,movefocus,l"
        "$mod,Right,movefocus,r"
        "$mod,Up,movefocus,u"
        "$mod,Down,movefocus,d"
        "$mod SHIFT,Left,movewindow,l"
        "$mod SHIFT,Right,movewindow,r"
        "$mod SHIFT,Up,movewindow,u"
        "$mod SHIFT,Down,movewindow,d"
        "$mod, 1, workspace, 1"
        "$mod, 2, workspace, 2"
        "$mod, 3, workspace, 3"
        "$mod, 4, workspace, 4"
        "$mod, 5, workspace, 5"
        "$mod, 6, workspace, 6"
        "$mod, 7, workspace, 7"
        "$mod, 8, workspace, 8"
        "$mod, 9, workspace, 9"
        "$mod, 0, workspace, 10"
        "$mod SHIFT, 1, movetoworkspace, 1"
        "$mod SHIFT, 2, movetoworkspace, 2"
        "$mod SHIFT, 3, movetoworkspace, 3"
        "$mod SHIFT, 4, movetoworkspace, 4"
        "$mod SHIFT, 5, movetoworkspace, 5"
        "$mod SHIFT, 6, movetoworkspace, 6"
        "$mod SHIFT, 7, movetoworkspace, 7"
        "$mod SHIFT, 8, movetoworkspace, 8"
        "$mod SHIFT, 9, movetoworkspace, 9"
        "$mod SHIFT, 0, movetoworkspace, 10"
        "$mod, mouse_down, workspace, e+1"
        "$mod, mouse_up, workspace, e-1"
        # Region/window snips open in satty (annotate, Ctrl+C to copy, Ctrl+S to save);
        # only full-screen captures auto-save to disk.
        ", Print, exec, pkill slurp || true; $screenshotEdit region"
        "SHIFT, Print, exec, pkill slurp || true; $screenshotEdit window"
        "CTRL, Print, exec, pkill slurp || true; hyprshot -m output -o ~/Pictures/Screenshots"
        "$mod SHIFT, S, exec, pkill slurp || true; $screenshotEdit region"
        "$mod SHIFT, R, exec, desktop-capture record"
        "$mod SHIFT, T, exec, desktop-capture ocr"
        "$mod SHIFT, Q, exec, desktop-capture qr"
        "$mod, Print, exec, hyprpicker -a"
        "$mod CTRL, C, exec, desktop-capture menu"
        "$mod CTRL, period, exec, media-transcode"
        "$mod CTRL, X, exec, voxtype record toggle"
        "$mod CTRL, Z, exec, sleep-inhibit"
        ", F9, exec, voxtype record start"
        "$mod, T, exec, $terminal"
        "CTRL ALT, T, exec, dolphin-open-terminal"
        "CTRL ALT, V, exec, dolphin-open-vscode"
        "CTRL ALT, G, exec, dolphin-open-antigravity"
        "$mod, H, exec, desktop-shortcuts"
        "$mod, S, exec, caelestia shell drawers toggle sidebar"
        "$mod, I, exec, bash -c 'hyprctl clients | grep -q intelligence-center && hyprctl dispatch closewindow class:intelligence-center || ghostty --class=intelligence-center -e antigravity'"
        "$mod, C, exec, caelestia shell drawers toggle dashboard"
        "$mod, N, exec, caelestia shell drawers toggle utilities"
        "$mod, M, exec, caelestia shell drawers toggle session"
        "CTRL SHIFT, Escape, exec, caelestia-monitor"

        "$mod, MINUS, togglespecialworkspace, magic"
        "$mod SHIFT, MINUS, movetoworkspacesilent, special:magic"
        # Move window out of special/magic back to the current regular workspace
        "$mod, plus, movetoworkspace, e+0"
      ];

      binde = [
        "$mod CTRL, Left, moveactive, -40 0"
        "$mod CTRL, Right, moveactive, 40 0"
        "$mod CTRL, Up, moveactive, 0 -40"
        "$mod CTRL, Down, moveactive, 0 40"
      ];

      bindm = [
        "$mod, mouse:272, movewindow"
        "$mod, mouse:273, resizewindow"
      ];

      bindr = [
        "SUPER, SUPER_L, exec, $menu"
        ", F9, exec, voxtype record stop"
      ];

      bindel = [
        ",XF86AudioRaiseVolume, exec, wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
        ",XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
        ",XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
        ",XF86AudioMicMute, exec, wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
        ",XF86MonBrightnessUp, exec, brightnessctl s 10%+"
        ",XF86MonBrightnessDown, exec, brightnessctl s 10%-"
      ];

      bindl = [
        ",XF86AudioNext, exec, playerctl next"
        ",XF86AudioPause, exec, playerctl play-pause"
        ",XF86AudioPlay, exec, playerctl play-pause"
        ",XF86AudioPrev, exec, playerctl previous"
      ];

      windowrule = [
        "match:class .*, suppress_event maximize"
        "match:class ^$, match:title ^$, match:xwayland 1, match:float 1, match:fullscreen 0, match:pin 0, no_initial_focus on"
        "match:class ^(pavucontrol)$, float on"
        "match:class ^(nm-applet)$, float on"
        "match:class ^(nm-connection-editor)$, float on"
        "match:title ^(Picture-in-Picture)$, pin on"
        "match:class (intelligence-center), float on"
        "match:class (intelligence-center), size 35% 95%"
        "match:class (intelligence-center), move 64% 2.5%"
        "match:class (intelligence-center), opacity 0.9"
        "match:class (intelligence-center), animation slide right"
        # Screenshot annotation editor
        "match:class ^(com.gabm.satty)$, float on"
        "match:class ^(com.gabm.satty)$, size 75% 80%"
        "match:class ^(com.gabm.satty)$, center on"
        # Cheat sheet overlay
        "match:class ^(hypr-cheatsheet)$, float on"
        "match:class ^(hypr-cheatsheet)$, size 820 620"
        "match:class ^(hypr-cheatsheet)$, center on"
        "match:class ^(hypr-cheatsheet)$, opacity 0.97"
        "match:class ^(hypr-cheatsheet)$, animation popin 80%"
      ];

      layerrule = [
        "blur on, match:namespace caelestia"
        "ignore_alpha 0.5, match:namespace caelestia"
        "blur on, match:namespace notifications"
        "ignore_alpha 0.5, match:namespace notifications"
        "blur on, match:namespace dashboard"
        "ignore_alpha 0.5, match:namespace dashboard"
        "blur on, match:namespace launcher"
        "ignore_alpha 0.5, match:namespace launcher"
        "blur on, match:namespace nwg-dock"
        "ignore_alpha 0.5, match:namespace nwg-dock"
        "blur on, match:namespace quickshell"
        "ignore_alpha 0.5, match:namespace quickshell"
        "blur on, match:namespace sidebar"
        "ignore_alpha 0.5, match:namespace sidebar"
        "blur on, match:namespace fuzzel"
        "ignore_alpha 0.5, match:namespace fuzzel"
      ];
    };
  };

  services.hypridle = {
    enable = true;
    # Default is graphical-session.target, which also started it under Plasma,
    # GNOME and COSMIC: its backlight dim raced PowerDevil's and left the panel dark.
    systemdTarget = "hyprland-session.target";
    settings = {
      general = {
        # Use the shell's own lock screen for idleness
        lock_cmd = "hyprctl dispatch global caelestia:lock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
      listener = [
        {
          timeout = 300;
          on-timeout = "brightnessctl -s set 10";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 600;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 900;
          on-timeout = "hyprctl dispatch dpms off";
          on-resume = "hyprctl dispatch dpms on";
        }
      ];
    };
  };

  programs.hyprlock = {
    enable = true;
    settings = {
      general = {
        disable_loading_bar = true;
        grace = 0;
        hide_cursor = true;
        no_fade_in = false;
      };
      background = [
        {
          monitor = "";
          # Set to screenshot for now to ensure it's not black,
          # but we can try the path again if this works
          path = "screenshot";
          color = "rgba(25, 20, 20, 1.0)";
          blur_passes = 2;
          blur_size = 7;
        }
      ];
      input-field = [
        {
          size = "250, 50";
          position = "0, -80";
          monitor = "";
          dots_center = true;
          fade_on_empty = false;
          font_color = "rgb(cdd6f4)";
          inner_color = "rgb(1e1e2e)";
          outer_color = "rgb(89b4fa)";
          outline_thickness = 3;
          placeholder_text = "<i>Password...</i>";
          shadow_passes = 2;
        }
      ];
      label = [
        # Time
        {
          monitor = "";
          text = "$TIME";
          color = "rgba(cdd6f4ff)";
          font_size = 90;
          font_family = "JetBrainsMono Nerd Font";
          position = "0, 160";
          halign = "center";
          valign = "center";
        }
        # Date
        {
          monitor = "";
          text = "cmd[SH] date +'%A, %d %B'";
          color = "rgba(cdd6f4ff)";
          font_size = 24;
          font_family = "JetBrainsMono Nerd Font";
          position = "0, 80";
          halign = "center";
          valign = "center";
        }
        # User
        {
          monitor = "";
          text = "Hi there, $USER";
          color = "rgba(cdd6f4ff)";
          font_size = 20;
          font_family = "JetBrainsMono Nerd Font";
          position = "0, -20";
          halign = "center";
          valign = "center";
        }
        # Battery / System Info
        {
          monitor = "";
          text = "cmd[SH] echo \"$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo 100)% | $(nmcli -t -f ACTIVE,SSID dev wifi | grep '^yes' | cut -d: -f2 || echo 'Ethernet')\"";
          color = "rgba(cdd6f4ff)";
          font_size = 14;
          font_family = "JetBrainsMono Nerd Font";
          position = "0, -130";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };
}
