#!/bin/bash
# ipv6_hosts_setup.sh (RHCSA practice: IPv6 and Hostname Resolution) - run on rhel-2
# Gives the task a clean start:
#   - removes any /etc/hosts lines that name app6 or store (with or without .example.com)
#   - runs the course's interface_setup.sh, which (re)creates the blank practice
#     interface ens4 and its NetworkManager connection (see the network labs).
# Safe to run more than once. Undo with interface_cleanup.sh.
# For testing, INTERFACE_SETUP=/path/to/interface_setup.sh uses a local copy
# instead of downloading it.
set -u
sudo sed -i -E '/(^|[[:space:]])(app6|store)(\.example\.com)?([[:space:]]|$)/d' /etc/hosts

if [ -n "${INTERFACE_SETUP:-}" ]; then
    sudo bash "$INTERFACE_SETUP" || { echo "interface_setup.sh failed"; exit 1; }
else
    sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/alta3/rock-the-rhcsa/main/resources/interface_setup.sh)" \
        || { echo "interface_setup.sh failed"; exit 1; }
fi
echo "Task ready: configure the practice interface ens4 and /etc/hosts as the page says."
