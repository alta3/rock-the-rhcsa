#!/bin/bash
# 19_firewalld_zone_setup.sh (RHCSA practice: Firewalld Zones)
# Resets the starting state so the task can be redone: if firewalld is
# installed and running, make "public" (with ssh) the default zone again, take
# eth0 out of any zone, delete the zone "webzone" and reload.
# Does NOT install firewalld: installing and starting it is part of the task.
# ssh stays allowed in public the whole time.

if rpm -q firewalld &>/dev/null && sudo systemctl is-active --quiet firewalld; then
    sudo firewall-cmd --permanent --zone=public --add-service=ssh >/dev/null 2>&1
    sudo firewall-cmd --reload >/dev/null
    sudo firewall-cmd --set-default-zone=public >/dev/null 2>&1
    z=$(sudo firewall-cmd --permanent --get-zone-of-interface=eth0 2>/dev/null)
    if [ -n "$z" ] && [ "$z" != "no zone" ]; then
        sudo firewall-cmd --permanent --zone="$z" --remove-interface=eth0 >/dev/null 2>&1
    fi
    sudo firewall-cmd --reload >/dev/null
    if sudo firewall-cmd --permanent --get-zones | tr ' ' '\n' | grep -qx webzone; then
        sudo firewall-cmd --permanent --delete-zone=webzone >/dev/null
        sudo firewall-cmd --reload >/dev/null
    fi
fi

echo "Setup complete! Start the task."
