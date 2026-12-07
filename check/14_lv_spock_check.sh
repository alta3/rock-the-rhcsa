#!/bin/bash
# 14_lv_spock_check.sh (RHCSA practice)
# lv-spock in vg-starfleet: exactly 4 GiB, ext4, mounted on /mnt/enterprise now
# AND through /etc/fstab (device path, /dev/mapper path or UUID/LABEL all accepted).
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

command -v lvs >/dev/null || fail "The LVM tools are not installed."
LV=/dev/vg-starfleet/lv-spock
sudo lvs vg-starfleet/lv-spock >/dev/null 2>&1 || fail "Logical volume lv-spock does not exist in vg-starfleet (check with: sudo lvs)."

size=$(sudo lvs --noheadings --nosuffix --units b -o lv_size vg-starfleet/lv-spock | tr -d ' ')
[ "$size" = "4294967296" ] || fail "lv-spock is $((size/1048576)) MiB, not 4G (4096 MiB)."

real=$(readlink -f "$LV")
fs=$(sudo blkid -o value -s TYPE "$LV" 2>/dev/null)
[ "$fs" = "ext4" ] || fail "lv-spock has file system '${fs:-none}', not ext4."

src=$(findmnt -n -M /mnt/enterprise -o SOURCE 2>/dev/null)
[ -n "$src" ] || fail "Nothing is mounted on /mnt/enterprise."
[ "$(readlink -f "$src")" = "$real" ] || fail "/mnt/enterprise is mounted from $src, not lv-spock."

# Persistent: an uncommented /etc/fstab line for /mnt/enterprise that points at lv-spock.
ok=
while read -r dev mp type rest; do
    case "$dev" in ''|\#*) continue ;; esac
    [ "${mp%/}" = "/mnt/enterprise" ] || continue
    case "$dev" in
        UUID=*)  d=$(sudo blkid -U "${dev#UUID=}" 2>/dev/null) ;;
        LABEL=*) d=$(sudo blkid -L "${dev#LABEL=}" 2>/dev/null) ;;
        *)       d=$dev ;;
    esac
    [ -n "$d" ] && [ "$(readlink -f "$d")" = "$real" ] && [ "$type" = "ext4" ] && ok=1
done < /etc/fstab
[ -n "$ok" ] || fail "There is no valid /etc/fstab line that mounts lv-spock (ext4) on /mnt/enterprise, so it will not survive a reboot."

pass
