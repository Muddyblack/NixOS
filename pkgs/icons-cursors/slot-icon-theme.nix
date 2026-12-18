# Source: https://github.com/L4ki/Slot-Plasma-Themes
{
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation rec {
  pname = "slot-icon-theme";
  version = "1.0.0";

  src = fetchFromGitHub {
    owner = "L4ki";
    repo = "Slot-Plasma-Themes";
    rev = "4dd93ad62cf47307d85e3a624eacba34578bf1fe";
    hash = "sha256-M2jCyPLPDqhF2KnovRIrsISOECpFgaR4TUI0N++P8ho=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/icons/Slot-Dark-Icons
    cp -r "Slot Icons Themes/Slot-Dark-Icons/"* $out/share/icons/Slot-Dark-Icons/

    # Fix broken symlinks
    find -L $out/share/icons/Slot-Dark-Icons -type l -delete

    status=$out/share/icons/Slot-Dark-Icons/status
    for level in {0..100..10}; do
      printf -v number '%03d' "$level"
      width=$(( (level * 16 + 50) / 100 ))
      if (( width == 0 )); then width=1; fi
      for state in "" -charging; do
        color="#f6f7ff"
        if [[ $state == -charging ]]; then
          color="#55df93"
          if (( level == 100 )); then color="#5aa9ff"; fi
        elif (( level <= 20 )); then
          color="#ff586a"
        elif (( level == 30 )); then
          color="#ffb449"
        fi

        for profile in "" -profile-powersave -profile-balanced -profile-performance; do
          badge=""
          case "$profile" in
            -profile-powersave) badge='<path fill="#71eb98" d="M14 21Q11 14 22 13Q23 22 16 21L20 16Z"/>' ;;
            -profile-balanced) badge='<path fill="none" stroke="#fff" stroke-width="1.25" d="M18 13v9m-3 0h6m-7-7h8m-7 0-2 4h4zm6 0-2 4h4z"/>' ;;
            -profile-performance) badge='<path fill="#ffb449" d="M19 12l-6 7h4l-1 5 7-8h-5z"/>' ;;
          esac
          if [[ -n $badge ]]; then
            badge="<circle cx=\"18\" cy=\"18\" r=\"6\" fill=\"#17223a\"/>$badge"
          fi
          for size in 16 22 24 32; do
            icon="$status/$size/battery-$number$state$profile-symbolic.svg"
            rm -f "$icon"
            cat > "$icon" <<EOF
    <svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24">
      <rect x="1.5" y="5.5" width="19" height="12" rx="3" fill="none" stroke="#f6f7ff" stroke-width="1.5"/>
      <rect x="21" y="9" width="2" height="5" rx="1" fill="#f6f7ff"/>
      <rect x="3" y="7" width="$width" height="9" rx="1.5" fill="$color"/>
      $badge
    </svg>
    EOF
          done
        done
      done
    done

    runHook postInstall
  '';

  meta = {
    description = "Slot Dark Icons from Slot Plasma Themes";
    homepage = "https://github.com/L4ki/Slot-Plasma-Themes";
    platforms = ["x86_64-linux" "aarch64-linux"];
  };
}
