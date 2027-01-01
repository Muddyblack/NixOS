{
  config,
  pkgs,
  ...
}: let
  enumVariant = variant: {
    __type = "enum";
    inherit variant;
  };
  systemAction = variant: {
    __type = "enum";
    variant = "System";
    value = [(enumVariant variant)];
  };
  directionAction = variant: dir: {
    __type = "enum";
    inherit variant;
    value = [(enumVariant dir)];
  };
  workspaceAction = variant: n: {
    __type = "enum";
    inherit variant;
    value = [n];
  };
  spawn = cmd: {
    __type = "enum";
    variant = "Spawn";
    value = [cmd];
  };

  # Hyprland-style Super+1..0 (workspace 10) and Super+Shift+1..0 (send to workspace).
  workspaceShortcuts = mods: variant:
    map (n: {
      key = "${mods}+${toString (
        if n == 10
        then 0
        else n
      )}";
      action = workspaceAction variant n;
    }) (builtins.genList (i: i + 1) 10);

  # Hyprland-style directional focus/move: Super+arrows, Super+Shift+arrows.
  directionShortcuts = mods: variant:
    map (dir: {
      key = "${mods}+${dir}";
      action = directionAction variant dir;
    }) ["Left" "Right" "Up" "Down"];
in {
  home.packages = with pkgs; [
    cosmic-ext-applet-caffeine
    cosmic-ext-applet-external-monitor-brightness
    cosmic-ext-applet-privacy-indicator
    cosmic-ext-tweaks
  ];

  wayland.desktopManager.cosmic = {
    enable = true;

    systemActions = {
      __type = "map";
      value = [
        {
          key = enumVariant "Terminal";
          value = "ghostty";
        }
        {
          key = enumVariant "Launcher";
          value = "vicinae toggle";
        }
      ];
    };

    appearance.theme.mode = "dark";

    wallpapers = [
      {
        output = "all";
        source = {
          __type = "enum";
          variant = "Path";
          value = ["${config.home.homeDirectory}/.local/share/wallpapers/desktop.png"];
        };
        filter_by_theme = true;
        filter_method = enumVariant "Lanczos";
        sampling_method = enumVariant "Alphanumeric";
        scaling_mode = enumVariant "Zoom";
        rotation_frequency = 0;
      }
    ];

    # cosmic-comp owns its own libinput handling (independent of
    # services.libinput, same as Hyprland/Plasma each duplicating touchpad
    # config) and defaults touchpad scrolling to Edge, not TwoFinger.
    compositor.input_touchpad = {
      # Two-finger click = right click (matches GNOME's "fingers"); the
      # default button-areas needs a click in the exact bottom-right corner.
      click_method = {
        __type = "optional";
        value = enumVariant "Clickfinger";
      };
      disable_while_typing = {
        __type = "optional";
        value = true;
      };
      tap_config = {
        __type = "optional";
        value = {
          button_map = {
            __type = "optional";
            value = enumVariant "LeftMiddleRight";
          };
          drag = true;
          drag_lock = true;
          enabled = true;
        };
      };
      scroll_config = {
        __type = "optional";
        value = {
          method = {
            __type = "optional";
            value = {
              __type = "enum";
              variant = "TwoFinger";
            };
          };
          natural_scroll = {
            __type = "optional";
            value = true;
          };
          scroll_button = {
            __type = "optional";
            value = 2;
          };
          scroll_factor = {
            __type = "optional";
            value = 1.0;
          };
        };
      };
    };

    applets.app-list.settings.favorites = [
      "com.mitchellh.ghostty"
      "zen"
      "antigravity"
      "antigravity-ide"
      "code"
      "org.kde.dolphin"
    ];

    panels = [
      {
        name = "Panel";
        anchor = enumVariant "Top";
        anchor_gap = false;
        autohide = {
          __type = "optional";
          value = null;
        };
        background = enumVariant "ThemeDefault";
        border_radius = 0;
        expand_to_edges = true;
        margin = 0;
        opacity = 0.9;
        padding = 4;
        spacing = 4;
        # "All", never a hardcoded output name — laptop with a variable
        # external-monitor setup. "Active" reserves the exclusive zone but
        # never draws the panel.
        output = enumVariant "All";
        size = enumVariant "S";
        plugins_center = {
          __type = "optional";
          value = ["com.system76.CosmicAppletTime"];
        };
        plugins_wings = {
          __type = "optional";
          value = {
            __type = "tuple";
            value = [
              [
                "com.system76.CosmicPanelWorkspacesButton"
                "com.system76.CosmicAppletWorkspaces"
              ]
              [
                "dev.DBrox.CosmicPrivacyIndicator"
                "com.system76.CosmicAppletStatusArea"
                "net.tropicbliss.CosmicExtAppletCaffeine"
                "com.system76.CosmicAppletTiling"
                "com.system76.CosmicAppletInputSources"
                "com.system76.CosmicAppletAudio"
                "io.github.cosmic_utils.cosmic-ext-applet-external-monitor-brightness"
                "com.system76.CosmicAppletNetwork"
                "com.system76.CosmicAppletBattery"
                "com.system76.CosmicAppletNotifications"
                "com.system76.CosmicAppletBluetooth"
                "com.system76.CosmicAppletPower"
              ]
            ];
          };
        };
      }
      {
        name = "Dock";
        anchor = enumVariant "Bottom";
        anchor_gap = true;
        # KDE-style auto-hide: slides away, reappears on hover at the edge.
        autohide = {
          __type = "optional";
          value = {
            handle_size = 4;
            transition_time = 200;
            wait_time = 1000;
          };
        };
        autohover_delay_ms = {
          __type = "optional";
          value = 200;
        };
        background = enumVariant "ThemeDefault";
        border_radius = 24;
        expand_to_edges = false;
        # Bottom puts the dock beneath every window, so it was only visible on
        # an empty desktop. Top lets the autohide reveal draw over windows.
        layer = enumVariant "Top";
        margin = 8;
        opacity = 0.85;
        padding = 4;
        spacing = 4;
        output = enumVariant "All";
        size = enumVariant "M";
        plugins_center = {
          __type = "optional";
          value = [
            "com.system76.CosmicPanelAppButton"
            "com.system76.CosmicAppList"
            "com.system76.CosmicAppletMinimize"
          ];
        };
        plugins_wings = {
          __type = "optional";
          value = {
            __type = "tuple";
            value = [[] []];
          };
        };
      }
    ];

    shortcuts =
      [
        {
          key = "Super+A";
          action = spawn "${pkgs.software-library}/bin/software-library";
        }
        {
          key = "Super+Shift+V";
          action = spawn "vicinae deeplink vicinae://launch/clipboard/history";
        }
        # {
        #   key = "Super+Ctrl+V";
        #   action = spawn "${pkgs.copyq}/bin/copyq toggle";
        # }
        {
          key = "Super+Space";
          action = spawn "vicinae toggle";
        }
        {
          key = "Super+Ctrl+X";
          action = spawn "${pkgs.voxtype}/bin/voxtype record toggle";
        }
        {
          key = "Super+Ctrl+Z";
          action = spawn "sleep-inhibit";
        }
        {
          key = "Super+Ctrl+C";
          action = spawn "desktop-capture menu";
        }
        {
          key = "Super+Shift+R";
          action = spawn "desktop-capture record";
        }
        {
          key = "Super+Shift+T";
          action = spawn "desktop-capture ocr";
        }
        {
          key = "Super+Shift+Q";
          action = spawn "desktop-capture qr";
        }
        {
          key = "Super+H";
          action = spawn "desktop-shortcuts";
        }
        {
          key = "Super+Alt+P";
          action = enumVariant "ToggleSticky";
        }
        {
          key = "Super+Ctrl+A";
          action = systemAction "AppLibrary";
        }
        {
          key = "Super+Return";
          action = spawn "ghostty";
        }
        {
          key = "Ctrl+Alt+T";
          action = spawn "dolphin-open-terminal";
        }
        {
          key = "Ctrl+Alt+V";
          action = spawn "dolphin-open-vscode";
        }
        {
          key = "Ctrl+Alt+G";
          action = spawn "dolphin-open-antigravity";
        }
        {
          key = "Super+T";
          action = spawn "ghostty";
        }
        {
          key = "Super+E";
          action = spawn "dolphin";
        }
        {
          key = "Super+Q";
          action = enumVariant "Close";
        }
        {
          key = "Super+F";
          action = enumVariant "Fullscreen";
        }
        {
          key = "Super+V";
          action = enumVariant "ToggleWindowFloating";
        }
        {
          key = "Super+W";
          action = systemAction "WorkspaceOverview";
        }
        {
          key = "Alt+Tab";
          action = systemAction "WindowSwitcher";
        }
        {
          key = "Alt+Shift+Tab";
          action = systemAction "WindowSwitcherPrevious";
        }
        {
          key = "Super+L";
          action = systemAction "LockScreen";
        }
        {
          key = "Ctrl+Alt+Delete";
          action = systemAction "LogOut";
        }
        {
          key = "Print";
          action = systemAction "Screenshot";
        }
        {
          key = "Super+Shift+S";
          action = systemAction "Screenshot";
        }
        {
          key = "XF86AudioRaiseVolume";
          action = systemAction "VolumeRaise";
        }
        {
          key = "XF86AudioLowerVolume";
          action = systemAction "VolumeLower";
        }
        {
          key = "XF86AudioMute";
          action = systemAction "Mute";
        }
        {
          key = "XF86AudioMicMute";
          action = systemAction "MuteMic";
        }
        {
          key = "XF86MonBrightnessUp";
          action = systemAction "BrightnessUp";
        }
        {
          key = "XF86MonBrightnessDown";
          action = systemAction "BrightnessDown";
        }
        {
          key = "XF86AudioNext";
          action = systemAction "PlayNext";
        }
        {
          key = "XF86AudioPrev";
          action = systemAction "PlayPrev";
        }
        {
          key = "XF86AudioPlay";
          action = systemAction "PlayPause";
        }
        {
          key = "XF86AudioPause";
          action = systemAction "PlayPause";
        }
      ]
      ++ directionShortcuts "Super" "Focus"
      ++ directionShortcuts "Super+Shift" "Move"
      ++ workspaceShortcuts "Super" "Workspace"
      ++ workspaceShortcuts "Super+Shift" "SendToWorkspace";
  };
}
