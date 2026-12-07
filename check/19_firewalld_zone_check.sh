#!/bin/bash
# 19_firewalld_zone_check.sh (RHCSA practice: Firewalld Zones)
# Task: firewalld installed, running and enabled; zone "webzone" exists and has
# ssh, http and 8090/tcp (permanent AND runtime); webzone is the default zone
# and eth0 belongs to it (permanent AND runtime). ssh must stay allowed.
# http and ssh may be given as a service or as the port (80/tcp, 22/tcp).
# Read-only: changes nothing.

Z=webzone

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

rpm -q firewalld &>/dev/null || fail "firewalld is not installed."
systemctl is-active --quiet firewalld || fail "firewalld is not running."
systemctl is-enabled --quiet firewalld || fail "firewalld is not enabled to start at boot."

fw() { sudo firewall-cmd "$@" 2>/dev/null; }

for mode in "" "--permanent"; do
    if [ -z "$mode" ]; then label="running (runtime)"; else label="permanent"; fi
    fw $mode --get-zones | tr ' ' '\n' | grep -qx "$Z" || fail "Zone $Z does not exist in the $label configuration."
    svcs=$(fw $mode --zone=$Z --list-services)
    ports=$(fw $mode --zone=$Z --list-ports)
    has() { echo "$svcs" | tr ' ' '\n' | grep -qx "$1" || echo "$ports" | tr ' ' '\n' | grep -qx "$2"; }
    has ssh 22/tcp   || fail "Zone $Z does not allow ssh in the $label configuration (keep ssh allowed, or you lock yourself out)."
    has http 80/tcp  || fail "Zone $Z does not allow http in the $label configuration."
    echo "$ports" | tr ' ' '\n' | grep -qx 8090/tcp || fail "Zone $Z does not have port 8090/tcp in the $label configuration (tcp, not udp)."
done

# Default zone: running value and the value saved in firewalld.conf
[ "$(fw --get-default-zone)" = "$Z" ] || fail "The running default zone is '$(fw --get-default-zone)', not $Z."
saved=$(sudo awk -F= '/^DefaultZone=/{v=$2} END{print v}' /etc/firewalld/firewalld.conf)
[ "$saved" = "$Z" ] || fail "The saved (permanent) default zone is '${saved:-unset}', not $Z."

# eth0: runtime. Without NetworkManager an interface that was never assigned
# shows "no zone" and simply follows the default zone, which is $Z.
rz=$(fw --get-zone-of-interface=eth0)
case "$rz" in
    $Z|"no zone"|"") ;;
    *) fail "eth0 is in zone '$rz' right now, not $Z." ;;
esac
pz=$(fw --permanent --get-zone-of-interface=eth0)
case "$pz" in
    $Z) ;;
    *) fail "eth0 is not in $Z in the permanent configuration (it shows '${pz:-no zone}'). Was --permanent used?" ;;
esac

pass
