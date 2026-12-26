{ pkgs, ... }:
let
  # Disable CPU boost on battery (caps Ryzen 7 7840HS at 3.8 GHz base instead of 5.1 GHz spikes).
  setCpuBoost = pkgs.writeShellScript "set-cpu-boost" ''
    boost=/sys/devices/system/cpu/cpufreq/boost
    [ -w "$boost" ] || exit 0

    for psy in /sys/class/power_supply/*; do
      [ -r "$psy/type" ] && [ -r "$psy/online" ] || continue
      read -r psy_type < "$psy/type"
      [ "$psy_type" = "Battery" ] && continue
      read -r online < "$psy/online"
      if [ "$online" = "1" ]; then
        printf '1\n' > "$boost"
        exit 0
      fi
    done

    printf '0\n' > "$boost"
  '';
in
{
  # Run `powertop --auto-tune` once at boot for PCIe/USB runtime PM,
  # audio codec powersave, and VM writeback tuning.
  powerManagement.powertop.enable = true;

  # Allow PCIe links (NVMe, Wi-Fi, etc.) to enter deeper L1 power states.
  boot.kernelParams = [ "pcie_aspm.policy=powersave" ];

  # Toggle CPU boost on AC/USB-C plug/unplug (and at boot via udev add events)
  # as well as after resuming from suspend/hibernate.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}!="Battery", RUN+="${setCpuBoost}"
  '';
  powerManagement.resumeCommands = "${setCpuBoost}";
}
