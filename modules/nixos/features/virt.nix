{
  lib,
  config,
  pkgs,
  ...
}: let
  vmwareUnits = ["vmware-authdlauncher" "vmware-networks-configuration" "vmware-networks" "vmware-usbarbitrator"];
  vmwarePkg = config.virtualisation.vmware.host.package;
  # VMware has no socket activation: its launchers start vmware.target first.
  vmwareOnDemand = pkgs.runCommand "vmware-on-demand" {} ''
    mkdir -p $out/bin $out/share/applications
    for b in vmware vmplayer vmware-netcfg vmrun; do
      cat > $out/bin/$b <<EOF
    #!${pkgs.runtimeShell}
    ${pkgs.systemd}/bin/systemctl start vmware.target || echo "vmware.target failed to start" >&2
    exec ${vmwarePkg}/bin/$b "\$@"
    EOF
      chmod +x $out/bin/$b
    done
    for f in ${vmwarePkg}/share/applications/*.desktop; do
      sed "s|${vmwarePkg}/bin/|$out/bin/|g" "$f" > $out/share/applications/$(basename "$f")
    done
  '';
in {
  options.features.virt.enable = lib.mkEnableOption "virtualization (VMware/KVM/Podman)";

  config = lib.mkIf config.features.virt.enable {
    # Nothing here starts at boot. libvirtd is socket-activated (virt-manager,
    # virsh) and exits after 120 s idle; libvirt-guests follows it so running
    # VMs still get suspended on shutdown.
    # Podman is daemonless.
    systemd.services =
      lib.genAttrs vmwareUnits (_: {wantedBy = lib.mkForce [];})
      // {
        libvirtd.wantedBy = lib.mkForce [];
        libvirt-guests.wantedBy = lib.mkForce ["libvirtd.service"];
      };

    systemd.targets.vmware = {
      description = "VMware host services";
      wants = ["vmware-authdlauncher.service" "vmware-networks.service" "vmware-usbarbitrator.service"];
    };
    environment.systemPackages = [(lib.hiPrio vmwareOnDemand)];
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (action.id == "org.freedesktop.systemd1.manage-units" &&
            action.lookup("unit") == "vmware.target" &&
            action.lookup("verb") == "start" &&
            subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      });
    '';

    boot.extraModprobeConfig = ''
      options kvm ignore_msrs=Y
      options kvm report_ignored_msrs=N
    '';
    boot.kernelParams = [
      "kvm.ignore_msrs=1"
      "kvm.report_ignored_msrs=0"
    ];

    virtualisation.vmware.host.enable = true;
    boot.extraModulePackages = lib.mkForce [
      (config.boot.kernelPackages.vmware.overrideAttrs (o: {
        postFixup = (o.postFixup or "") + "for f in $out/lib/modules/*/misc/*.ko; do touch $f.cer; done\n";
      }))
    ];
    virtualisation.libvirtd.enable = true;
    programs.virt-manager.enable = true;

    # Rootless only: nobody belongs in the `podman` group, its system socket is
    # root-equivalent. DOCKER_HOST points Docker clients at the per-user socket.
    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };
    environment.extraInit = ''
      if [ -z "$DOCKER_HOST" ] && [ -n "$XDG_RUNTIME_DIR" ]; then
        export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/podman/podman.sock"
      fi
    '';
  };
}
