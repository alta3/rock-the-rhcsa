#!/bin/bash
# 13_vg_starfleet_setup.sh (RHCSA practice): blank vda and vdb so the student can create vg-starfleet.

# --- Reset: remove anything LVM-related on /dev/vda and /dev/vdb, then zero both disks ---
for d in /dev/vda /dev/vdb; do
    [ -b "$d" ] || { echo "$d not found: this task needs the spare disks vda and vdb."; exit 1; }
    if lsblk -n -o MOUNTPOINTS "$d" 2>/dev/null | grep -q . && ! command -v pvs >/dev/null; then
        echo "$d is in use and LVM tools are missing; refusing to wipe it."; exit 1
    fi
done
sudo umount /mnt/enterprise 2>/dev/null
sudo sed -i '\|[[:space:]]/mnt/enterprise/\?[[:space:]]|d' /etc/fstab
if command -v pvs >/dev/null; then
    for vg in $(sudo pvs --noheadings -o vg_name /dev/vda /dev/vdb 2>/dev/null | sort -u); do
        for lv in $(sudo lvs --noheadings -o lv_path "$vg" 2>/dev/null); do
            for uuid in $(sudo blkid -s UUID -o value "$lv" 2>/dev/null); do
                sudo sed -i "\|^UUID=$uuid[[:space:]]|d" /etc/fstab
            done
            sudo sed -i "\|^$lv[[:space:]]|d;\|^/dev/mapper/${vg//-/--}-[^[:space:]]*[[:space:]]|d" /etc/fstab
            sudo umount "$lv" 2>/dev/null
        done
        sudo vgremove -ff -y "$vg" >/dev/null 2>&1
    done
    sudo pvremove -ff -y /dev/vda /dev/vdb >/dev/null 2>&1
fi
sudo systemctl daemon-reload
sudo wipefs -a /dev/vda /dev/vdb >/dev/null 2>&1
sudo blkdiscard -z /dev/vda && sudo blkdiscard -z /dev/vdb || { echo "Could not zero /dev/vda and /dev/vdb (still in use?)."; exit 1; }
sudo rmdir /mnt/enterprise 2>/dev/null

echo "Ready: /dev/vda and /dev/vdb are blank. Create the volume group."
