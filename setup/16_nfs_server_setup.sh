#!/bin/bash
# 16_nfs_server_setup.sh (RHCSA practice: NFS client task)
# Run on rhel-2 as student. Builds the NFS SERVER side on rhel-1 over ssh
# (installs nfs-utils, exports /srv/aragorn_share and a decoy /srv/gimli_share
# to rhel-2, starts nfs-server) and resets the CLIENT side on rhel-2
# (unmounts and removes any earlier attempt). The server address is written
# to ~/nfs_server.txt. Safe to re-run. Touches no firewall, sshd or network.

SERVER_NAME=rhel-1
SERVER=$(getent ahostsv4 "$SERVER_NAME" | awk 'NR==1{print $1}')
[ -n "$SERVER" ] || { echo "Cannot resolve $SERVER_NAME" >&2; exit 1; }
CLIENT=$(ip -4 route get "$SERVER" | grep -oP 'src \K[0-9.]+' | head -1)

SSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 $SERVER"

# ---- Server side (rhel-1) ----
$SSH "sudo bash -s" <<REMOTE || { echo "Could not set up the NFS server on $SERVER (is ssh to it working?)" >&2; exit 1; }
set -e
rpm -q nfs-utils >/dev/null 2>&1 || dnf install -y nfs-utils >/dev/null
for d in aragorn_share gimli_share; do
    mkdir -p /srv/\$d
    chown student:student /srv/\$d
    chmod 755 /srv/\$d
done
echo "welcome to aragorn_share" > /srv/aragorn_share/README.txt
chown student:student /srv/aragorn_share/README.txt
mkdir -p /etc/exports.d
cat > /etc/exports.d/rhcsa_nfs_task.exports <<EXP
/srv/aragorn_share $CLIENT(rw,sync)
/srv/gimli_share $CLIENT(rw,sync)
EXP
systemctl enable --now nfs-server >/dev/null 2>&1
exportfs -ra 2>/dev/null || true
exportfs -v | grep -q aragorn_share
REMOTE

# ---- Client side (rhel-2): reset any earlier attempt ----
for m in /mnt/frodo_mount /mnt/frodo; do
    while findmnt -rn "$m" >/dev/null 2>&1; do sudo umount -l "$m" 2>/dev/null || break; done
done
sudo sed -i '\#frodo_mount\|/mnt/frodo \|aragorn_share\|gimli_share#d' /etc/fstab
sudo systemctl daemon-reload
sudo rmdir /mnt/frodo_mount /mnt/frodo 2>/dev/null

echo "$SERVER" > ~/nfs_server.txt
echo "Setup complete! The NFS server is $SERVER (also saved in ~/nfs_server.txt). It exports /srv/aragorn_share to this machine."
