{
  stdenvNoCC,
  fetchFromGitHub,
  glib,
}:
# nixpkgs' gnomeExtensions.paperwm is still on v50.0.1 without GNOME Shell 51 support;
# pin upstream v51.0.0 directly until nixpkgs catches up.
stdenvNoCC.mkDerivation {
  pname = "gnome-shell-extension-paperwm";
  version = "51.0.0";

  src = fetchFromGitHub {
    owner = "paperwm";
    repo = "PaperWM";
    rev = "v51.0.0";
    hash = "sha256-m01roFOC/iGHWlKer6X/Qn+MWDl6NJ1YG0KPz3IiqH4=";
  };

  nativeBuildInputs = [ glib ];

  buildPhase = ''
    runHook preBuild
    glib-compile-schemas --strict schemas
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    dest=$out/share/gnome-shell/extensions/paperwm@paperwm.github.com
    mkdir -p "$dest"
    cp -r *.js *.ui resources config schemas metadata.json stylesheet.css LICENSE "$dest/"
    runHook postInstall
  '';

  passthru = {
    extensionPortalSlug = "paperwm";
    extensionUuid = "paperwm@paperwm.github.com";
  };
}
