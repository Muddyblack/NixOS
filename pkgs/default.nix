inputs: final: prev: let
  # Own widgets ship their own flake. Take the package from there instead of
  # re-deriving the install phase here: upstream's is where NixOS-specific
  # fixes land (tidesi pins the Python interpreter, without which
  # plasmashell — whose PATH carries no python3 — renders "python3 missing"),
  # and a local copy silently misses them.
  upstreamWidget = input: input.packages.${final.stdenv.hostPlatform.system}.default;
  pulseConfig = final.writeText "offline-asound.conf" ''
    pcm_type.pulse { lib "${final.alsa-plugins}/lib/alsa-lib/libasound_module_pcm_pulse.so" }
    pcm.default { type pulse }
  '';
  sandboxFonts = final.writeText "offline-fonts.conf" ''
    <fontconfig>
      <include>/etc/fonts/fonts.conf</include>
      <dir>/run/appearance/user/fonts</dir>
      <dir>/run/appearance/profile/fonts</dir>
      <dir>/run/appearance/system/fonts</dir>
      <dir>/run/appearance/legacy/fonts</dir>
    </fontconfig>
  '';
  isolatedLauncher = final.writeText "isolated-app.py" ''
    import os
    import pwd
    import stat
    import sys
    from pathlib import Path
    from urllib.parse import unquote, urlsplit

    name, binary, *args = sys.argv[1:]
    home = Path.home()
    work = home / "Documents" / "Offline" / name
    state = home / ".local/share/offline-apps" / name
    for folder in (state, work):
        if folder.resolve() != folder:
            sys.exit(f"Refusing redirected sandbox directory: {folder}")
        folder.mkdir(parents=True, exist_ok=True, mode=0o700)
    flags = [
        "--unshare-all", "--unshare-user", "--disable-userns", "--new-session", "--die-with-parent",
        "--ro-bind", "/nix/store", "/nix/store", "--dev", "/dev", "--proc", "/proc",
        "--tmpfs", "/tmp", "--tmpfs", home,
        "--bind", state, home / ".local/share",
    ]
    env = {"HOME": str(home), "LANG": "C.UTF-8", "PATH": "${final.coreutils}/bin"}
    env.update(XDG_CACHE_HOME="/tmp/cache", XDG_CONFIG_HOME=str(home / ".local/share/config"))
    media = name in ("filmcraft", "soundcraft", "effectcraft", "deckcraft")
    folders = [work]
    if name.endswith("craft"):
        folders = [home / "Documents", home / "Downloads", home / "Pictures"]
        if media:
            folders += [home / "Music", home / "Videos"]
    elif name == "czkawka":
        folders += [home / "Downloads", home / "Pictures", home / "Videos"]
    writable = [path for path in folders if path.is_dir() and path.resolve() == path]
    for path in writable:
        flags += ["--bind", path, path]
    cwd = Path.cwd()
    flags += ["--chdir", cwd if any(cwd.is_relative_to(p) for p in writable) else work]
    craft_gui = name.endswith("craft") and not binary.endswith("-cli")
    if craft_gui or Path(binary).name in ("krokiet", "czkawka_gui", "cedinia"):
        runtime = Path(os.environ["XDG_RUNTIME_DIR"])
        display = os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        socket = runtime / display
        if not socket.is_socket():
            sys.exit("A Wayland session is required")
        env.update(XDG_RUNTIME_DIR=str(runtime), WAYLAND_DISPLAY="wayland-0")
        profile = Path("/etc/profiles/per-user") / pwd.getpwuid(os.getuid()).pw_name / "share"
        shares = {"user": home / ".local/share", "profile": profile,
                  "system": Path("/run/current-system/sw/share"), "legacy": home}
        for key, base in shares.items():
            for item in ("fonts", "themes", "icons"):
                src = base / (("." if key == "legacy" else "") + item)
                if src.is_dir() and (src.resolve() == src or src.resolve().is_relative_to("/nix/store")):
                    flags += ["--ro-bind", src, f"/run/appearance/{key}/{item}"]
        env["XDG_DATA_DIRS"] = ":".join(f"/run/appearance/{key}" for key in shares)
        env["XCURSOR_PATH"] = ":".join(f"/run/appearance/{key}/icons" for key in shares)
        env["FONTCONFIG_FILE"] = "${sandboxFonts}"
        for key in ("GTK_THEME", "XCURSOR_THEME", "XCURSOR_SIZE"):
            if key in os.environ:
                env[key] = os.environ[key]
        flags += ["--perms", "0700", "--tmpfs", runtime, "--ro-bind", socket, runtime / "wayland-0"]
        for path in ["/etc/fonts", "/run/opengl-driver", "/sys/devices", "/sys/class/drm", "/sys/dev/char"]:
            flags += ["--ro-bind-try", path, path]
        flags += ["--dev-bind-try", "/dev/dri", "/dev/dri"]
        if media:
            env["ALSA_CONFIG_PATH"] = "${pulseConfig}"
            pulse = runtime / "pulse/native"
            flags += ["--ro-bind-try", pulse, pulse]

    for index, arg in enumerate(args):
        if arg.startswith("-"):
            continue
        path = Path(unquote(urlsplit(arg).path) if arg.startswith("file://") else arg)
        if not path.is_file():
            continue
        if any(path.absolute().is_relative_to(p) for p in writable):
            args[index] = str(path.absolute())
            continue
        fd = os.open(path, os.O_PATH)
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            sys.exit("Expected a regular file")
        os.set_inheritable(fd, True)
        target = Path("/inputs") / str(index) / path.name
        flags += ["--ro-bind-fd", str(fd), target]
        args[index] = str(target)
    flags += ["--remount-ro", home, "--remount-ro", "/"]
    bwrap = "${final.bubblewrap}/bin/bwrap"
    os.execve(bwrap, [bwrap, *flags, "--", binary, *args], env)
  '';
  zenBase = inputs.zen-browser.packages."${final.stdenv.hostPlatform.system}".default.override {
    waylandSupport = true;
  };

  zenBrowser = final.symlinkJoin {
    name = "zen-browser-clean-env";
    paths = [zenBase];
    nativeBuildInputs = [final.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/zen --unset LD_LIBRARY_PATH
    '';
  };

  protectedPaths = ''
    deny /{home,persist/home}/*/{.gnupg,.aws,.config/{gh,sops}}{,/**} rwklx,
    deny /{home,persist/home}/*/.config/{autostart,systemd/user}{,/**} wl,
    deny /{home,persist/home}/*/.zshrc wl,
    deny /persist/sops-age-keys.txt rwklx,
    deny /run/{secrets,secrets-for-users,secrets.d}{,/**} rwklx,
  '';
  sshPaths = ''
    deny /{home,persist/home}/*/.ssh{,/**} rwklx,
  '';
  configPaths = ''
    deny /{etc/nixos,mnt/projects/nixos-config,{home,persist/home}/*/nixos-config}{,/**} rwklx,
  '';
  appPolicy = name: attachment: rules: {
    state = "enforce";
    profile = ''
      abi <kernel>,
      profile ${name} ${attachment} {
        allow all,
        /** ix,
        ${protectedPaths}
        ${rules}
      }
    '';
  };
in {
  inherit zenBrowser;
  zenPolicy = let
    wrapper = builtins.baseNameOf zenBrowser;
    base = builtins.baseNameOf zenBase;
  in
    appPolicy "zen-protected" "${builtins.storeDir}/{${wrapper}/bin/zen,${base}/{bin/zen,lib/zen-*/zen{,-bin}}}" (sshPaths + configPaths);

  offlinePolicies = {
    apps,
    configTools ? [],
  }: let
    policy = pkg: let
      name = "${final.lib.getName pkg}-offline";
    in
      final.lib.nameValuePair name (appPolicy name "${final.lib.getBin pkg}/bin/*" ''
        deny network inet,
        deny network inet6,
        ${final.lib.optionalString (pkg != final.ssh-to-age) sshPaths}
        ${final.lib.optionalString (!(builtins.elem pkg configTools)) configPaths}
      '');
  in
    final.lib.listToAttrs (map policy (apps ++ configTools));

  isolatedApp = name: pkg:
    final.symlinkJoin {
      name = "${pkg.name}-offline";
      paths = map (output: pkg.${output}) (pkg.meta.outputsToInstall or [pkg.outputName]);
      nativeBuildInputs = [final.makeWrapper];
      postBuild = ''
        rm -r "$out/bin"
        mkdir "$out/bin"
        for bin in ${final.lib.getBin pkg}/bin/*; do
          makeWrapper ${final.python3}/bin/python3 "$out/bin/$(basename "$bin")" \
            --add-flags "-I ${isolatedLauncher} ${name} $bin"
        done
        for service in "$out"/share/dbus-1/services/*.service; do
          [ -f "$service" ] || continue
          source=$(readlink -f "$service")
          rm "$service"
          substitute "$source" "$service" --replace-quiet "${final.lib.getBin pkg}/bin/" "$out/bin/"
        done
      '';
      meta = builtins.removeAttrs pkg.meta ["outputsToInstall"];
    };

  # ═══════════════════════════════════════════════════════════════════════════
  # WIDGETS - KDE Plasma widgets
  # ═══════════════════════════════════════════════════════════════════════════
  kde-modern-clock = final.callPackage ./widgets/modern-clock.nix {};
  modern-clock-hyprland = final.callPackage ./widgets/modern-clock-hyprland {};
  tidesi = upstreamWidget inputs.tidesi;
  # Upstream also exports the Quickshell panel with its tray helper.
  tidesi-hyprland = inputs.tidesi.packages.${final.stdenv.hostPlatform.system}.hyprland;
  tidesi-app = inputs.tidesi.packages.${final.stdenv.hostPlatform.system}.desktop;
  tidesi-cosmic-bin = final.callPackage ./widgets/tidesi-cosmic-bin.nix {};
  advanced-weather-widget = final.callPackage ./widgets/advanced-weather-widget.nix {};
  nixdatifier = upstreamWidget inputs.nixdatifier;
  # Upstream also exports a standalone Hyprland/Quickshell panel package.
  nixdatifier-hyprland = inputs.nixdatifier.packages.${final.stdenv.hostPlatform.system}.hyprland;
  nixdatifier-app = inputs.nixdatifier.packages.${final.stdenv.hostPlatform.system}.nixdatifier;
  glassy-system-monitor = upstreamWidget inputs.glassy-system-monitor;
  tagesschau-widget = upstreamWidget inputs.tagesschau-widget;
  plasma-audio-visualizer = upstreamWidget inputs.plasma-audio-visualizer;
  audio-visualizer-hyprland = final.callPackage ./widgets/audio-visualizer-hyprland.nix {
    audioVisualizerSrc = inputs.plasma-audio-visualizer;
  };
  kde-gitpulse = upstreamWidget inputs.gitpulse;
  gitpulse-hyprland = final.callPackage ./widgets/gitpulse-hyprland.nix {
    gitpulseSrc = inputs.gitpulse;
  };

  # ═══════════════════════════════════════════════════════════════════════════
  # THEMES - Plasma themes, look-and-feel, kvantum
  # ═══════════════════════════════════════════════════════════════════════════
  illusion-splash = final.callPackage ./themes/illusion-splash.nix {};
  iridescent-plasma-style = final.callPackage ./themes/iridescent-plasma-style.nix {};
  sweet-kvantum = final.callPackage ./themes/sweet-kvantum.nix {};
  sweet-theme = final.callPackage ./themes/sweet-theme.nix {};
  utterly-round-plasma-style = final.callPackage ./themes/utterly-round-plasma-style.nix {};
  vivid-plasma-themes = final.callPackage ./themes/vivid-plasma-themes.nix {};

  # ═══════════════════════════════════════════════════════════════════════════
  # ICONS & CURSORS
  # ═══════════════════════════════════════════════════════════════════════════
  colorful-icon-theme = final.callPackage ./icons-cursors/colorful-icon-theme.nix {};
  dusk-line-icon-theme = final.callPackage ./icons-cursors/dusk-line-icon-theme.nix {};
  slot-icon-theme = final.callPackage ./icons-cursors/slot-icon-theme.nix {};
  sweet-cursors = final.callPackage ./icons-cursors/sweet-cursors.nix {};

  # ═══════════════════════════════════════════════════════════════════════════
  # BOOT - Bootloader & login screen themes
  # ═══════════════════════════════════════════════════════════════════════════
  sonomatic-sddm = final.callPackage ./boot/sonomatic-sddm.nix {
    customBackground = ../assets/wallpapers/lockscreen.png;
  };
  whitesur-grub-theme = final.callPackage ./boot/whitesur-grub-theme.nix {
    customBackground = ../assets/boot/grub-background.jpg;
  };
  refind-theme-minimal = final.callPackage ./boot/refind-theme.nix {
    customBackground = ../assets/boot/refind-background.png;
  };

  # ═══════════════════════════════════════════════════════════════════════════
  # APPS - Custom applications
  # ═══════════════════════════════════════════════════════════════════════════
  drwrap = final.callPackage ./drwrap.nix {};
  software-library = final.callPackage ./software-library.nix {};
  whatsapp = final.callPackage ./apps/whatsapp.nix {};
  muxus = inputs.muxus.packages.${final.stdenv.hostPlatform.system}.default;
  firefly-iii-app = final.callPackage ./apps/firefly-iii-app.nix {};
  stirling-pdf-ui = final.callPackage ./apps/stirling-pdf.nix {};
  paperless-ngx-ui = final.callPackage ./apps/paperless.nix {};
  craftApps = final.callPackage ./craft {};
  kdePackages = prev.kdePackages.overrideScope (_: kprev: {spectacle = final.callPackage ./apps/spectacle.nix {inherit (kprev) spectacle;};});

  # ═══════════════════════════════════════════════════════════════════════════
  # AI - Agent CLIs not in nixpkgs, versions from ai/nvfetcher.toml
  # ═══════════════════════════════════════════════════════════════════════════
  auggie = final.callPackage ./ai/auggie.nix {};
  cline = final.callPackage ./ai/cline.nix {};
  droid = final.callPackage ./ai/droid.nix {};
  grok-bot = final.callPackage ./ai/grok-bot.nix {};
  junie = final.callPackage ./ai/junie.nix {};
  kimi-code = final.callPackage ./ai/kimi-code.nix {};
  mimo-code = final.callPackage ./ai/mimo-code.nix {};
  muse = final.callPackage ./ai/muse.nix {};
  openhands-cli = final.callPackage ./ai/openhands-cli.nix {};
}
