#!/bin/bash
# 11_selinux_check.sh (RHCSA practice)
# SELinux must be enforcing NOW (getenforce) and AFTER A REBOOT:
#   - the effective SELINUX= line in /etc/selinux/config is "enforcing"
#     (the first active SELINUX= line, read the way libselinux reads it), and
#   - the kernel command line does not override it (enforcing=0 / selinux=0).
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

CFG=/etc/selinux/config
problems=()

# --- Running system ---
now=$(getenforce 2>/dev/null)
case "$now" in
    Enforcing) ;;
    Permissive) problems+=("Running mode is Permissive: use setenforce 1 to switch it now.") ;;
    *) problems+=("Running mode is '${now:-unknown}': SELinux is not enforcing.") ;;
esac

# --- Config file: the effective SELINUX= line. libselinux (tested on RHEL 9)
# uses the FIRST line that starts with "SELINUX=" (no leading space, none
# around "="), so a commented or indented line is not active; the value
# ends at the first character that is not part of the word (a trailing
# "# comment" is fine).
line=$(sudo grep -E '^SELINUX=' "$CFG" 2>/dev/null | head -n 1)
if [ -z "$line" ]; then
    problems+=("No active SELINUX= line in $CFG (it is missing or commented out): SELinux would not be enforcing after a reboot.")
else
    val=${line#*=}
    val=${val%%#*}
    val=$(echo "$val" | tr 'A-Z' 'a-z' | tr -d '[:space:]')
    case "$val" in
        enforcing) ;;
        permissive) problems+=("$CFG says SELINUX=permissive: it would be permissive again after a reboot.") ;;
        disabled)   problems+=("$CFG says SELINUX=disabled: SELinux would not be enforcing after a reboot.") ;;
        *)          problems+=("$CFG has an invalid SELINUX= value ('$val'): use enforcing.") ;;
    esac
fi

# --- Kernel arguments override the config file ---
for arg in $(cat /proc/cmdline); do
    case "$arg" in
        enforcing=0) problems+=("The kernel command line has enforcing=0, which overrides the config file at every boot.") ;;
        selinux=0)   problems+=("The kernel command line has selinux=0, which turns SELinux off at every boot.") ;;
    esac
done

if [ ${#problems[@]} -eq 0 ]; then pass; fi
fail "$(printf '%s\n' "${problems[@]}")"
