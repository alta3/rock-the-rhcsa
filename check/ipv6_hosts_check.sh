#!/bin/bash
# ipv6_hosts_check.sh (RHCSA practice: IPv6 and Hostname Resolution)
# Checks the SAVED settings, so the task survives a reboot:
#   - NetworkManager connection ens4: IPv6 method manual, address 2001:db8:60::20/64,
#     gateway 2001:db8:60::1; IPv4 method manual, address 192.168.60.20/24
#   - name resolution (getent, which reads /etc/hosts the way every program does):
#     app6.example.com and app6 -> 2001:db8:60::50, store.example.com and store -> 203.0.113.60
#   - /etc/hosts still has its original localhost line (lines were added, not replaced)
# Read-only: changes nothing.

CON=ens4

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

systemctl is-active --quiet NetworkManager || fail "NetworkManager is not running, so the ens4 connection can't be read. Run the setup again if needed."
nmcli -t -f NAME connection show | grep -qx "$CON" || fail "There is no connection named $CON. Run the setup command again."

# nmcli -g puts a backslash before every ':' in addresses; remove it.
get() { nmcli -g "$1" connection show "$CON" 2>/dev/null | sed 's/\\:/:/g'; }

m6=$(get ipv6.method)
[ "$m6" = "manual" ] || fail "ipv6.method of $CON is '${m6:-empty}', not manual."
a6=$(get ipv6.addresses)
[ "$a6" = "2001:db8:60::20/64" ] || fail "ipv6.addresses of $CON is '${a6:-empty}', not 2001:db8:60::20/64 (check the address AND the prefix length)."
g6=$(get ipv6.gateway)
[ "$g6" = "2001:db8:60::1" ] || fail "ipv6.gateway of $CON is '${g6:-empty}', not 2001:db8:60::1."
m4=$(get ipv4.method)
[ "$m4" = "manual" ] || fail "ipv4.method of $CON is '${m4:-empty}', not manual (the IPv4 address must stay)."
a4=$(get ipv4.addresses)
[ "$a4" = "192.168.60.20/24" ] || fail "ipv4.addresses of $CON is '${a4:-empty}', not 192.168.60.20/24."

# Every name must resolve to exactly the right address.
resolves_to() {   # name address
    local got
    got=$(getent ahosts "$1" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ')
    [ "$got" = "$2 " ] || fail "$1 resolves to '${got% }' instead of $2. Check /etc/hosts."
}
resolves_to app6.example.com 2001:db8:60::50
resolves_to app6             2001:db8:60::50
resolves_to store.example.com 203.0.113.60
resolves_to store            203.0.113.60

grep -qE '^127\.0\.0\.1[[:space:]]+localhost' /etc/hosts || fail "The original lines of /etc/hosts are gone. Only add lines to that file."

pass
