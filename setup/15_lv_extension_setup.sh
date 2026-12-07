#!/bin/bash
# 15_lv_extension_setup.sh (RHCSA practice): vg-starfleet with a mounted 4G ext4 lv-spock holding logbook.txt. Idempotent.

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

# Starting state: vg-starfleet (16 MiB extents) on /dev/vda, with a 4G ext4 lv-spock
# mounted on /mnt/enterprise (fstab entry) and holding a file called logbook.txt.
command -v vgcreate >/dev/null || sudo dnf install -y lvm2 >/dev/null 2>&1 || { echo "Could not install lvm2."; exit 1; }
sudo pvcreate -y /dev/vda >/dev/null && sudo vgcreate -s 16M vg-starfleet /dev/vda >/dev/null \
  && sudo lvcreate -y -L 4G -n lv-spock vg-starfleet >/dev/null \
  && sudo mkfs.ext4 -q /dev/vg-starfleet/lv-spock || { echo "Setup failed."; exit 1; }
sudo mkdir -p /mnt/enterprise
echo '/dev/vg-starfleet/lv-spock  /mnt/enterprise  ext4  defaults,nofail  0  0' | sudo tee -a /etc/fstab >/dev/null
sudo systemctl daemon-reload
sudo mount /mnt/enterprise || { echo "mount failed."; exit 1; }
echo "Captain's log, stardate 41153.7: the Enterprise is on course." | sudo tee /mnt/enterprise/logbook.txt >/dev/null
echo "Ready: lv-spock (4G) is mounted on /mnt/enterprise. Extend it."
