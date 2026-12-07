#!/bin/bash
# 16_nfs_client_check.sh (RHCSA practice: NFS client task)
# On rhel-2: the NFS server's export /srv/aragorn_share must be mounted on
# /mnt/frodo_mount, read-write, right now AND persistently (an /etc/fstab line
# with the same share and mount point, not read-only, with _netdev and nofail).
# The server address comes from ~/nfs_server.txt (written by the setup script).
# Read-only: changes nothing.

SHARE=/srv/aragorn_share
MNT=/mnt/frodo_mount

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

SERVER=$(head -n1 ~/nfs_server.txt 2>/dev/null | tr -d '[:space:]')
[ -n "$SERVER" ] || SERVER=$(getent ahostsv4 rhel-1 | awk 'NR==1{print $1}')
[ -n "$SERVER" ] || fail "Cannot find the NFS server address (~/nfs_server.txt is missing: run the setup command)."

# Does a source host (IP or name) point to the server?
is_server() {
    [ "$1" = "$SERVER" ] && return 0
    getent ahostsv4 "$1" 2>/dev/null | awk '{print $1}' | grep -qx "$SERVER"
}
# Split "host:/path" and test both parts
src_ok() { is_server "${1%%:*}" && [ "${1#*:}" = "$SHARE" ]; }

# ---- 1. The live mount ----
line=$(findmnt -rn -o TARGET,SOURCE,FSTYPE,OPTIONS "$MNT" 2>/dev/null | tail -n1)
[ -n "$line" ] || fail "Nothing is mounted on $MNT right now."
read -r _ src fstype opts <<< "$line"
case "$fstype" in nfs|nfs4) ;; *) fail "$MNT is mounted, but it is not an NFS mount ($fstype).";; esac
src_ok "$src" || fail "$MNT is mounted from $src, but it should be $SERVER:$SHARE."
echo ",$opts," | grep -q ',rw,' || fail "$MNT is mounted read-only. It must be read-write."
[ -w "$MNT" ] || fail "You cannot write to $MNT as student."
ls "$MNT" >/dev/null 2>&1 || fail "You cannot read $MNT."

# ---- 2. The persistent /etc/fstab line ----
found=""
while read -r fsrc ftgt ftype fopts _; do
    case "$fsrc" in ''|\#*) continue;; esac
    [ "${ftgt%/}" = "$MNT" ] || continue
    found=1
    case "$ftype" in nfs|nfs4) ;; *) fail "The /etc/fstab line for $MNT is not type nfs.";; esac
    src_ok "$fsrc" || fail "The /etc/fstab line for $MNT has the wrong share ($fsrc). Expected $SERVER:$SHARE."
    o=",$fopts,"
    echo "$o" | grep -q ',ro,' && fail "The /etc/fstab line mounts $MNT read-only."
    echo "$o" | grep -q ',_netdev,' || fail "The /etc/fstab line needs the _netdev option."
    echo "$o" | grep -q ',nofail,' || fail "The /etc/fstab line needs the nofail option."
done < /etc/fstab
[ -n "$found" ] || fail "$MNT is mounted, but there is no /etc/fstab line for it, so it will not survive a reboot."

pass
