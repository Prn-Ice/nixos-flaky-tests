{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    gnome-boxes
    virt-manager
    spice
    spice-gtk
    spice-protocol
  ];

  virtualisation = {
    libvirtd = {
      enable = true;
    };

    spiceUSBRedirection.enable = true;

    docker = {
      enable = true;
      autoPrune.enable = true;
    };

    waydroid = {
      enable = true;
      # Linux 7.3+ lacks legacy ip_tables modules; use nftables backend in waydroid-net.sh.
      package = pkgs.waydroid.override { withNftables = true; };
    };
  };

  # Allow DHCP/DNS and container traffic on the waydroid0 bridge.
  networking.firewall.trustedInterfaces = [ "waydroid0" ];
}
