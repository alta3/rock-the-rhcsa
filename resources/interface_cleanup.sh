#!/bin/bash
# interface_cleanup.sh (RH124 lab: Configure IP addresses and hostnames) - run on rhel-1 with sudo
# Undoes interface_setup.sh:
#   - deletes the practice connections (ens4, and rhcsa-nmtui from older versions of the lab)
#   - deletes the ens4 device
#   - if the setup had to switch NetworkManager on (the lab VMs ship with it masked),
#     stops, disables and masks it again and removes the setup's config file.
#     If NetworkManager was already running the network before the lab, it is left alone.
#   - removes saved ens4 profile files if NetworkManager was already stopped (e.g. after a reboot)
#   - removes the IPv6 DAD settings (/etc/sysctl.d/90-rhcsa-lab-ens4.conf) and sets
#     net.ipv6.conf.default.accept_dad back to 1
# Never touches eth0, /etc/resolv.conf, /etc/hosts or the hostname. Safe to run more than once.
IFACE="ens4"
LABCONF=/etc/NetworkManager/conf.d/90-rhcsa-lab-ens4-only.conf
DADCONF=/etc/sysctl.d/90-rhcsa-lab-ens4.conf

if systemctl is-active --quiet NetworkManager; then
  for c in "$IFACE" rhcsa-nmtui; do
    if nmcli -t -f NAME con show | grep -qx "$c"; then
      sudo nmcli connection delete "$c" >/dev/null && echo "Removed connection $c"
    fi
  done
fi

if ip link show "$IFACE" >/dev/null 2>&1; then
  sudo ip link delete "$IFACE" && echo "Removed device $IFACE"
fi

# The IPv6 DAD settings (from interface_setup.sh). The ens4 device is gone, so
# its setting needs no undoing; put the default for new devices back to 1 (the
# kernel's own default) only if the lab's file was there to change it.
if [[ -f "$DADCONF" ]]; then
  sudo sysctl -qw net.ipv6.conf.default.accept_dad=1
fi
sudo rm -f "$DADCONF"

if [[ -f "$LABCONF" ]]; then
  # NetworkManager was not in charge before the lab: put it back the way it was.
  # Stopping it does not touch eth0, because the config above kept it unmanaged.
  sudo systemctl disable --now NetworkManager NetworkManager-wait-online NetworkManager-dispatcher &>/dev/null
  sudo systemctl mask NetworkManager &>/dev/null
  sudo rm -f "$LABCONF"
  # After a reboot of the lab VM NetworkManager is stopped again at boot, so the
  # nmcli delete above is skipped: remove the saved profiles by hand.
  sudo rm -f /etc/NetworkManager/system-connections/{"$IFACE",rhcsa-nmtui}.nmconnection
  echo "NetworkManager stopped and masked again, as it was before the lab"
else
  echo "NetworkManager was running before the lab, so it was left running"
fi

if [[ "$(hostnamectl hostname)" != rhel-[12]* ]]; then
  echo "Note: the hostname is still '$(hostnamectl hostname)'. Set it back with: sudo hostnamectl set-hostname rhel-1"
fi

echo "Cleanup is complete."
