{
  pkgs,
  username,
  ...
}: {
  imports = [
    ../common.nix
    ../disko-config.nix
    ./packages.nix
    ../../modules/nixos/features/virt.nix
    ../../modules/nixos/features/gaming.nix
    ../../modules/nixos/features/homepage.nix
    # sunsetting: ../../modules/nixos/features/stirling-pdf.nix (replaced by pdfcraft)
    ../../modules/nixos/features/firefly-iii.nix
    # ../../modules/nixos/features/paperless.nix
    ../../modules/nixos/features/portmaster-captive-portal.nix
    ../../modules/nixos/features/portmaster-nix-store.nix
    ../../modules/nixos/features/tailscale.nix
    ../../modules/nixos/features/keyring.nix
    ../../modules/nixos/features/localsend.nix
    ../../modules/nixos/features/ai.nix
  ];

  networking.hostName = "muddyblack";

  # CachyOS kernel off since 2026-10-15: its binary cache (attic.xuyh0120.win)
  # was compromised and building LTO locally is too heavy. Re-enable once clean.
  features.kernel.cachyos.enable = false;
  boot.kernelPackages = pkgs.linuxPackages_zen;
  # Disabled 2026-08-23: scx_lavd attaches fine on linux-cachyos 7.2, then dies
  # at runtime with "runnable task stall" roughly once a minute, each time after
  # starving some random runnable task for 30-45s (systemd-udevd, ripgrep,
  # Electron thread pools). systemd restarts it, so it is a permanent
  # crash-restart loop that reads as a machine-wide stutter. Cause looks like an
  # API skew: scx_rustscheds 1.1.3 expects lavd_ops members this kernel does not
  # export (sub_caps_updated, init_cids, rescue_quantum_us, ...), and libbpf
  # zeroes them instead of failing. Re-enable once the two versions line up.
  features.kernel.scx.enable = false;
  # cachyos.march is deliberately not set here: it is a property of the CPU this
  # config is installed on, not of the profile. deploy.sh detects it and writes
  # it into hosts/deploy-config.nix, so setting it here too would collide.

  features.ai.enable = true;
  features.ai.openWebui.enable = false;
  features.flatpak.offlineTools = true;
  features.gaming.enable = true;
  features.virt.enable = true;
  features.homepage.enable = true;
  features.sops.enable = true;

  security.apparmor.policies = pkgs.offlinePolicies {
    apps = with pkgs; [
      hashcat
      kdePackages.kdenlive
      glow
      tailspin
      gource
      bleachbit
      mpv
      mpv-unwrapped
      ttyper
      dos2unix
      clock-rs
      termdown
      keepassxc
      veracrypt
      audacity
      blender
      inkscape
      eyedropper
    ];
  };

  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };
  users.users.${username}.extraGroups = ["wireshark"];
  features.firefly-iii.enable = true;
  # features.paperless.enable = true;
  services.portmaster = {
    enable = true;
    # Global outbound rules (country codes, evaluated top to bottom).
    # Note: declaring settings makes the module own Portmaster's config.json.
    settings."filter/endpoints" = [
      "- RU"
      "- BY"
      "- KP"
      "- IR"
    ];
  };
  features.tailscale.enable = false;
  features.keyring.enable = true;
  features.localsend.enable = true;
  features.power.enable = true;

  security.wrappers.rustnet = {
    source = "${pkgs.rustnet}/bin/rustnet";
    capabilities = "cap_net_raw,cap_bpf,cap_perfmon=eip";
    owner = "root";
    group = "root";
  };

  security.wrappers.netscanner = {
    source = "${pkgs.netscanner}/bin/.netscanner-wrapped";
    capabilities = "cap_net_raw,cap_net_admin=eip";
    owner = "root";
    group = "root";
  };

  # Additional home-manager packages and config for the full profile
  home-manager.users.${username} = {
    imports = [./home-packages.nix];
    # programs.gimp-photogim.enable = true; #sunsetted
  };
}
