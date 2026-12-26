{ ... }: {
  # Run `powertop --auto-tune` once at boot for PCIe/USB runtime PM,
  # audio codec powersave, and VM writeback tuning.
  powerManagement.powertop.enable = true;

  # Allow PCIe links (NVMe, Wi-Fi, etc.) to enter deeper L1 power states.
  boot.kernelParams = [ "pcie_aspm.policy=powersave" ];
}
