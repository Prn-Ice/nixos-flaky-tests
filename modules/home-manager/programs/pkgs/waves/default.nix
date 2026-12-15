{
  lib,
  stdenv,
  fetchFromGitHub,
  python3,
  ffmpeg,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  qt6,
}:
let
  pythonEnv = python3.withPackages (ps: with ps; [
    certifi
    dataclasses-json
    m3u8
    mutagen
    pathvalidate
    pillow
    pycryptodome
    pyside6
    python-ffmpeg
    requests
    tidalapi
    urllib3
  ]);
in
stdenv.mkDerivation rec {
  pname = "waves";
  version = "0.2.9";

  src = fetchFromGitHub {
    owner = "iamprivacy";
    repo = "Waves";
    rev = "v${version}";
    hash = "sha256-7BnxmH1DpYMV22HocoJc2gmb9cYPGJdTaJzACEhZs6s=";
  };

  nativeBuildInputs = [
    makeWrapper
    copyDesktopItems
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtmultimedia
    qt6.qtsvg
    qt6.qtwayland
  ];

  dontBuild = true;

  desktopItems = [
    (makeDesktopItem {
      name = "waves";
      desktopName = "Waves";
      comment = "Save and stream music from TIDAL";
      exec = "waves";
      categories = [ "AudioVideo" "Audio" ];
    })
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/waves $out/bin
    cp -r . $out/lib/waves/

    makeWrapper ${pythonEnv}/bin/python $out/bin/waves \
      --add-flags "$out/lib/waves/waves.py" \
      --chdir "$out/lib/waves" \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]}

    runHook postInstall
  '';

  meta = {
    description = "Native desktop application for saving and streaming music from TIDAL";
    homepage = "https://github.com/iamprivacy/Waves";
    license = lib.licenses.agpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "waves";
  };
}
