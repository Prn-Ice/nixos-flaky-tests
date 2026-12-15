{ pkgs, ... }:
let
  grub-theme = pkgs.sleek-grub-theme.override {
    withStyle = "dark";
    withBanner = "Choose Your Destiny";
  };
in
{
  # Bootloader
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      # efiSysMountPoint = "/boot/efi";
    };

    # Uncomment before bios update
    # systemd-boot = {
    #   enable = true;

    #   # Limit the number of generations to keep
    #   configurationLimit = 10;
    # };

    grub = {
      efiSupport = true;
      useOSProber = true;
      device = "nodev";
      configurationLimit = 10;
      memtest86.enable = true;
      # efiInstallAsRemovable = true; # in case canTouchEfiVariables doesn't work for your system
      theme = grub-theme;
    };
  };

  # Make sure our package is installed
  environment.systemPackages = [
    grub-theme
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;
}
