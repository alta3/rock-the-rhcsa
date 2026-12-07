#!/bin/bash
# vfat_label_check.sh (RHCSA practice)
# /dev/vdb1 must be a VFAT file system labeled exactly SHARE, mounted now on
# /mnt/share, with an /etc/fstab line that mounts it by LABEL=SHARE at boot
# (findmnt --verify clean), and the fstab options must let user "student"
# create files (uid/gid/umask). Read-only: changes nothing on the box.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

MP=/mnt/share
dev=$(sudo blkid -L SHARE 2>/dev/null | head -n1)
if [ -z "$dev" ]; then
    cur=$(sudo blkid -s LABEL -o value /dev/vdb1 2>/dev/null)
    type=$(sudo blkid -s TYPE -o value /dev/vdb1 2>/dev/null)
    [ -n "$type" ] || fail "/dev/vdb1 has no file system yet."
    fail "No file system has the label SHARE (case matters). /dev/vdb1 is $type with label '${cur:-none}'."
fi
case "$dev" in /dev/vdb*) ;; *) fail "SHARE is on $dev, not on the vdb partition." ;; esac
type=$(sudo blkid -s TYPE -o value "$dev")
[ "$type" = vfat ] || fail "$dev is $type, not vfat."

# live mount
src=$(findmnt -rn -o SOURCE "$MP" 2>/dev/null)
[ -n "$src" ] || fail "Nothing is mounted on $MP."
[ "$(readlink -f "$src")" = "$(readlink -f "$dev")" ] || fail "$MP is mounted from $src, not from $dev."
[ "$(findmnt -rn -o FSTYPE "$MP")" = vfat ] || fail "$MP is not a vfat mount."
sudo -u student test -w "$MP" || fail "User student cannot write to $MP (VFAT needs uid/gid/umask mount options)."

# fstab: every uncommented line for /mnt/share
lines=$(awk '$0 !~ /^[[:space:]]*(#|$)/ && ($2=="/mnt/share" || $2=="/mnt/share/")' /etc/fstab)
[ -n "$lines" ] || fail "No /etc/fstab line for $MP, so it will not be mounted at boot."
bad=$(echo "$lines" | awk '$1!="LABEL=SHARE" && $1!="LABEL=\"SHARE\""')
if [ -n "$bad" ]; then
    echo "$bad" | grep -q '^LABEL=' && fail "The fstab line uses '$(echo "$bad" | awk 'NR==1{print $1}')': the label is SHARE (case matters)."
    fail "The /etc/fstab line for $MP must use LABEL=SHARE, not '$(echo "$bad" | awk 'NR==1{print $1}')'."
fi
line=$(echo "$lines" | head -n1)
fstype=$(echo "$line" | awk '{print $3}')
case "$fstype" in vfat|auto) ;; *) fail "The fstab line has file system type '$fstype', not vfat." ;; esac
opts=$(echo "$line" | awk '{print $4}')

# findmnt --verify on just that line
tmp=$(mktemp); echo "$line" > "$tmp"
vout=$(findmnt --verify --tab-file "$tmp" 2>&1); rm -f "$tmp"
echo "$vout" | grep -q '\[E\]' && fail "findmnt --verify reports an error for the fstab line: $(echo "$vout" | grep '\[E\]' | head -n1 | sed 's/^ *//')"

# can the fstab options (not just a hand mount) make it writable for student?
uid=$(id -u student); gid=$(id -g student)
getid() { v=$1; kind=$2; [[ $v =~ ^[0-9]+$ ]] && { echo "$v"; return; }
          [ "$kind" = u ] && id -u "$v" 2>/dev/null || getent group "$v" 2>/dev/null | cut -d: -f3; }
ouid=0; ogid=0; mask=022
IFS=, read -ra o <<< "$opts"
for x in "${o[@]}"; do
    case "$x" in
        uid=*)   ouid=$(getid "${x#uid=}" u) ;;
        gid=*)   ogid=$(getid "${x#gid=}" g) ;;
        umask=*) mask=${x#umask=} ;;
        dmask=*) dmask=${x#dmask=} ;;
    esac
done
dmask=${dmask:-$mask}
d=$(printf '%03o' $((8#$dmask & 8#777)))
od=${d:0:1}; gd=${d:1:1}; xd=${d:2:1}
ok=0
[ "$ouid" = "$uid" ] && [ $((od & 2)) -eq 0 ] && ok=1
[ "$ogid" = "$gid" ] && [ $((gd & 2)) -eq 0 ] && ok=1
[ $((xd & 2)) -eq 0 ] && ok=1
[ $ok -eq 1 ] || fail "The fstab options ($opts) would not let student write after a reboot: add uid=, gid= and umask=."

pass
