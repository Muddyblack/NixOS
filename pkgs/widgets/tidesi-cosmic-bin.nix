# Source: https://github.com/Muddyblack/tidesi/releases
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  libcosmicAppHook,
  libglvnd,
  libxkbcommon,
  vulkan-loader,
  wayland,
  tidesi-app,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "tidesi-cosmic-bin";
  version = "4.2.0";

  src = fetchurl {
    url = "https://github.com/Muddyblack/tidesi/releases/download/v${finalAttrs.version}/tideSI-cosmic-v${finalAttrs.version}-x86_64.tar.gz";
    hash = "sha256-oV0xeBbOMTnkhp+IeoK9EZWZK5vJTidE726uE8khxl8=";
  };

  nativeBuildInputs = [autoPatchelfHook libcosmicAppHook];
  buildInputs = [libxkbcommon stdenv.cc.cc.lib];
  runtimeDependencies = [libglvnd libxkbcommon vulkan-loader wayland];
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 tidesi-cosmic-applet -t $out/bin
    install -Dm644 org.muddyblack.tidesi.CosmicApplet.desktop -t $out/share/applications
    substituteInPlace $out/share/applications/org.muddyblack.tidesi.CosmicApplet.desktop \
      --replace-fail "Exec=tidesi-cosmic-applet" "Exec=$out/bin/tidesi-cosmic-applet"
    install -Dm644 org.muddyblack.tidesi.svg -t $out/share/icons/hicolor/scalable/apps
    runHook postInstall
  '';

  preFixup = ''
    libcosmicAppWrapperArgs+=(--set TIDESI_COMMAND ${lib.getExe tidesi-app})
  '';

  meta = {
    description = "COSMIC panel applet of Tidesi, prebuilt";
    homepage = "https://github.com/Muddyblack/tidesi";
    license = lib.licenses.mit;
    platforms = ["x86_64-linux"];
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "tidesi-cosmic-applet";
  };
})
