{
  writeShellApplication,
  python3,
  mutter,
  systemd,
  glib,
}:
writeShellApplication {
  name = "sunshine-gnome";
  runtimeInputs = [
    (python3.withPackages (ps: [ ps.pygobject3 ]))
    mutter
    systemd
  ];
  text = ''
    export GI_TYPELIB_PATH="${glib.out}/lib/girepository-1.0''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
    exec python3 ${./sunshine-gnome.py} "$@"
  '';
}
