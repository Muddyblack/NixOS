{
  lib,
  python3Packages,
  runCommandLocal,
  writeText,
}: let
  svg = body: ''<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">${body}</svg>'';
  line = body: svg ''<g fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${body}</g>'';
  path = d: ''<path d="${d}"/>'';
  slash = path "M4 4l16 16";

  speaker = path "M4 10v4h4l5 4V6l-5 4z";
  wifiDot = path "M10 17a3 3 0 0 1 4 0";
  wifiMid = path "M6.5 13a8 8 0 0 1 11 0";
  wifiTop = path "M3 9a13 13 0 0 1 18 0";
  faint = body: ''<g opacity=".35">${body}</g>'';
  bluetooth = path "M7 7.5l10 9-5 4.500v-18l5 4.500-10 9";
  bell = path "M6 16V11a6 6 0 0 1 12 0v5l1.500 2h-15zM10 21h4";
  mic = ''<rect x="9" y="3" width="6" height="11" rx="3"/>'' + path "M5.500 11.500a6.500 6.500 0 0 0 13 0M12 18v3";
  sun = ''<circle cx="12" cy="12" r="4"/>'' + path "M12 3v1.500M12 19.500V21M3 12h1.500M19.500 12H21M5.600 5.600l1.100 1.100M17.300 17.300l1.100 1.100M5.600 18.400l1.100-1.100M17.300 6.700l1.100-1.100";

  battery = level: extra:
    line (''<rect x="2.500" y="7.500" width="16.500" height="9" rx="2.500"/>''
      + path "M22 11v2"
      + lib.optionalString (level > 0) ''<rect x="5" y="10" width="${toString (level * 11.5 / 100.0)}" height="4" rx=".8" fill="#fff" stroke="none"/>''
      + extra);
  bolt = path "M11.500 3l-2 3.200h3l-2 3.200";
  limit = path "M15.500 4v2";

  windowButton = glyph: svg ''<path fill="#fff" fill-rule="evenodd" d="M12 1.500a10.500 10.500 0 1 0 0 21a10.500 10.500 0 1 0 0-21z${glyph}"/>'';

  symbolic =
    {
      audio-volume-muted = line (speaker + path "M17 10l4 4M21 10l-4 4");
      audio-volume-low = line speaker;
      audio-volume-medium = line (speaker + path "M17 9a4 4 0 0 1 0 6");
      audio-volume-high = line (speaker + path "M17 9a4 4 0 0 1 0 6M19.500 6.500a8 8 0 0 1 0 11");
      audio-volume-overamplified = line (speaker + path "M17 9a4 4 0 0 1 0 6M19.500 6.500a8 8 0 0 1 0 11");
      microphone-sensitivity-muted = line (mic + slash);
      microphone-sensitivity-low = line mic;
      microphone-sensitivity-medium = line mic;
      microphone-sensitivity-high = line mic;
      network-wireless = line (wifiTop + wifiMid + wifiDot);
      network-wireless-signal-excellent = line (wifiTop + wifiMid + wifiDot);
      network-wireless-signal-good = line (wifiTop + wifiMid + wifiDot);
      network-wireless-signal-ok = line (faint wifiTop + wifiMid + wifiDot);
      network-wireless-signal-weak = line (faint (wifiTop + wifiMid) + wifiDot);
      network-wireless-acquiring = line (faint (wifiTop + wifiMid) + wifiDot);
      network-wireless-disconnected = line (wifiTop + wifiMid + wifiDot + slash);
      network-wireless-error = line (wifiTop + wifiMid + wifiDot + slash);
      network-wired = line (''<rect x="9" y="3.500" width="6" height="5" rx="1.200"/><rect x="3" y="15.500" width="6" height="5" rx="1.200"/><rect x="15" y="15.500" width="6" height="5" rx="1.200"/>'' + path "M12 8.500V12M6 15.500V12h12v3.500");
      network-wired-disconnected = line (''<rect x="9" y="3.500" width="6" height="5" rx="1.200"/><rect x="3" y="15.500" width="6" height="5" rx="1.200"/><rect x="15" y="15.500" width="6" height="5" rx="1.200"/>'' + slash);
      bluetooth = line bluetooth;
      cosmic-applet-bluetooth-active = line bluetooth;
      cosmic-applet-bluetooth-disabled = line (faint bluetooth + slash);
      cosmic-applet-notification = line bell;
      cosmic-applet-notification-new = line (bell + ''<circle cx="18" cy="6" r="2.800" fill="#fff" stroke="none"/>'');
      cosmic-applet-notification-disabled = line (bell + slash);
      cosmic-applet-battery-display-brightness-off = line (faint sun);
      cosmic-applet-battery-display-brightness-low = line sun;
      cosmic-applet-battery-display-brightness-medium = line sun;
      cosmic-applet-battery-display-brightness-high = line sun;
      display-brightness = line sun;
      system-shutdown = line (path "M12 4v8M7 7a7 7 0 1 0 10 0");
      system-reboot = line (path "M19 12a7 7 0 1 1-2.200-5.100M17.500 3v4.200h-4.200");
      system-suspend = line (path "M19.500 14.500A8 8 0 1 1 9.500 4.500a6.500 6.500 0 0 0 10 10z");
      system-log-out = line (path "M14 4H6v16h8M10 12h10M16.500 8.500L20 12l-3.500 3.500");
      system-lock-screen = line (''<rect x="5" y="11" width="14" height="9" rx="2"/>'' + path "M8 11V8a4 4 0 0 1 8 0v3");
      window-minimize = windowButton "M7.500 10.800h9a1.200 1.200 0 0 1 0 2.400h-9a1.200 1.200 0 0 1 0-2.400z";
      window-maximize = windowButton "M10.400 7H17v6.600zM7 10.400V17h6.600z";
      window-restore = windowButton "M13 5v6h6zM5 13h6v6z";
      window-close = windowButton "M12 10.300l2.650-2.650 1.700 1.700L13.700 12l2.650 2.650-1.700 1.700L12 13.700l-2.650 2.650-1.700-1.700L10.300 12 7.650 9.350l1.700-1.700z";
    }
    // lib.listToAttrs (lib.concatMap (level: [
      (lib.nameValuePair "cosmic-applet-battery-level-${toString level}" (battery level ""))
      (lib.nameValuePair "cosmic-applet-battery-level-${toString level}-charging" (battery level bolt))
      (lib.nameValuePair "cosmic-applet-battery-level-${toString level}-limited" (battery level limit))
      (lib.nameValuePair "cosmic-applet-battery-level-${toString level}-limited-charging" (battery level (bolt + limit)))
    ]) [0 5 10 20 35 50 65 80 90 100]);

  apps = {
    "com.system76.CosmicPanelWorkspacesButton" = line ''<rect x="3" y="4" width="8" height="16" rx="2"/><rect x="14" y="4" width="7" height="7" rx="2"/><rect x="14" y="14" width="7" height="6" rx="2"/>'';
  };

  index = writeText "index.theme" ''
    [Icon Theme]
    Name=Dusk-Line
    Comment=Line icons for COSMIC
    Inherits=Cosmic,hicolor,Papirus-Dark
    Directories=scalable/status,scalable/apps

    [scalable/status]
    Context=Status
    Size=24
    MinSize=8
    MaxSize=512
    Type=Scalable

    [scalable/apps]
    Context=Applications
    Size=24
    MinSize=8
    MaxSize=512
    Type=Scalable
  '';
  install = dir: suffix:
    lib.concatStrings (lib.mapAttrsToList (name: text: ''
        cp ${writeText "${name}.svg" text} "$t/${dir}/${name}${suffix}.svg"
      '') (
        if suffix == ""
        then apps
        else symbolic
      ));
in
  runCommandLocal "dusk-line-icon-theme" {nativeBuildInputs = [python3Packages.picosvg];} ''
    t=$out/share/icons/Dusk-Line
    mkdir -p $t/scalable/{status,apps}
    cp ${index} $t/index.theme
    ${install "scalable/status" "-symbolic"}
    # GTK recolours symbolic icons by filling every shape, which turns strokes
    # into blobs: convert them to outlines.
    for icon in $t/scalable/status/*.svg; do
      picosvg "$icon" > outline.svg
      mv outline.svg "$icon"
    done
    ${install "scalable/apps" ""}
  ''
