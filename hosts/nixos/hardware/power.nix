{ pkgs, ... }:
let
  # Battery (profile-aware):
  #   low-power   -> boost off, 15 W sustained / 18 W burst
  #   balanced    -> boost off, 25 W sustained / 30 W burst
  #   performance -> boost on, firmware default limits
  # AC: boost on, restore Lenovo firmware defaults for the active profile.
  applyPowerPolicy = pkgs.writeShellScript "apply-power-policy" ''
    boost=/sys/devices/system/cpu/cpufreq/boost
    profile_path=/sys/firmware/acpi/platform_profile
    ryzenadj=${pkgs.ryzenadj}/bin/ryzenadj

    on_ac=0
    for psy in /sys/class/power_supply/*; do
      [ -r "$psy/type" ] && [ -r "$psy/online" ] || continue
      read -r psy_type < "$psy/type"
      [ "$psy_type" = "Battery" ] && continue
      read -r online < "$psy/online"
      if [ "$online" = "1" ]; then
        on_ac=1
        break
      fi
    done

    profile=balanced
    [ -r "$profile_path" ] && read -r profile < "$profile_path"

    if [ "$on_ac" = "1" ]; then
      [ -w "$boost" ] && printf '1\n' > "$boost"
      case "$profile" in
        low-power)   "$ryzenadj" --stapm-limit=45000 --slow-limit=45000 --fast-limit=50000 || true ;;
        performance) "$ryzenadj" --stapm-limit=75000 --slow-limit=75000 --fast-limit=100000 || true ;;
        *)           "$ryzenadj" --stapm-limit=54000 --slow-limit=54000 --fast-limit=54000 || true ;;
      esac
    else
      case "$profile" in
        low-power)
          [ -w "$boost" ] && printf '0\n' > "$boost"
          "$ryzenadj" --stapm-limit=15000 --slow-limit=15000 --fast-limit=18000 || true
          ;;
        performance|max-power)
          [ -w "$boost" ] && printf '1\n' > "$boost"
          ;;
        *)
          [ -w "$boost" ] && printf '0\n' > "$boost"
          "$ryzenadj" --stapm-limit=25000 --slow-limit=25000 --fast-limit=30000 || true
          ;;
      esac
    fi
  '';
in
{
  # Expose `ryzenadj` CLI for inspecting/testing SMU limits.
  environment.systemPackages = [ pkgs.ryzenadj ];

  # Run `powertop --auto-tune` once at boot for PCIe/USB runtime PM,
  # audio codec powersave, and VM writeback tuning.
  powerManagement.powertop.enable = true;

  # Allow PCIe links (NVMe, Wi-Fi, etc.) to enter deeper L1 power states.
  boot.kernelParams = [ "pcie_aspm.policy=powersave" ];

  # Apply power policy at boot, on AC/USB-C plug/unplug, on Fn+Q / profile switch,
  # and after suspend/hibernate.
  systemd.services.power-policy = {
    description = "Apply AC/battery CPU boost and RyzenAdj power limits";
    wantedBy = [ "multi-user.target" ];
    after = [ "power-profiles-daemon.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${applyPowerPolicy}";
    };
  };

  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", ATTR{type}!="Battery", RUN+="${applyPowerPolicy}"
    ACTION=="change", SUBSYSTEM=="platform-profile", RUN+="${applyPowerPolicy}"
  '';

  powerManagement.resumeCommands = "${applyPowerPolicy}";
}
