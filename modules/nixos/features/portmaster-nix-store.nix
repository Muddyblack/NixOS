{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf config.services.portmaster.enable {
    services.portmaster.package = pkgs.portmaster.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          cp ${./portmaster-nix-store.go} service/process/tags/nixstore_linux.go
        '';
    });
  };
}
