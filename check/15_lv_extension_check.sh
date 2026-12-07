#!/bin/bash
# 15_lv_extension_check.sh (RHCSA practice)
# lv-spock must be 6 GiB, its file system (ext4 or xfs) must fill the LV, it must
# still be mounted on /mnt/enterprise (fstab entry intact) and /mnt/enterprise/logbook.txt
# from the setup must still be there (the LV was extended, not recreated).
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

command -v lvs >/dev/null || fail "The LVM tools are not installed."
LV=/dev/vg-starfleet/lv-spock
sudo lvs vg-starfleet/lv-spock >/dev/null 2>&1 || fail "Logical volume lv-spock does not exist in vg-starfleet."

size=$(sudo lvs --noheadings --nosuffix --units b -o lv_size vg-starfleet/lv-spock | tr -d ' ')
[ "$size" = "6442450944" ] || fail "lv-spock is $((size/1048576)) MiB, not 6G (6144 MiB)."

real=$(readlink -f "$LV")
src=$(findmnt -n -M /mnt/enterprise -o SOURCE 2>/dev/null)
[ -n "$src" ] && [ "$(readlink -f "$src")" = "$real" ] || fail "lv-spock is not mounted on /mnt/enterprise."

# File system size in bytes, straight from its superblock (ext4) or xfs_info (xfs).
fs=$(findmnt -n -M /mnt/enterprise -o FSTYPE)
case "$fs" in
    ext4) fsbytes=$(sudo tune2fs -l "$LV" 2>/dev/null | awk -F: '/^Block count/{c=$2} /^Block size/{b=$2} END{print c*b}') ;;
    xfs)  fsbytes=$(sudo xfs_info /mnt/enterprise 2>/dev/null | awk '/^data +=/{for(i=1;i<=NF;i++){if($i~/^bsize=/){split($i,a,"=");b=a[2]} if($i~/^blocks=/){gsub(",","",$i);split($i,a,"=");c=a[2]}}} END{print c*b}') ;;
    *)    fail "Unexpected file system type '$fs' on /mnt/enterprise." ;;
esac
# the file system must fill the LV (allow 1% slack)
[ -n "$fsbytes" ] && [ "$fsbytes" -ge $((size / 100 * 99)) ] 2>/dev/null \
    || fail "The LV is $((size/1048576)) MiB but the $fs file system is only $((${fsbytes:-0}/1048576)) MiB: grow the file system too."

grep -q '^Captain' /mnt/enterprise/logbook.txt 2>/dev/null || fail "/mnt/enterprise/logbook.txt is gone: extend the existing LV, do not recreate it."

# Persistent: an uncommented fstab line for /mnt/enterprise that points at lv-spock.
ok=
while read -r dev mp type rest; do
    case "$dev" in ''|\#*) continue ;; esac
    [ "${mp%/}" = "/mnt/enterprise" ] || continue
    case "$dev" in
        UUID=*)  d=$(sudo blkid -U "${dev#UUID=}" 2>/dev/null) ;;
        LABEL=*) d=$(sudo blkid -L "${dev#LABEL=}" 2>/dev/null) ;;
        *)       d=$dev ;;
    esac
    [ -n "$d" ] && [ "$(readlink -f "$d")" = "$real" ] && ok=1
done < /etc/fstab
[ -n "$ok" ] || fail "The /etc/fstab line for lv-spock on /mnt/enterprise is missing."

pass
