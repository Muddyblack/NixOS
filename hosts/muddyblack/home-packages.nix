{pkgs, ...}: {
  # DaVinci Resolve disabled 2026-12-02 (7.7 GiB, poor on Intel iGPU, Kdenlive used instead).
  # Re-enable: uncomment this import plus davinci-resolve/drwrap below.
  # imports = [../../modules/home-manager/resolve.nix];

  # czkawka ships both GUIs; hide the old GTK one so only Krokiet (the new
  # Slint GUI) shows in the launcher. Delete this block to get it back.
  xdg.desktopEntries."com.github.qarmin.czkawka" = {
    name = "Czkawka (old GUI)";
    exec = "czkawka_gui";
    noDisplay = true;
  };

  ai.agents = [
    "claude-code"
    "cline"
    "codex"
    # "cursor-cli"
    # "github-copilot-cli"
    "google-antigravity-cli"
    "grok-build"
    # "grok-bot"
    # "junie"
    "kiro-cli"
    # "mistral-vibe" # vibe-rs test build segfaults rustc
    "opencode"
  ];

  home.packages = with pkgs; [
    # Media & Desktop
    localsend
    kdePackages.kdenlive

    # Wine/compatibility
    # (pkgs.bottles.override {removeWarningPopup = true;}) #sunsetted

    # File sync
    syncthing

    # Monitoring
    vnstat

    # Terminal & CLI (daily use)
    navi
    glow
    htop
    gping
    xh
    tailspin
    lazygit

    # Dev tools
    gh
    glab
    gh-dash
    serie
    gource
    # devenv

    # File management
    czkawka
    metadata-cleaner
    bleachbit
    peazip
    exiftool

    # Communication
    google-chrome
    thunderbird
    muxus

    # Documents
    # onlyoffice-desktopeditors #sunsetted
    obsidian
    portfolio
    firefly-iii-app
    # paperless-ngx-ui # too heavy build time
    craftApps.pdfcraft
    craftApps.photocraft
    craftApps.vectorcraft
    craftApps.filmcraft
    craftApps.lightcraft
    craftApps.effectcraft
    craftApps.wordcraft
    craftApps.deckcraft
    craftApps.gridcraft
    craftApps.soundcraft

    # Networking
    rustscan
    nmap
    aircrack-ng
    tcpdump
    bettercap
    hashcat
    kismet
    speedtest-cli
    whois
    termshark
    bluetui

    # Security
    vulnix
    osv-scanner

    # Containers
    distrobox
    podman-desktop
    podman-compose
    podman-tui
    dive
    lazydocker
    kubectl

    # Backup & monitoring
    luckybackup
    pika-backup
    powertop
    mpv
    playerctl

    # System tools
    lynis
    systemctl-tui
    lazyjournal
    ttyper
    dos2unix

    # Media players & apps
    clock-rs
    termdown
    keepassxc
    veracrypt

    # Audio & music
    # easyeffects
    # calf
    # lsp-plugins
    # zam-plugins
    # deepfilternet
    # rnnoise

    # Media & conversion
    ffmpeg-full
    imagemagick
    upscayl
    curtail
    # davinci-resolve #sunsetted
    # drwrap
    mediainfo

    # Editors & IDEs
    google-antigravity
    google-antigravity-ide
    zed-editor
    (writeShellScriptBin "zed" ''
      exec ${zed-editor}/bin/zeditor "$@"
    '')

    # Recording & streaming
    obs-studio
    audacity
    soundconverter

    # Gaming & Simulation
    ckan
    scrcpy
    android-tools

    # Photography & RAW
    rapidraw

    # Design & creative
    blender
    inkscape
    eyedropper
    # krita
    # lunacy
    # displaycal
    # f3d

    # (gimp-with-plugins.override {
    #   plugins = with gimpPlugins; [
    #     resynthesizer
    #     gmic
    #   ];
    # }) #sunsetted
  ];
}
