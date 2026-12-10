# rEFInd as a themed front menu in front of systemd-boot (bootloader = "refind").
#
# NixOS's own rEFInd module rewrites the whole rEFInd folder on every rebuild
# (wiping the theme) and broke on 26.11. Instead, systemd-boot does the NixOS
# work (kernels, generations, cleanup) and rEFInd is a fixed folder on the ESP,
# like on a normal distro. This hook only refreshes that folder after
# systemd-boot has installed, and keeps rEFInd first in the firmware boot order.
#
# Safety net: `bootctl install` also writes the removable fallback
# /EFI/BOOT/BOOTX64.EFI as systemd-boot, so if the firmware forgets its boot
# entries (BIOS update/reset) the laptop still boots NixOS, just without the
# themed menu until the next rebuild re-adds it.
{
  config,
  lib,
  pkgs,
  ...
}: let
  esp = config.boot.loader.efi.efiSysMountPoint;

  # Everything rEFInd needs, assembled at build time: if a nixpkgs update moves
  # a file, the build fails before anything touches /boot.
  refindEsp = pkgs.runCommand "refind-esp" {} ''
    mkdir -p $out/themes
    cp ${pkgs.refind}/share/refind/refind_x64.efi $out/BOOTX64.EFI
    cp ${./refind.conf} $out/refind.conf
    cp -r ${pkgs.refind-theme-minimal} $out/themes/refind-minimal
    test -f $out/themes/refind-minimal/icons/os_nixos.png
  '';

  installRefind = pkgs.writeShellScript "install-refind" ''
    set -u
    PATH=${lib.makeBinPath [pkgs.coreutils pkgs.gnugrep pkgs.gnused pkgs.util-linux pkgs.rsync pkgs.efibootmgr]}
    warn() { echo "warning: rEFInd: $*" >&2; }

    # The menu is cosmetic, so never fail the rebuild over it: systemd-boot's
    # entries are already in place at this point.
    if ! rsync -rc --delete ${refindEsp}/ "${esp}/EFI/refind/"; then
      warn "could not update ${esp}/EFI/refind (ESP full?); the old menu stays in place"
    fi
    [ -f "${esp}/EFI/systemd/systemd-bootx64.efi" ] \
      || warn "${esp}/EFI/systemd/systemd-bootx64.efi is missing; the NixOS icon will not boot"

    ${lib.optionalString config.boot.loader.efi.canTouchEfiVariables ''
      [ -d /sys/firmware/efi/efivars ] || exit 0
      out=$(efibootmgr 2>/dev/null) || { warn "efibootmgr failed; boot order left alone"; exit 0; }
      num=$(printf '%s\n' "$out" | sed -nE 's/^Boot([0-9A-Fa-f]{4})\*? rEFInd([[:space:]].*)?$/\1/p' | head -n1)

      if [ -z "$num" ]; then
        # Fresh install: create the entry (efibootmgr -c puts it first).
        part=$(findmnt -no SOURCE "${esp}")
        disk=/dev/$(lsblk -no PKNAME "$part")
        partnum=$(cat "/sys/class/block/$(basename "$part")/partition")
        efibootmgr -q -c -d "$disk" -p "$partnum" -l '\EFI\refind\BOOTX64.EFI' -L rEFInd \
          || warn "could not create the rEFInd boot entry"
      else
        # bootctl may have moved "Linux Boot Manager" first; put rEFInd back.
        # Only writes NVRAM when the order is actually wrong.
        order=$(printf '%s\n' "$out" | sed -nE 's/^BootOrder: //p')
        if [ "''${order%%,*}" != "$num" ]; then
          rest=$(printf '%s\n' "$order" | tr ',' '\n' | grep -vix "$num" | paste -sd, -)
          efibootmgr -q -o "$num''${rest:+,$rest}" || warn "could not reorder boot entries"
        fi
      fi
    ''}
    exit 0
  '';
in {
  config = lib.mkIf (config.bootloader == "refind") {
    boot.loader.systemd-boot = {
      enable = true;
      extraInstallCommands = "${installRefind}";
    };
  };
}
