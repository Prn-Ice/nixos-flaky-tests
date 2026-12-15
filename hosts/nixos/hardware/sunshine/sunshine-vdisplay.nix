{
  writeShellApplication,
  kdePackages,
  coreutils,
  gawk,
  gnused,
  openssl,
  systemd,
  util-linux,
  virtualName ? "sunshine",
}:
writeShellApplication {
  name = "sunshine-vdisplay";
  runtimeInputs = [
    kdePackages.krfb
    kdePackages.libkscreen
    coreutils
    gawk
    gnused
    openssl
    systemd
    util-linux
  ];
  text = ''
    VIRTUAL_NAME="${virtualName}"
    VIRTUAL_OUTPUT="Virtual-${virtualName}"
    ${builtins.readFile ./sunshine-vdisplay.sh}
  '';
}
