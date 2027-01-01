{
  pkgs,
  lib,
  config,
  ...
}:
lib.mkIf config.features.desktops.hyprland.enable {
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    withUWSM = true;
  };

  xdg.portal = {
    extraPortals = [
      pkgs.xdg-desktop-portal-hyprland
      pkgs.kdePackages.xdg-desktop-portal-kde
    ];
    config.hyprland.default = ["kde" "hyprland" "gtk"];
    config.hyprland."org.freedesktop.impl.portal.ScreenCast" = ["hyprland"];
  };

  security.pam.services.hyprlock = {};

  environment.systemPackages = with pkgs; [
    hyprpicker
    hyprshot
    satty
    hyprlock
    hypridle
    wl-clipboard
    grim
    slurp
    brightnessctl
    playerctl
    pavucontrol
    libnotify
    networkmanagerapplet
    # Hyprland's own polkit agent, replacing polkit_gnome: Qt/Wayland-native,
    # so authentication dialogs match the rest of the session instead of
    # rendering as an unthemed GTK window. Started from exec-once in
    # modules/home-manager/hyprland.nix.
    hyprpolkitagent
  ];

  # Plasma brings its own store when the shared keyring is off.
  services.gnome.gnome-keyring.enable =
    lib.mkIf ((config.features.keyring.enable or false) || !config.features.desktops.plasma.enable) true;
}
