{
  config,
  lib,
  pkgs,
  ...
}: {
  options.features.keyring.enable = lib.mkEnableOption "gnome-keyring as the one password store for every desktop";

  config = lib.mkIf config.features.keyring.enable (lib.mkMerge [
    {
      services.gnome.gnome-keyring.enable = true;
      security.pam.services.sddm.enableGnomeKeyring = true;

      environment.systemPackages = with pkgs; [
        libsecret
        gnome-keyring
      ];
    }

    # Plasma's wallet daemon otherwise takes org.freedesktop.secrets first, so
    # logins saved in Plasma are missing in the other desktops. With KSecretD
    # off, kwalletd6 stores KDE apps' passwords in gnome-keyring. Old wallets
    # stay in ~/.local/share/kwalletd.
    (lib.mkIf config.features.desktops.plasma.enable {
      security.pam.services.login.kwallet.enable = lib.mkForce false;
      security.pam.services.kde.kwallet.enable = lib.mkForce false;

      environment.etc."xdg/kwalletrc".text = ''
        [KSecretD]
        Enabled=false

        [org.freedesktop.secrets]
        apiEnabled=false
      '';
    })
  ]);
}
