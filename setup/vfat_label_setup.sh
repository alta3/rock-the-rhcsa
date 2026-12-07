#!/bin/bash
# vfat_label_setup.sh (RHCSA practice)
# Prepares /dev/vdb with a GPT label and ONE empty 500 MiB partition (vdb1).
# Idempotent: unmounts anything on vdb, removes /etc/fstab lines for
# /mnt/share or labeled SHARE, wipes vdb, removes /mnt/share and re-creates
# the partition. Run as student (sudo is used). Never touches sda.

D=/dev/vdb
[ -b "$D" ] || { echo "$D not found"; exit 1; }

# unmount anything from vdb or at /mnt/share
for m in $(findmnt -rn -o TARGET -S "$D" ; findmnt -rn -o TARGET /mnt/share); do
    sudo umount "$m" 2>/dev/null
done
for p in ${D}?*; do [ -b "$p" ] && sudo umount "$p" 2>/dev/null; done

# drop earlier fstab lines for this task (and any LABEL=SHARE/data on vdb)
sudo sed -i -E '\#^[[:space:]]*[^#[:space:]]+[[:space:]]+/mnt/share/?[[:space:]]#d; /^[[:space:]]*LABEL="?SHARE"?[[:space:]]/d' /etc/fstab
sudo systemctl daemon-reload
sudo rmdir /mnt/share 2>/dev/null

# wipe signatures (also inside the old partitions) and zero the disk so an old
# file system cannot reappear when the new partition is created at the same offset
for p in ${D}?*; do [ -b "$p" ] && sudo wipefs -a "$p" >/dev/null 2>&1; done
sudo wipefs -a "$D" >/dev/null 2>&1
sudo blkdiscard -z "$D" 2>/dev/null || sudo dd if=/dev/zero of="$D" bs=1M count=2 status=none
sudo parted -s "$D" mklabel gpt mkpart share 1MiB 501MiB >/dev/null || { echo "parted failed"; exit 1; }
sudo udevadm settle
echo "vfat_label setup ready: ${D}1 is an empty 500 MiB partition"
