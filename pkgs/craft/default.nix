{
  lib,
  callPackage,
  isolatedApp,
}:
lib.genAttrs ["pdfcraft" "photocraft" "vectorcraft" "filmcraft" "lightcraft" "effectcraft" "wordcraft" "deckcraft" "gridcraft" "soundcraft"] (name: isolatedApp name (callPackage ./package.nix {inherit name;}))
