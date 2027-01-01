{
  lib,
  osConfig,
  config,
  pkgs,
  ...
}: let
  cfg = config.desktop.widgets;
  wallpaper = "${config.home.homeDirectory}/.local/share/wallpapers/desktop.png";

  # Shifted number row per layout — the Meta+Shift+<digit> shortcuts below have
  # to be written as the character the layout actually produces. Add an entry
  # when forking to another layout; anything unlisted falls back to the US row.
  shiftedNumberRows = {
    de = ["!" "\"" "§" "$" "%"];
    us = ["!" "@" "#" "$" "%"];
  };
  shiftedDigits = shiftedNumberRows.${osConfig.keyboardLayout} or shiftedNumberRows.us;

  audioLook = import ./audio-visualizer-look.nix;

  summarySize = {
    width = 240;
    height = 144;
  };

  desktopWidgets =
    (lib.optional cfg.modernClock.enable {
      name = "com.github.prayag2.modernclock";
      config.Appearance = {
        showDate = "true";
        showDay = "true";
        dateFormat = "dd MMM yyyy";
      };
      position = {
        horizontal = 656;
        vertical = 288;
      };
      size = {
        width = 640;
        height = 256;
      };
    })
    ++ (lib.optionals cfg.glassySystemMonitor.enable [
      {
        name = "org.muddyblack.glassySystemMonitor";
        config.General = {
          sections = "cpu";
          showCpuCores = "true";
          cpuTitle = "CPU Cores";
          glowLine = "true";
          gpuBloom = "false";
          targetFps = "24";
          bgColor = "#800d0f1a";
        };
        position = {
          horizontal = 16;
          vertical = 16;
        };
        size = {
          width = 496;
          height = 448;
        };
      }
      {
        name = "org.muddyblack.glassySystemMonitor";
        config.General = {
          sections = "cpu";
          showCpuCores = "false";
          cpuTitle = "CPU Total";
          showYLabels = "false";
          glowLine = "true";
          gpuBloom = "true";
          targetFps = "24";
          bgColor = "#800d0f1a";
        };
        position = {
          horizontal = 16;
          vertical = 480;
        };
        size = summarySize;
      }
      {
        name = "org.muddyblack.glassySystemMonitor";
        config.General = {
          sections = "memory";
          memoryTitle = "Memory";
          showYLabels = "false";
          glowLine = "true";
          gpuBloom = "true";
          targetFps = "24";
          bgColor = "#800d0f1a";
        };
        position = {
          horizontal = 272;
          vertical = 480;
        };
        size = summarySize;
      }
      {
        name = "org.muddyblack.glassySystemMonitor";
        config.General = {
          sections = "network";
          networkTitle = "Network Speed";
          networkInterface = "auto";
          glowLine = "true";
          gpuBloom = "true";
          targetFps = "24";
          bgColor = "#800d0f1a";
        };
        position = {
          horizontal = 16;
          vertical = 640;
        };
        size = {
          width = 496;
          height = 192;
        };
      }
    ])
    ++ (lib.optional cfg.kscreen.enable {
      name = "org.kde.kscreen";
      position = {
        horizontal = 1472;
        vertical = 688;
      };
      size = {
        width = 448;
        height = 256;
      };
    });

  # Plasma's AppletsLayout treats addWidget() coordinates as hints: widgets
  # spawning at their implicit size collide and get shoved, and on dock/undock
  # the transient panel shuffle shrinks the layout area so it relocates (and
  # shrinks) whatever sits outside, then SAVES that as ItemGeometries-<WxH>.
  # Only geometry loaded from config at plasmashell start is honoured exactly,
  # and the scripting `widget.geometry` setter is a no-op on Plasma 6.
  # So: write the Nix geometry straight into the screen-0 containment's
  # ItemGeometries key and restart plasmashell — but only when it drifted.
  pinWidgetsJs = pkgs.writeText "plasma-pin-widgets.js" ''
    const want = ${builtins.toJSON (map (w: {
        inherit (w) name;
        geom = [w.position.horizontal w.position.vertical w.size.width w.size.height 0];
      })
      desktopWidgets)};
    const wanted = {};
    want.forEach(w => { wanted[w.name] = true; });
    const parse = s => {
      const out = {};
      s.split(";").filter(e => e.indexOf(":") > 0).forEach(e => {
        const i = e.indexOf(":");
        out[e.slice(0, i)] = e.slice(i + 1);
      });
      return out;
    };
    let result = "ok";
    for (const d of desktops().filter(d => d.screen === 0)) {
      // plasma-manager adds in list order, so ascending ids == Nix order.
      const mine = d.widgets().filter(w => wanted[w.type]).sort((a, b) => a.id - b.id);
      if (mine.length !== want.length || mine.some((w, i) => w.type !== want[i].name)) {
        result = "mismatch"; // layout not ours (yet) — leave it alone
        continue;
      }
      const g = screenGeometry(d.screen);
      const key = "ItemGeometries-" + Math.round(g.width) + "x" + Math.round(g.height);
      d.currentConfigGroup = [];
      const have = parse(d.readConfig(key, ""));
      const next = parse(d.readConfig(key, "")); // keeps hand-placed extras
      let drift = false;
      mine.forEach((w, i) => {
        const k = "Applet-" + w.id;
        const cur = (have[k] || "").split(",").map(Number);
        if (want[i].geom.some((v, j) => Math.round(cur[j]) !== v)) drift = true;
        next[k] = want[i].geom.join(",");
      });
      if (drift) {
        const s = Object.keys(next).map(k => k + ":" + next[k] + ";").join("");
        d.writeConfig(key, s);
        d.writeConfig("ItemGeometriesHorizontal", s);
        result = "drift";
      }
    }
    print(result);
  '';

  qdbus = "${pkgs.kdePackages.qttools}/bin/qdbus";

  # Writes the pinned geometry into plasmashell's in-memory config; prints
  # ok / drift / mismatch. Does NOT restart (callers decide).
  pinWidgetsWrite = pkgs.writeShellScript "plasma-pin-widgets-write" ''
    ${qdbus} org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
      "$(cat ${pinWidgetsJs})" 2>/dev/null || echo unavailable
  '';

  pinWidgets = pkgs.writeShellScript "plasma-pin-widgets" ''
    out=$(${pinWidgetsWrite})
    case "$out" in
      *drift*)
        echo "desktop widgets drifted; restoring Nix geometry"
        sleep 1 # let KConfig's sync timer flush
        ${pkgs.systemd}/bin/systemctl --user restart plasma-plasmashell.service ;;
      *) echo "pin: $out" ;;
    esac
  '';

  makeTopPanel = screen: {
    inherit screen;
    location = "top";
    height = 32;
    floating = true;
    hiding = "none";
    opacity = "translucent";
    widgets =
      [
        # Launcher removed — use Meta (Vicinae) instead.
        {
          name = "org.kde.plasma.pager";
          config.General = {
            displayedText = "2"; # 0 = desktop number, 1 = desktop name, 2 = none (just thumbnails)
            showWindowIcons = "false";
          };
        }
        "org.kde.plasma.panelspacer"
      ]
      ++ (lib.optional cfg.plasmaAudioVisualizer.enable {
        name = "org.muddyblack.plasmaAudioVisualizer";
        config.General = {
          appleTrackInfo = "true";
          onlineTrackInfo = "true";
          popupAppearance = builtins.toJSON audioLook;
          # Compact pill in the panel: round art, progress bar, scrolling title.
          panelAppearance = builtins.toJSON (audioLook
            // {
              layoutMode = "pill";
              pillProgress = "bar";
              progressBarStyle = 6;
              artShape = "circle";
              marquee = true;
              hoverDetails = "off";
            });
        };
      })
      ++ ["org.kde.plasma.panelspacer"]
      ++ (lib.optional cfg.weather.enable {
        name = "org.kde.plasma.advanced-weather-widget";
        config.General = {
          # European metric units
          unitsMode = "metric";
          temperatureUnit = "C";
          pressureUnit = "hPa";
          windSpeedUnit = "kmh";
          precipitationUnit = "mm";
          altitudeUnit = "m";
          # Panel: show just weather icon — click opens full detail popup
          panelInfoMode = "simple";
          panelShowWeatherIcon = "true";
          panelShowTemperature = "false";
          panelShowLocation = "false";
          # Full popup: open details tab with advanced card layout
          widgetLayoutMode = "advanced";
          widgetDefaultTab = "details";
          widgetVisibleTabs = "both";
          radarEnabled = "true";
          # Refresh every 15 minutes
          refreshIntervalMinutes = "15";
          autoRefresh = "true";
          autoDetectLocation = "false";
          tooltipEnabled = "false";
          alertNotificationsEnabled = "false";
          notificationTodayEnabled = "false";
          notificationTomorrowEnabled = "false";
          notificationRainEnabled = "false";
          notificationSnowEnabled = "false";
          notificationUvEnabled = "false";
          notificationSpaceWeatherEnabled = "false";
        };
      })
      ++ (lib.optional cfg.tidesi.enable {
        name = "org.muddyblack.tidesi";
        config.General = {
          claudeEnabled = "true";
          antigravityEnabled = "true";
          openaiEnabled = "true";
          mistralEnabled = "true";
          kiroEnabled = "true";
          popupBgOpacity = "0.4";
          cardBgOpacity = "0.1";
        };
      })
      ++ (lib.optional cfg.glassySystemMonitor.enable {
        name = "org.muddyblack.glassySystemMonitor";
        config.General = {
          sections = "network";
          panelSections = "network";
          panelMode = "true";
          networkInterface = "auto";
          panelPlainText = "true";
          panelShowBg = "false";
          glowLine = "true";
          gpuBloom = "true";
          targetFps = "15";
        };
      })
      ++ (lib.optional cfg.nixosGenerationExplorer.enable {
        name = "org.muddyblack.nixosGenerationExplorer";
        config.General = {
          # /etc/nixos is symlinked to the flake dir by deploy.sh —
          # works for any user without hardcoding the path.
          flakePath = "/etc/nixos";
          maxGenerations = "30";
          commandTerminal = "ghostty";
          customCommands = builtins.toJSON [
            {
              label = "upnix";
              cmd = "upnix";
              color = "accent";
            }
            {
              label = "update";
              cmd = "update";
              color = "default";
            }
          ];
          secretsPath = "/run/secrets";
          secretsSourcePath = "/etc/nixos/secrets/secrets.yaml";
          # Lift GitHub's anonymous rate limit for release notes with the gh login.
          githubUseGh = "true";
          # Use original colored SVG — isMask:false path, no accent-color tinting
          iconStyle = "colored";
          compactStyle = "icon";
          # Translucent dark background matching the panel look
          showBg = "true";
          bgColor = "#990a0c14";
        };
      })
      ++ (lib.optional cfg.gitpulse.enable {
        name = "org.muddyblack.gitpulse";
        config.General.useGhCli = "true";
      })
      ++ (lib.optional cfg.tagesschau.enable {
        name = "org.muddyblack.tagesschauWidget";
      })
      ++ [
        {
          systemTray = {
            icons = {
              spacing = "small";
              scaleToFit = false;
            };
            items = {
              shown = [
                "org.kde.plasma.notifications"
                "org.kde.plasma.volume"
                "org.kde.plasma.bluetooth"
                "org.kde.plasma.networkmanagement"
                "org.kde.plasma.battery"
              ];
              hidden = [
                "org.kde.plasma.brightness"
                "org.kde.plasma.clipboard"
                "org.kde.plasma.devicenotifier"
                "org.kde.plasma.keyboardlayout"
                "org.kde.plasma.mediacontroller"
              ];
            };
          };
        }
        {
          name = "org.kde.plasma.digitalclock";
          config.Appearance = {
            dateFormat = "custom";
            customDateFormat = "ddd d MMM";
            showDate = "true";
            showSeconds = "never";
            use24hFormat = "2";
            selectedTimeZone = "Local";
          };
        }
      ];
  };

  # Helper to create bottom panel (dock)
  makeBottomPanel = screen: {
    inherit screen;
    location = "bottom";
    height = 60;
    lengthMode = "fit";
    floating = true;
    hiding = "dodgewindows";
    alignment = "center";
    opacity = "translucent";
    widgets = [
      {
        iconTasks = {
          launchers = [
            "applications:kwin-overview.desktop"
            "applications:antigravity.desktop"
            "applications:antigravity-ide.desktop"
            "applications:code.desktop"
            "applications:zen.desktop"
          ];
          appearance = {
            showTooltips = true;
            highlightWindows = true;
            indicateAudioStreams = true;
            fill = false;
          };
          behavior = {
            grouping = {
              method = "byProgramName";
              clickAction = "showPresentWindowsEffect";
            };
            minimizeActiveTaskOnClick = true;
            middleClickAction = "newInstance";
            wheel = {
              switchBetweenTasks = true;
              ignoreMinimizedTasks = true;
            };
          };
        };
      }
      {
        name = "org.kde.plasma.folder";
        config.General.url = "file://${config.home.homeDirectory}/Downloads";
      }
      "org.kde.plasma.trash"
    ];
  };
in {
  xdg.desktopEntries.kwin-overview = {
    name = "Overview";
    comment = "Toggle Overview";
    icon = "dialog-layers";
    exec = "${pkgs.systemd}/bin/busctl --user call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s Overview";
    startupNotify = false;
    noDisplay = true;
  };

  programs.plasma = {
    enable = true;
    immutableByDefault = false;

    session.sessionRestore.restoreOpenApplicationsOnLogin = "onLastLogout";

    workspace = {
      clickItemTo = "select";
      # NOTE: deliberately no `lookAndFeel`. plasma-manager applies it with
      # `plasma-apply-lookandfeel` from an XDG-autostart script that runs *after*
      # plasmashell has started, which clobbers the config home-manager just wrote
      # (it empties plasmarc and strips kwinrc's [org.kde.kdecoration2]), leaving
      # one broken session until the next login. Every key Vivid-Dark-Global-6 set
      # is overridden below anyway, so it only ever cost us a session.
      cursor.theme = "Sweet-cursors";
      iconTheme = "Slot-Dark-Icons";
      wallpaper = wallpaper;
    };

    # Primary screen only: N screens = N× the glassy repaint cost, and the
    # externals come and go anyway.
    desktop.widgets = map (w: w // {screen = 0;}) desktopWidgets;
    # addWidget() positions drift on spawn (see pinWidgetsJs) — pin them, and
    # let plasma-manager restart plasmashell once all scripts have run.
    startup.desktopScript.set_desktop_widgets.postCommands = ''
      sleep 2
      ${pinWidgetsWrite}
    '';
    startup.desktopScript.set_desktop_widgets.restartServices = ["plasma-plasmashell"];
    startup.desktopScript.set_desktop_widgets.preCommands = lib.mkIf cfg.glassySystemMonitor.enable ''
      qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
        for (const desktop of desktops()) {
          for (const widget of desktop.widgets()) {
            if (widget.type === "org.muddyblack.glassySystemMonitor") widget.remove();
          }
        }
      '
      sleep 2
    '';

    # Hyprland-style: 3 always-present virtual desktops (Meta+1..3).
    kwin.virtualDesktops = {
      number = 3;
      rows = 1;
    };

    panels = [
      (makeTopPanel "all")
      (makeBottomPanel "all")
    ];

    # PowerDevil drives power-profiles-daemon over DBus, so this is what
    # actually picks /sys/firmware/acpi/platform_profile (the EC fan curve) on
    # top of the CPU governor/EPP. Selecting it here means the choice survives
    # reboots instead of depending on clicking the battery applet.
    #
    # AC defaults to "balanced" -- performance is a manual, user-driven choice
    # (e.g. via the battery applet), not something plugging in should force.
    powerdevil = {
      AC.powerProfile = "balanced";
      battery.powerProfile = "balanced";
      lowBattery.powerProfile = "powerSaving";
    };

    shortcuts = {
      ksmserver."Lock Session" = ["Meta+L" "Screensaver"];
      ksmserver."Log Out" = "Ctrl+Alt+Del";
      kwin = {
        "Walk Through Windows" = "Alt+Tab";
        "Walk Through Windows (Reverse)" = "Alt+Shift+Tab";
        "Window Close" = ["Meta+Q" "Alt+F4"];
        "Window Maximize" = "Meta+PgUp";
        "Window Minimize" = "Meta+PgDown";
        # Hyprland-style fullscreen toggle: covers the panels, unlike Maximize.
        "Window Fullscreen" = "Meta+F";
        "Window On All Desktops" = "Meta+Alt+P";
        "Window Quick Tile Left" = "Meta+Left";
        "Window Quick Tile Right" = "Meta+Right";
        "Window Quick Tile Top" = "Meta+Up";
        "Window Quick Tile Bottom" = "Meta+Down";
        "Show Desktop" = "Meta+D";
        "Overview" = "Meta+W";
        "Toggle Night Color" = ["Meta+Shift+N"];
        "Cube" = "Meta+C";

        # Hyprland-style desktop switching: Meta+1..3.
        "Switch to Desktop 1" = "Meta+1";
        "Switch to Desktop 2" = "Meta+2";
        "Switch to Desktop 3" = "Meta+3";

        # KWin-script actions: the scripts (move-follow, toggle-bottom-panel)
        # register the callbacks, but their own registerShortcut() key requests
        # are NOT reliably grabbed under plasma-manager. Declare the bindings
        # here so plasma-manager owns them — same path as every working shortcut.
        #
        # These are still pressed as Meta+Shift+<digit>. They must be *written*
        # as the produced character, because KWin drops Shift from the modifier
        # mask when xkb reports it as "consumed" producing the keysym
        # (Xkb::modifiersRelevantForGlobalShortcuts). Meta+Shift+1 therefore
        # arrives as Meta + Key_Exclam, and a literal "Meta+Shift+1" entry can
        # never match. Meta+Shift+<letter> is unaffected (Shift is not consumed
        # there), which is why Meta+Shift+S works but Meta+Shift+1 did not.
        #
        # Which characters those are depends on the layout — German gives
        # ! " § $ % , US gives ! @ # $ % — so they come from shiftedDigits
        # above, keyed by the system-wide keyboardLayout option.
        "MoveFollowDesktop1" = "Meta+${builtins.elemAt shiftedDigits 0}";
        "MoveFollowDesktop2" = "Meta+${builtins.elemAt shiftedDigits 1}";
        "MoveFollowDesktop3" = "Meta+${builtins.elemAt shiftedDigits 2}";
        "ToggleBottomPanel" = "Meta+B";
      };
      # Disable default Activities shortcut to free up Meta+Q
      plasmashell."manage activities" = "none";
      plasmashell."next activity" = "Meta+Alt+A";
      plasmashell."previous activity" = "Meta+Alt+Shift+A";
      plasmashell."activate application launcher" = "none";
      plasmashell."activate task manager entry 1" = "none";
      plasmashell."activate task manager entry 2" = "none";
      plasmashell."activate task manager entry 3" = "none";
      plasmashell."activate task manager entry 4" = "none";
      plasmashell."activate task manager entry 5" = "none";
      plasmashell."activate task manager entry 6" = "none";
      plasmashell."activate task manager entry 7" = "none";
      plasmashell."activate task manager entry 8" = "none";
      plasmashell."activate task manager entry 9" = "none";
      plasmashell."activate task manager entry 10" = "none";
      # Vicinae: Meta+Space, the "Search" key, AND a bare Meta tap. The lone
      # "Meta" is a real modifier-only global shortcut — since Plasma 6.1 these
      # live in kglobalaccel/kglobalshortcutsrc (the old kwinrc
      # [ModifierOnlyShortcuts] block is ignored). Tapping Meta alone toggles
      # Vicinae; Meta+<key> combos are unaffected. Log out/in to (re)arm.
      "services/org.kde.krunner.desktop"._launch = "none";
      "services/vicinae-toggle.desktop"._launch = ["Meta+Space" "Search" "Meta"];
      "services/software-library.desktop"._launch = "Meta+A";
      "services/clipboard-history.desktop"._launch = "Meta+Shift+V";
      # "services/clipboard-history-copyq.desktop"._launch = "Meta+Ctrl+V";
      "services/dictation-toggle.desktop"._launch = "Meta+Ctrl+X";
      "services/sleep-inhibit.desktop"._launch = "Meta+Ctrl+Z";
      "services/capture-menu.desktop"._launch = "Meta+Ctrl+C";
      "services/capture-ocr.desktop"._launch = "Meta+Shift+T";
      "services/capture-qr.desktop"._launch = "Meta+Shift+Q";
      "services/desktop-shortcuts.desktop"._launch = "Meta+H";
      "services/org.kde.systemmonitor.desktop"._launch = "none";
      "caelestia-monitor.desktop"."_launch" = "Ctrl+Shift+Esc";
      "dolphin-open-vscode.desktop"."_launch" = "Ctrl+Alt+V";
      "dolphin-open-antigravity.desktop"."_launch" = "Ctrl+Alt+G";
      "dolphin-open-terminal.desktop"."_launch" = "Ctrl+Alt+T";
      "services/org.kde.konsole.desktop"._launch = "Ctrl+Alt+A";
      "services/systemsettings.desktop"._launch = ["Tools" "Meta+I"];
      "services/kcm_kscreen.desktop"._launch = "Meta+P";
      "services/com.github.finefindus.eyedropper.desktop"._launch = "Meta+Shift+C";
      "com.github.finefindus.eyedropper".EyedropperColorPick = "none";
      "org.kde.spectacle.desktop" = {
        ActiveWindowScreenShot = "Meta+Print";
        RectangularRegionScreenShot = "Meta+Shift+S";
        RecordRegion = "Meta+Shift+R";
        FullScreenScreenShot = "Print";
        WindowUnderCursorScreenShot = "none";
        CurrentMonitorScreenShot = "none";
        _launch = "none";
      };
      "org.kde.plasma.emojier.desktop"._launch = "Meta+.";
      kmix = {
        mute = "Volume Mute";
        decrease_volume = "Volume Down";
        increase_volume = "Volume Up";
      };
      mediacontrol = {
        nextmedia = "Media Next";
        previousmedia = "Media Previous";
        playpausemedia = "Media Play";
      };
    };

    configFile = {
      # Keyboard layout. services.xserver.xkb only feeds systemd-localed — the
      # greeter and XWayland. A Plasma session reads kxkbrc, and with no
      # LayoutList of its own KWin falls back to "us" regardless — which is why every
      # Plasma session came up US while console and Hyprland used keyboardLayout.
      kxkbrc.Layout.Use = true;
      kxkbrc.Layout.LayoutList = osConfig.keyboardLayout;
      kxkbrc.Layout.VariantList = "";
      kxkbrc.Layout.DisplayNames = "";

      krunnerrc.General.FreeFloating = true;
      krunnerrc.General.historyBehavior = "ImmediateCompletion";

      # Lock screen wallpaper
      kscreenlockerrc."Greeter/Wallpaper/org.kde.image/General".Image = "${config.home.homeDirectory}/.local/share/wallpapers/lockscreen.png";
      kscreenlockerrc."Greeter/Wallpaper/org.kde.image/General".PreviewImage = "${config.home.homeDirectory}/.local/share/wallpapers/lockscreen.png";
      kscreenlockerrc.Daemon.Timeout = 10;

      kwinrc.Wayland.InputMethod = "";

      ksplashrc.KSplash.Theme = "Illusion";
      plasmarc.Theme.name = "Iridescent-round";

      # Window decorations (Utterly Round)
      kwinrc."org.kde.kdecoration2".theme = "__aurorae__svg__Utterly-Round-Dark";
      kwinrc."org.kde.kdecoration2".library = "org.kde.kwin.aurorae";

      # Compositor — OpenGL, low latency, smooth
      kwinrc.Compositing.Backend = "OpenGL";
      kwinrc.Compositing.GLCore = true;
      kwinrc.Compositing.LatencyPolicy = "Low";
      kwinrc.Compositing.MaxFPS = 144;
      kwinrc.Compositing.RefreshRate = 0;
      kwinrc.Compositing.HiddenPreviews = 5;
      kwinrc.Compositing.WindowsBlockCompositing = false;

      # Blur & transparency
      kwinrc."Effect-blur".BlurStrength = 8;
      kwinrc."Effect-blur".NoiseStrength = 0;
      kwinrc."Effect-contrast".contrast = 20;
      kwinrc."Effect-contrast".intensity = 150;
      kwinrc."Effect-contrast".saturation = 100;

      kwinrc.Plugins.blurEnabled = true;
      kwinrc.Plugins.contrastEnabled = true;
      kwinrc.Plugins.dimscreenEnabled = false;
      kwinrc.Plugins.slidebackEnabled = false;
      kwinrc.Plugins.wobblywindowsEnabled = false;

      # Desktop Cube (kdeplasma-addons): toggled with Meta+C, arranges the
      # virtual desktops on the faces of a 3D cube. Manual overlay, not an
      # automatic replacement for the Meta+1..3 instant desktop switching.
      kwinrc.Plugins.cubeEnabled = true;

      # Night Color
      kwinrc.NightColor.Active = false;
      kwinrc.NightColor.Mode = 0;
      kwinrc.NightColor.NightTemperature = 3500;
      kwinrc.NightColor.DayTemperature = 6500;

      # Virtual desktop count/rows are managed by kwin.virtualDesktops above.

      # Enable the custom "move window to desktop N and follow" KWin script.
      kwinrc.Plugins."move-followEnabled" = true;
      kwinrc.Plugins."toggle-bottom-panelEnabled" = true;
      # NOTE: kwinrc [ModifierOnlyShortcuts] has been dead since Plasma 6.1.
      # The bare-Meta tap is bound via the vicinae-toggle "_launch" shortcut above.

      # Global settings
      kdeglobals.General.BrowserApplication = "zen.desktop";
      kdeglobals.General.TerminalApplication = "ghostty";
      kdeglobals.General.TerminalService = "com.mitchellh.ghostty.desktop";
      kdeglobals.General.soundTheme = "ocean";
      kdeglobals.General.ColorScheme = "BreezeDark";
      kdeglobals.KDE.AnimationDurationFactor = 0.5;
      kdeglobals.KDE.widgetStyle = "kvantum";

      baloofilerc."Basic Settings".Indexing-Enabled = false;
      plasmanotifyrc.Notifications.PopupPosition = "TopRight";

      # Locale
      plasma-localerc.Formats.LANG = "en_US.UTF-8";
      plasma-localerc.Formats.LC_TIME = "de_DE.UTF-8";
      plasma-localerc.Translations.LANGUAGE = "en_US";

      # Dolphin
      dolphinrc.General.ShowMenuBar = false;
      dolphinrc.General.ShowStatusBar = false;
      dolphinrc.General.ShowToolTips = false;
      dolphinrc.General.ShowHiddenFiles = true;
      # Double-click on zip/tar/etc. browses inside it in Dolphin instead of launching another app.
      dolphinrc.General.BrowseThroughArchives = true;
      dolphinrc.General.ShowFullPathInTitlebar = true;
      dolphinrc.General.ShowFullPath = true;
      dolphinrc.General.ViewPropsTimestamp = "2024,10,10,17,38,2.483";
      dolphinrc.KMainWindow."MenuBar" = "Disabled";
      dolphinrc.KMainWindow."ToolBars" = "Disabled";
      dolphinrc.KMainWindow."StatusBar" = "Disabled";
      dolphinrc."KFileDialog Settings"."Places Icons Auto-resize" = false;
      dolphinrc."KFileDialog Settings"."Places Icons Static Size" = 22;

      dolphinrc.PlacesPanel.IconSize = 22;

      dolphinrc.ContextMenu.ContextMenuTerminal = false;
      # "Copy Location" (full path of selection/current folder) without the context menu.
      kdeglobals.Shortcuts.edit_copy_location = "Ctrl+Shift+C";

      "plasmashellrc".Tmux."date-format" = "ddd. d MMM.";

      "plasma-org.kde.plasma.mediacontroller".General.showStopButton = true;
      "plasma-org.kde.plasma.mediacontroller".General.commandsInPanel = true;
      "plasma-org.kde.plasma.mediacontroller".General.useAlbumArtAsIcon = true;

      spectaclerc.General.clipboardGroup = "PostScreenshotCopyImage";
      spectaclerc.General.autoSaveImage = false;
      spectaclerc.General.copySaveLocationToClipboard = false;
      spectaclerc.General.useLastVisitedDirectory = true;
      spectaclerc.General.compressionQuality = 95;
      spectaclerc.General.copyImageToClipboard = true;
      spectaclerc.General.closeAfterOcr = true;
      spectaclerc.General.ocrLanguages = "eng,deu";
      spectaclerc.GuiConfig.captureMode = 1;
      spectaclerc.ImageSave.imageCompressionQuality = 95;
      spectaclerc.ImageSave.translatedScreenshotsFolder = "Screenshots";

      klipperrc.General.SyncClipboards = false;
      kcminputrc.Mouse.InvertScroll = false;

      # Hyprland-style Super+drag-anywhere-to-move window
      # Super + Left Click  = Move window
      # Super + Middle Click = Resize window
      # Super + Right Click  = Toggle raise/lower
      kwinrc.MouseBindings.CommandAllKey = "Meta";
      kwinrc.MouseBindings.CommandAll1 = "Move";
      kwinrc.MouseBindings.CommandAll2 = "Toggle raise and lower";
      kwinrc.MouseBindings.CommandAll3 = "Resize";

      # Touchpad
      touchpadrc.Libinput.NaturalScrolling = true;
      touchpadrc.Libinput.ClickMethod = 2; # 1 = Areas, 2 = Clickfinger
      touchpadrc.Libinput.TapToClick = true;
    };
  };

  # Keep PowerDevil away from DDC/CI. Its libddcutil watcher holds the external
  # monitors' /dev/i2c-N open. When a DP-MST (dock) monitor drops out, e.g. the
  # monitor going to standby after resume, the kernel's MST worker blocks
  # forever in i2c_del_adapter() waiting on that open handle. That deadlocks
  # i915 modesetting: screen frozen, VT switch dead, hard reset needed (boot of
  # 2026-11-21: "kworker blocked ... drm_dp_mst_up_req_work -> i2c_del_adapter").
  # Cost: no external-monitor brightness slider in Plasma. The `agon-fix` ddcutil
  # function in functions.nix still works because it opens the bus only briefly.
  xdg.configFile."systemd/user/plasma-powerdevil.service.d/no-ddcutil.conf".text = ''
    [Service]
    Environment=POWERDEVIL_NO_DDCUTIL=1
  '';

  xdg.dataFile."kio/servicemenus/com.mitchellh.ghostty.desktop".text = ''
    [Desktop Entry]
    Type=Service
    ServiceTypes=KonqPopupMenu/Plugin
    MimeType=inode/directory;
    Actions=openInGhostty;openWithVSCode;openWithAntigravity;openWithZed;
    X-KDE-Priority=TopLevel

    [Desktop Action openInGhostty]
    Name=Open Ghostty Here
    Icon=com.mitchellh.ghostty
    Exec=ghostty --working-directory=%f

    [Desktop Action openWithVSCode]
    Name=Open with VS Code
    Icon=vscode
    Exec=code %f

    [Desktop Action openWithAntigravity]
    Name=Open with Antigravity
    Icon=antigravity
    Exec=antigravity %f

    [Desktop Action openWithZed]
    Name=Open with Zed
    Icon=zed
    Exec=zeditor %f
  '';

  # Hyprland-style "move active window to desktop N and follow it".
  # Bound to Meta+Shift+1..9 and Meta+Shift+0 (= desktop 10).
  # Enabled via kwinrc.Plugins."move-followEnabled" above.
  xdg.dataFile."kwin/scripts/move-follow/metadata.json".text = builtins.toJSON {
    KPlugin = {
      Id = "move-follow";
      Name = "Move Window to Desktop and Follow";
      Description = "Meta+Shift+N moves the active window to desktop N and follows it.";
      Version = "1.0";
      EnabledByDefault = true;
    };
    KPackageStructure = "KWin/Script";
    "X-Plasma-API" = "javascript";
    "X-Plasma-MainScript" = "code/main.js";
  };

  xdg.dataFile."kwin/scripts/move-follow/contents/code/main.js".text = ''
    // Pressed as Meta+Shift+<digit>, but written as the produced character:
    // KWin drops the consumed Shift, so Meta+Shift+1 arrives as Meta+"!".
    // German number row ("de" layout) — see the kwin shortcuts block in
    // plasma-settings.nix for the full explanation. Keep both in sync.
    var followSymbols = ["!", "\"", "§"];
    function registerForDesktop(n) {
      var key = followSymbols[n - 1];
      registerShortcut(
        "MoveFollowDesktop" + n,
        "Move Window to Desktop " + n + " and Follow",
        "Meta+" + key,
        function () {
          print("MoveFollowDesktop callback triggered for desktop " + n);
          var w = workspace.activeWindow;
          if (!w) {
            print("MoveFollowDesktop: No active window");
            return;
          }
          var desks = workspace.desktops;
          if (n > desks.length) {
            print("MoveFollowDesktop: n " + n + " is greater than desktops count " + desks.length);
            return;
          }
          var target = desks[n - 1];
          print("MoveFollowDesktop: Moving window to desktop " + n);
          w.desktops = [target];
          workspace.currentDesktop = target;
          print("MoveFollowDesktop: Finished");
        }
      );
    }
    for (var i = 1; i <= 3; i++) {
      registerForDesktop(i);
    }
  '';

  xdg.dataFile."kwin/scripts/toggle-bottom-panel/metadata.json".text = builtins.toJSON {
    KPlugin = {
      Id = "toggle-bottom-panel";
      Name = "Toggle Bottom Panel";
      Description = "Toggles the bottom Plasma panel.";
      Version = "1.0";
      EnabledByDefault = true;
    };
    KPackageStructure = "KWin/Script";
    "X-Plasma-API" = "javascript";
    "X-Plasma-MainScript" = "code/main.js";
  };

  xdg.dataFile."kwin/scripts/toggle-bottom-panel/contents/code/main.js".text = ''
    var toggleBottomPanelScript =
      "panels().forEach(function(panel) {" +
      "  if (panel.location === 'bottom') {" +
      "    panel.hiding = (panel.hiding === 'dodgewindows') ? 'autohide' : 'dodgewindows';" +
      "  }" +
      "});";

    registerShortcut(
      "ToggleBottomPanel",
      "Toggle Bottom Panel",
      "Meta+B",
      function () {
        callDBus(
          "org.kde.plasmashell",
          "/PlasmaShell",
          "org.kde.PlasmaShell",
          "evaluateScript",
          toggleBottomPanelScript
        );
      }
    );
  '';

  # Dock/undock (DRM hotplug) re-shuffles panels and Plasma saves the shoved
  # widget layout. After hotplugs settle, re-pin; restarts plasmashell only if
  # something actually moved. Also checks once at session start.
  systemd.user.services.plasma-widget-pin = {
    Unit = {
      Description = "Keep Plasma desktop widgets at their Nix-declared geometry";
      After = ["plasma-plasmashell.service"];
      PartOf = ["plasma-workspace.target"];
      X-Restart-Triggers = ["${pinWidgetsJs}"];
    };
    Service = {
      ExecStart = toString (pkgs.writeShellScript "plasma-widget-pin-watch" ''
        sleep 15
        ${pinWidgets}
        pending=0
        ${pkgs.systemd}/bin/udevadm monitor --udev --subsystem-match=drm | while :; do
          if IFS= read -r -t 6 line; then
            case "$line" in *change*|*add*|*remove*) pending=1 ;; esac
          elif [ $? -le 128 ]; then
            exit 1 # udevadm died; let systemd restart us
          elif [ "$pending" = 1 ]; then
            pending=0
            sleep 4 # panels re-home after outputs settle
            ${pinWidgets}
          fi
        done
      '');
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = ["plasma-workspace.target"];
  };

  # Heavy: full containment rebuild. Run MANUALLY after deploy.sh when widget
  # positions drift. Backs up appletsrc, restarts plasmashell, re-applies layout.
  # Usage: systemctl --user start plasma-layout-rebuild
  systemd.user.services.plasma-layout-rebuild = {
    Unit = {
      Description = "Rebuild Plasma desktop layout from plasma-manager config";
    };
    Service = {
      Type = "oneshot";
      ExecStart = toString (pkgs.writeShellScript "plasma-layout-rebuild" ''
        set -u
        cfg=${config.home.homeDirectory}/.config
        cache=${config.home.homeDirectory}/.cache/plasmashell
        pm=${config.home.homeDirectory}/.local/share/plasma-manager
        ts=$(${pkgs.coreutils}/bin/date +%Y%m%d-%H%M%S)
        backup=$cfg/plasma-backup-$ts
        ${pkgs.coreutils}/bin/mkdir -p "$backup"

        # Back up files we're about to wipe
        for f in plasma-org.kde.plasma.desktop-appletsrc plasmashellrc; do
          [ -f "$cfg/$f" ] && ${pkgs.coreutils}/bin/cp "$cfg/$f" "$backup/$f" || true
        done
        echo "layout rebuild: backup at $backup"

        # Clear plasma-manager idempotency markers so scripts re-run
        rm -f "$pm/last_run_desktop_script_panels"
        rm -f "$pm/last_run_desktop_script_set_desktop_widgets"
        rm -f "$pm/last_run_desktop_script_wallpaper_picture"

        # Stop plasmashell via its own service (clean) then wait
        ${pkgs.systemd}/bin/systemctl --user stop plasma-plasmashell.service || true
        ${pkgs.procps}/bin/pkill -x plasmashell || true
        for i in $(seq 1 30); do
          ${pkgs.procps}/bin/pgrep -x plasmashell >/dev/null || break
          sleep 0.1
        done

        # Wipe cached containment state
        rm -f "$cfg/plasma-org.kde.plasma.desktop-appletsrc"
        rm -f "$cfg/plasmashellrc"
        rm -rf "$cache"

        # Bring plasmashell back via its service (survives this unit exiting)
        ${pkgs.systemd}/bin/systemctl --user start plasma-plasmashell.service || \
          ${pkgs.systemd}/bin/systemd-run --user --scope ${pkgs.kdePackages.plasma-workspace}/bin/plasmashell &

        # Wait for plasmashell DBus to be ready
        for i in $(seq 1 100); do
          ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell / >/dev/null 2>&1 && break
          sleep 0.1
        done

        # Re-apply plasma-manager layout against the fresh shell
        ${pkgs.bash}/bin/bash "$pm/run_all.sh" || {
          echo "run_all.sh failed; restoring backup" >&2
          ${pkgs.coreutils}/bin/cp -f "$backup/plasma-org.kde.plasma.desktop-appletsrc" "$cfg/" 2>/dev/null || true
          ${pkgs.coreutils}/bin/cp -f "$backup/plasmashellrc" "$cfg/" 2>/dev/null || true
          ${pkgs.procps}/bin/pkill -x plasmashell || true
          ${pkgs.systemd}/bin/systemctl --user start plasma-plasmashell.service || true
          exit 1
        }
        echo "layout rebuild: ok"
      '');
    };
  };
}
