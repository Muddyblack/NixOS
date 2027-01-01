{
  config,
  lib,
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
  some = value: {
    __type = "optional";
    inherit value;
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
  visualizerDefaults = pkgs.writeText "audio-visualizer-cosmic.json" (builtins.toJSON (import ./audio-visualizer-look.nix
    // {
      desktopLayer = true;
      # Top edge as a fraction of the screen: centres the card vertically.
      verticalPosition = 0.45;
      alwaysVisible = false;
      hideWhenPaused = true;
      pauseWhenCovered = false;
      batterySaver = true;
    }));
in {
  home.packages = with pkgs; [
    cosmic-ext-applet-caffeine
    cosmic-ext-applet-external-monitor-brightness
    cosmic-ext-applet-privacy-indicator
    cosmic-ext-tweaks
    dusk-line-icon-theme
    tidesi-cosmic-bin
    nixdatifier-app
    audio-visualizer-hyprland
  ];

  systemd.user.services.audio-visualizer-cosmic = {
    Unit = {
      Description = "Audio visualizer on the COSMIC desktop";
      After = ["cosmic-session.target"];
      PartOf = ["cosmic-session.target"];
    };
    Service = {
      ExecStart = lib.getExe pkgs.audio-visualizer-hyprland;
      Environment = [
        "AUDIO_WAVE_DEFAULTS=${visualizerDefaults}"
        # Cava listens to the speakers; the privacy applet reports any plain
        # Stream/Input/Audio node as a microphone.
        "'PIPEWIRE_PROPS={ media.class = \"Stream/Input/Audio/Internal\" }'"
      ];
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = ["cosmic-session.target"];
  };

  systemd.user.services.nixdatifier-cosmic = {
    Unit = {
      Description = "Nixdatifier in the COSMIC tray";
      After = ["cosmic-session.target"];
      PartOf = ["cosmic-session.target"];
      # A rebuild started from the app must not restart it halfway through.
      X-SwitchMethod = "keep-old";
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.nixdatifier-app} --background";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = ["cosmic-session.target"];
  };

  xdg.desktopEntries.audio-visualizer-settings = {
    name = "Audio Visualizer Settings";
    exec = "${lib.getExe pkgs.audio-visualizer-hyprland} ipc call settings open";
    icon = "preferences-desktop-sound";
    categories = ["Settings"];
  };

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

    appearance.theme = {
      mode = "dark";
      dark = {
        accent = some {
          red = 0.560784;
          green = 0.705882;
          blue = 0.960784;
        };
        bg_color = some {
          red = 0.14902;
          green = 0.078431;
          blue = 0.180392;
          alpha = 1.0;
        };
        active_hint = 0;
        frosted = enumVariant "High";
        frosted_windows = true;
        frosted_system_interface = true;
        frosted_panel = true;
        frosted_applets = true;
        # Maximized apps stay opaque: no fullscreen blur on the iGPU.
        frosted_maximized_apps = false;
        icon_theme = "Dusk-Line";
      };
    };

    configFile = {
      # cosmic-ctl build-theme predates icon_theme and leaves it out.
      "com.system76.CosmicTheme.Dark" = {
        version = 2;
        entries.icon_theme = "Dusk-Line";
      };
      # cosmic-manager only knows the pre-1.12 autohide struct, which
      # cosmic-panel rejects and resets to Never.
      "com.system76.CosmicPanel.Dock".entries = {
        autohide = lib.mkForce (enumVariant "OnOverlap");
        autohide_behavior = {
          handle_size = 4;
          transition_time = 200;
          unhide_delay = 200;
          wait_time = 1000;
        };
      };
      "com.system76.CosmicPanel.Panel".entries.autohide = lib.mkForce (enumVariant "Never");
    };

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
      # Required since 1.12: without it the whole touchpad config is rejected.
      state = enumVariant "Enabled";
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
          drag_lock = false;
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
            value = 2.0;
          };
        };
      };
    };

    applets.app-list.settings.favorites = [
      "antigravity"
      "antigravity-ide"
      "code"
      "zen"
      "com.mitchellh.ghostty"
      "org.kde.dolphin"
    ];

    panels = [
      {
        name = "Panel";
        anchor = enumVariant "Top";
        anchor_gap = true;
        background = enumVariant "ThemeDefault";
        border_radius_override = some 16;
        expand_to_edges = true;
        margin = 8;
        opacity = 0.5;
        padding_override = some 4;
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
                "org.muddyblack.tidesi.CosmicApplet"
                "com.system76.CosmicAppletStatusArea"
                "net.tropicbliss.CosmicExtAppletCaffeine"
                "com.system76.CosmicAppletTiling"
                "com.system76.CosmicAppletNotifications"
                "io.github.cosmic_utils.cosmic-ext-applet-external-monitor-brightness"
                "com.system76.CosmicAppletBluetooth"
                "com.system76.CosmicAppletAudio"
                "com.system76.CosmicAppletNetwork"
                "com.system76.CosmicAppletBattery"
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
        autohover_delay_ms = {
          __type = "optional";
          value = 200;
        };
        background = enumVariant "ThemeDefault";
        border_radius_override = some 24;
        expand_to_edges = false;
        # Bottom puts the dock beneath every window, so it was only visible on
        # an empty desktop. Top lets the autohide reveal draw over windows.
        layer = enumVariant "Top";
        margin = 8;
        opacity = 0.5;
        padding_override = some 4;
        spacing = 4;
        output = enumVariant "All";
        size = enumVariant "M";
        plugins_center = {
          __type = "optional";
          value = [
            "com.system76.CosmicPanelAppButton"
            "com.system76.CosmicAppList"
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
