{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  kdePackages,
}:
stdenvNoCC.mkDerivation {
  pname = "layan-kde";
  version = "0-unstable-2025-11-27";

  src = fetchFromGitHub {
    owner = "vinceliuice";
    repo = "Layan-kde";
    rev = "a0b6a4956022276aee33309b2e07d1d0ef3db30c";
    hash = "sha256-gy3sHVoCo4q7ihFuLvQEil7t4GdrbcfatOulAy2MZ9U=";
  };

  dontWrapQtApps = true;

  propagatedBuildInputs = [
    kdePackages.qtsvg.out
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p \
      $out/share/aurorae/themes \
      $out/share/color-schemes \
      $out/share/Kvantum \
      $out/share/plasma/desktoptheme \
      $out/share/plasma/look-and-feel \
      $out/share/wallpapers \
      $out/share/sddm/themes

    cp -r aurorae/themes/Layan* $out/share/aurorae/themes/
    cp -r color-schemes/Layan*.colors $out/share/color-schemes/
    cp -r Kvantum/Layan* $out/share/Kvantum/

    # Assemble Plasma desktopthemes matching upstream install.sh
    cp -r plasma/desktoptheme/common $out/share/plasma/desktoptheme/Layan
    cp -rf plasma/desktoptheme/Layan/* $out/share/plasma/desktoptheme/Layan/
    cp color-schemes/Layan.colors $out/share/plasma/desktoptheme/Layan/colors

    cp -r plasma/desktoptheme/common $out/share/plasma/desktoptheme/Layan-light
    cp -rf plasma/desktoptheme/Layan-light/* $out/share/plasma/desktoptheme/Layan-light/
    cp color-schemes/LayanLight.colors $out/share/plasma/desktoptheme/Layan-light/colors

    cp -r plasma/look-and-feel/com.github.vinceliuice.Layan* $out/share/plasma/look-and-feel/
    cp -r wallpaper/Layan* $out/share/wallpapers/

    # Remove Plasma 5 metadata.desktop duplicates where Plasma 6 metadata.json exists
    find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete

    # Install Plasma 6 SDDM themes (requires metadata.desktop with QtVersion=6)
    cp -r sddm/6.0/Layan $out/share/sddm/themes/
    cp -r sddm/6.0/Layan-light $out/share/sddm/themes/

    # Patch hardcoded /usr/share/sddm/themes paths to the Nix store output
    substituteInPlace \
      $out/share/sddm/themes/Layan/Main.qml \
      $out/share/sddm/themes/Layan-light/Main.qml \
      --replace-fail '/usr/share/sddm/themes' "$out/share/sddm/themes"

    runHook postInstall
  '';

  meta = {
    description = "Layan KDE Plasma 6, Aurorae, Kvantum, and SDDM themes";
    homepage = "https://github.com/vinceliuice/Layan-kde";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
}
