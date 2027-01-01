{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  ibusEnabled = osConfig.i18n.inputMethod.enable && osConfig.i18n.inputMethod.type == "ibus";
  lua = lib.generators.mkLuaInline;
  toLua = lib.generators.toLua {};

  # `description` is what hypr-cheatsheet lists; Hyprland itself only reports a
  # function address for Lua binds.
  dsp = call: {
    action = "hl.dsp.${call}";
    description = call;
  };
  exec = cmd: {
    action = "hl.dsp.exec_cmd(${toLua cmd})";
    description = cmd;
  };
  fn = description: body: {
    action = "function()\n${body}end";
    inherit description;
  };
  mkBinds = flags:
    lib.mapAttrsToList (keys: {
      action,
      description,
    }: {_args = [keys (lua action) (flags // {inherit description;})];});

  terminal = "ghostty";
  menu = "vicinae toggle";
  # Snip into satty editor: annotate/crop, Ctrl+C copies, Ctrl+S saves, Esc discards
  screenshotEdit = pkgs.writeShellScript "screenshot-edit" ''
    mkdir -p "$HOME/Pictures/Screenshots"
    hyprshot -m "$1" -z --raw | satty --filename -
  '';

  startup =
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

  dpms = action: "hyprctl dispatch 'hl.dsp.dpms({ action = \"${action}\" })'";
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

  # Shared by screenshotEdit and caelestia's swappy shim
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
    # Hyprland 0.57 dropped hyprlang: a hyprland.conf is ignored and replaced by
    # an autogenerated default hyprland.lua.
    configType = "lua";
    systemd = {
      variables = ["--all"];
      # The default also stops hyprland-session.target first, which propagates to
      # graphical-session.target and ends a UWSM session right after login.
      extraCommands = ["systemctl --user start hyprland-session.target"];
    };

    settings = {
      # Scale stays pinned at 1. `auto` derives a scale from the panel's
      # physical size and picks 1.5x on this laptop's eDP-1, which blows up
      # every client. Try `auto` again only behind a per-output line, after
      # checking `hyprctl monitors` for what it actually chose.
      #
      # Positions are pinned because `auto` places outputs in connect order,
      # which put the laptop panel leftmost. Physical order, left to right:
      # DP-7, AOC, DP-6, laptop. Both Samsungs share one description, so they
      # are matched by port; if the dock renumbers its ports, fix them here.
      monitor =
        lib.mapAttrsToList (output: position: {
          inherit output position;
          mode = "preferred";
          scale = 1;
        }) {
          "DP-7" = "0x0";
          "desc:AOC AG251FWG2 0x0000031E" = "1920x0";
          "DP-6" = "3840x0";
          "eDP-1" = "5760x0";
          "" = "auto";
        };

      on._args = [
        "hyprland.start"
        (lua "function()\n${lib.concatMapStrings (cmd: "  hl.exec_cmd(${toLua cmd})\n") startup}end")
      ];

      env = lib.mapAttrsToList (name: value: {_args = [name value];}) {
        XCURSOR_SIZE = "24";
        QT_QPA_PLATFORM = "wayland;xcb";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        NIXOS_OZONE_WL = "1";
        XDG_CURRENT_DESKTOP = "Hyprland";
        XDG_SESSION_TYPE = "wayland";
        XDG_SESSION_DESKTOP = "Hyprland";
        KDE_SESSION_VERSION = "6";
        # KDE open-with dialog / app lists read ''${XDG_MENU_PREFIX}applications.menu;
        # only plasma-applications.menu exists, and Plasma sets this itself. Without
        # it the "Choose an application" dialog is empty under Hyprland.
        XDG_MENU_PREFIX = "plasma-";
      };

      config = {
        general = {
          gaps_in = 6;
          gaps_out = 12;
          border_size = 2;
          col = {
            active_border = {
              colors = ["rgba(89b4faee)" "rgba(cba6f7ee)"];
              angle = 45;
            };
            inactive_border = "rgba(1e1e2eaa)";
          };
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

        animations.enabled = true;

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
            tap_to_click = true;
            clickfinger_behavior = true; # two-finger click = right click
            disable_while_typing = true;
          };
        };
      };

      curve =
        lib.mapAttrsToList (name: points: {
          _args = [
            name
            {
              type = "bezier";
              inherit points;
            }
          ];
        }) {
          easeOutQuint = [[0.23 1] [0.32 1]];
          easeInOutCubic = [[0.65 0.05] [0.36 1]];
          linear = [[0 0] [1 1]];
          almostLinear = [[0.5 0.5] [0.75 1]];
          quick = [[0.15 0] [0.1 1]];
        };

      animation = let
        anim = leaf: speed: bezier: {
          inherit leaf speed bezier;
          enabled = true;
        };
        styled = leaf: speed: bezier: style: anim leaf speed bezier // {inherit style;};
      in [
        (anim "global" 10 "default")
        (anim "border" 5.39 "easeOutQuint")
        (anim "windows" 4.79 "easeOutQuint")
        (styled "windowsIn" 4.1 "easeOutQuint" "popin 87%")
        (styled "windowsOut" 1.49 "linear" "popin 87%")
        (anim "fadeIn" 1.73 "almostLinear")
        (anim "fadeOut" 1.46 "almostLinear")
        (anim "fade" 3.03 "quick")
        (anim "layers" 3.81 "easeOutQuint")
        (styled "layersIn" 4 "easeOutQuint" "fade")
        (styled "layersOut" 1.5 "linear" "fade")
        (anim "fadeLayersIn" 1.79 "almostLinear")
        (anim "fadeLayersOut" 1.39 "almostLinear")
        (styled "workspaces" 1.94 "almostLinear" "fade")
        (styled "workspacesIn" 1.21 "almostLinear" "fade")
        (styled "workspacesOut" 1.94 "almostLinear" "fade")
      ];

      gesture = [
        {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        }
        {
          fingers = 4;
          direction = "up";
          action = "fullscreen";
        }
        {
          fingers = 4;
          direction = "down";
          action = "close";
        }
      ];

      bind =
        mkBinds {} ({
            "SUPER + Return" = exec terminal;
            "SUPER + Q" = dsp "window.close()";
            "SUPER + SHIFT + E" = exec "loginctl terminate-session $XDG_SESSION_ID";
            "SUPER + E" = exec "dolphin";
            "SUPER + V" = dsp "window.float()";
            "SUPER + SHIFT + V" = exec "vicinae deeplink vicinae://launch/clipboard/history";
            # "SUPER + CTRL + V" = exec "copyq toggle";
            "SUPER + Space" = exec menu;
            "SUPER + A" = exec (lib.getExe pkgs.software-library);
            "SUPER + P" = dsp "window.pseudo()";
            "SUPER + J" = dsp "layout(\"togglesplit\")";
            "SUPER + G" = dsp "group.toggle()";
            "SUPER + SHIFT + G" = dsp "window.move({ out_of_group = true })";
            "SUPER + Tab" = dsp "group.next()";
            "SUPER + SHIFT + Tab" = dsp "group.prev()";
            "SUPER + F" = dsp "window.fullscreen({ mode = \"fullscreen\" })";
            "SUPER + SHIFT + F" = dsp "window.fullscreen({ mode = \"maximized\" })";
            "SUPER + L" = dsp "global(\"caelestia:lock\")";
            "SUPER + ALT + P" = fn "float and pin window" ''
              hl.dispatch(hl.dsp.window.float({ action = "enable" }))
              hl.dispatch(hl.dsp.window.pin())
            '';

            "SUPER + mouse_down" = dsp "focus({ workspace = \"e+1\" })";
            "SUPER + mouse_up" = dsp "focus({ workspace = \"e-1\" })";
            # Region/window snips open in satty (annotate, Ctrl+C to copy, Ctrl+S to save);
            # only full-screen captures auto-save to disk.
            "Print" = exec "pkill slurp || true; ${screenshotEdit} region";
            "SHIFT + Print" = exec "pkill slurp || true; ${screenshotEdit} window";
            "CTRL + Print" = exec "pkill slurp || true; hyprshot -m output -o ~/Pictures/Screenshots";
            "SUPER + SHIFT + S" = exec "pkill slurp || true; ${screenshotEdit} region";
            "SUPER + SHIFT + R" = exec "desktop-capture record";
            "SUPER + SHIFT + T" = exec "desktop-capture ocr";
            "SUPER + SHIFT + Q" = exec "desktop-capture qr";
            "SUPER + Print" = exec "hyprpicker -a";
            "SUPER + CTRL + C" = exec "desktop-capture menu";
            "SUPER + CTRL + period" = exec "media-transcode";
            "SUPER + CTRL + X" = exec "voxtype record toggle";
            "SUPER + CTRL + Z" = exec "sleep-inhibit";
            "F9" = exec "voxtype record start";
            "SUPER + T" = exec terminal;
            "CTRL + ALT + T" = exec "dolphin-open-terminal";
            "CTRL + ALT + V" = exec "dolphin-open-vscode";
            "CTRL + ALT + G" = exec "dolphin-open-antigravity";
            "SUPER + H" = exec "desktop-shortcuts";
            "SUPER + S" = exec "caelestia shell drawers toggle sidebar";
            "SUPER + I" = fn "toggle intelligence-center" ''
              if hl.get_window("class:intelligence-center") then
                hl.dispatch(hl.dsp.window.close({ window = "class:intelligence-center" }))
              else
                hl.exec_cmd("${terminal} --class=intelligence-center -e antigravity")
              end
            '';
            "SUPER + C" = exec "caelestia shell drawers toggle dashboard";
            "SUPER + N" = exec "caelestia shell drawers toggle utilities";
            "SUPER + M" = exec "caelestia shell drawers toggle session";
            "CTRL + SHIFT + Escape" = exec "caelestia-monitor";

            "SUPER + minus" = dsp "workspace.toggle_special(\"magic\")";
            "SUPER + SHIFT + minus" = dsp "window.move({ workspace = \"special:magic\", follow = false })";
            # Move window out of special/magic back to the current regular workspace
            "SUPER + plus" = dsp "window.move({ workspace = \"e+0\" })";
          }
          // lib.mergeAttrsList (map (dir: {
            "SUPER + ${dir}" = dsp "focus({ direction = \"${dir}\" })";
            "SUPER + SHIFT + ${dir}" = dsp "window.move({ direction = \"${dir}\" })";
          }) ["left" "right" "up" "down"])
          // lib.mergeAttrsList (map (ws: let
            key = toString (lib.mod ws 10);
          in {
            "SUPER + ${key}" = dsp "focus({ workspace = ${toString ws} })";
            "SUPER + SHIFT + ${key}" = dsp "window.move({ workspace = ${toString ws} })";
          }) (lib.range 1 10)))
        ++ mkBinds {repeating = true;} {
          "SUPER + CTRL + left" = dsp "window.move({ x = -40, y = 0, relative = true })";
          "SUPER + CTRL + right" = dsp "window.move({ x = 40, y = 0, relative = true })";
          "SUPER + CTRL + up" = dsp "window.move({ x = 0, y = -40, relative = true })";
          "SUPER + CTRL + down" = dsp "window.move({ x = 0, y = 40, relative = true })";
        }
        ++ mkBinds {mouse = true;} {
          "SUPER + mouse:272" = dsp "window.drag()";
          "SUPER + mouse:273" = dsp "window.resize()";
        }
        ++ mkBinds {release = true;} {
          "SUPER + SUPER_L" = exec menu;
          "F9" = exec "voxtype record stop";
        }
        ++ mkBinds {
          locked = true;
          repeating = true;
        } {
          "XF86AudioRaiseVolume" = exec "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+";
          "XF86AudioLowerVolume" = exec "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
          "XF86AudioMute" = exec "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
          "XF86AudioMicMute" = exec "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
          "XF86MonBrightnessUp" = exec "brightnessctl s 10%+";
          "XF86MonBrightnessDown" = exec "brightnessctl s 10%-";
        }
        ++ mkBinds {locked = true;} {
          "XF86AudioNext" = exec "playerctl next";
          "XF86AudioPause" = exec "playerctl play-pause";
          "XF86AudioPlay" = exec "playerctl play-pause";
          "XF86AudioPrev" = exec "playerctl previous";
        };

      window_rule = [
        {
          match.class = ".*";
          suppress_event = "maximize";
        }
        {
          match = {
            class = "^$";
            title = "^$";
            xwayland = true;
            float = true;
            fullscreen = false;
            pin = false;
          };
          no_initial_focus = true;
        }
        {
          match.class = "^(pavucontrol|nm-applet|nm-connection-editor)$";
          float = true;
        }
        {
          match.title = "^(Picture-in-Picture)$";
          pin = true;
        }
        {
          match.class = "(intelligence-center)";
          float = true;
          size = ["monitor_w*0.35" "monitor_h*0.95"];
          move = ["monitor_w*0.64" "monitor_h*0.025"];
          opacity = "0.9";
          animation = "slide right";
        }
        # Screenshot annotation editor
        {
          match.class = "^(com.gabm.satty)$";
          float = true;
          size = ["monitor_w*0.75" "monitor_h*0.8"];
          center = true;
        }
        # Cheat sheet overlay
        {
          match.class = "^(hypr-cheatsheet)$";
          float = true;
          size = [820 620];
          center = true;
          opacity = "0.97";
          animation = "popin 80%";
        }
      ];

      layer_rule = map (namespace: {
        match.namespace = namespace;
        blur = true;
        ignore_alpha = 0.5;
      }) ["caelestia" "notifications" "dashboard" "launcher" "nwg-dock" "quickshell" "sidebar" "fuzzel" "vicinae"];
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
        lock_cmd = "hyprctl dispatch 'hl.dsp.global(\"caelestia:lock\")'";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = dpms "enable";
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
          on-timeout = dpms "disable";
          on-resume = dpms "enable";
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
