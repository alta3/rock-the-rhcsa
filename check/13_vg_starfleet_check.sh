#!/bin/bash
# 13_vg_starfleet_check.sh (RHCSA practice)
# vg-starfleet must exist, be built from exactly the whole disks /dev/vda and
# /dev/vdb, and use a 16 MiB physical extent size. LVM metadata is on disk, so
# the result is persistent. Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

command -v vgs >/dev/null || fail "The LVM tools are not installed (is the lvm2 package installed?)."
sudo vgs vg-starfleet >/dev/null 2>&1 || fail "Volume group vg-starfleet does not exist (check the name with: sudo vgs)."

pvs=$(sudo pvs --noheadings -o pv_name -S vg_name=vg-starfleet 2>/dev/null | tr -d ' ' | sort | tr '\n' ' ')
[ "$pvs" = "/dev/vda /dev/vdb " ] || fail "vg-starfleet is built from: ${pvs:-nothing}. It must use exactly /dev/vda and /dev/vdb."

pe=$(sudo vgs --noheadings --nosuffix --units b -o vg_extent_size vg-starfleet 2>/dev/null | tr -d ' ')
[ "$pe" = "16777216" ] || fail "vg-starfleet has an extent size of $((pe/1048576)) MiB, not 16 MiB."

pass
