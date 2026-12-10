#!/bin/bash
# broken.sh : "Everything Is Broken: Linux Troubleshooting" lab helper
#
# Run on rhel-1 as student (sudo is used inside).
#   broken.sh setup N     break scenario N (1-7) on purpose
#   broken.sh reset N     put scenario N back (N = 1-7, or "all")
#   broken.sh status      show which scenarios are currently broken
#
# Scenarios (each one is independent):
#   1  httpd will not start                  (SELinux port label)
#   2  httpd answers 403 Forbidden           (SELinux file context)
#   3  site works locally, not from rhel-2   (firewalld)
#   4  service and timer do nothing          (systemd)
#   5  /etc/fstab entry fails to mount       (fstab)
#   6  LV is bigger than its file system     (LVM)
#   7  NFS share mounts but cannot be written (UID mismatch; uses rhel-2 as the server)
#
# What this script changes (nothing outside this list):
#   packages : httpd (1-3), firewalld (3), lvm2 (6), nfs-utils (7). Reset leaves them installed.
#   scenarios 1-3 share one httpd, so only ONE of them can be broken at a time.
#   scenarios 5 and 6 use sparse image files under /var/lib/lab-broken attached as loop
#   devices. They never touch vda, vdb or sda. Loop devices do not survive a reboot.
#   scenario 7 also creates a user, a directory and an export on rhel-2, over ssh.
#   /etc/fstab: only lines mounting /mnt/labdata or /mnt/labnfs are added/removed.
#   A backup of the original fstab is kept in /var/lib/lab-broken/fstab.orig.
#
# Safe to run more than once. Does not touch sshd, the network or the default firewall zone.

LAB=/var/lib/lab-broken
STATE=$LAB/state

die()  { echo "ERROR: $*" >&2; exit 1; }
note() { echo "  $*"; }

# ---- guard rails: must be a RHEL-family box, not bchd -----------------------------------
[ -r /etc/redhat-release ] || die "This lab runs on rhel-1 (a RHEL-family system). Run 'ssh rhel-1' first."
sudo -n true 2>/dev/null || die "student needs passwordless sudo here."
sudo mkdir -p "$STATE" || die "cannot create $STATE"

need_pkg() { rpm -q "$1" >/dev/null 2>&1 || { note "installing $1 ..."; sudo dnf install -y "$1" >/dev/null 2>&1 || die "could not install $1"; }; }

mark()   { sudo touch "$STATE/$1"; }
unmark() { sudo rm -f "$STATE/$1"; }
marked() { [ -e "$STATE/$1" ]; }

# ---- shared: scenarios 1-3 all use one httpd; put it in a known-good baseline ----------
httpd_base() {
    need_pkg httpd
    sudo systemctl disable --now httpd >/dev/null 2>&1
    sudo systemctl reset-failed httpd >/dev/null 2>&1
    sudo rm -f /etc/httpd/conf.d/zz-broken.conf
    sudo semanage port -d -t http_port_t -p tcp 8090 >/dev/null 2>&1
    echo "Lab web site: it works!" | sudo tee /var/www/html/index.html >/dev/null
    sudo restorecon -F /var/www/html/index.html
}

httpd_clash() {   # $1 = scenario about to be set up
    for n in 1 2 3; do
        [ "$n" != "$1" ] && marked "s$n" && die "Scenario $n is still broken and shares httpd with scenario $1. Run: $0 reset $n"
    done
}

# ---- scenario 1: SELinux port label --------------------------------------------------------
setup_1() {
    httpd_clash 1; httpd_base
    echo "Listen 8090" | sudo tee /etc/httpd/conf.d/zz-broken.conf >/dev/null
    sudo httpd -t >/dev/null 2>&1 || die "httpd config check failed"
}
reset_1() { httpd_base; }

# ---- scenario 2: SELinux file context ------------------------------------------------------
setup_2() {
    httpd_clash 2; httpd_base
    # The "new home page" is written in root's home and then MOVED into place.
    # mv keeps the file's old SELinux label (admin_home_t).
    echo "Welcome to the NEW home page" | sudo tee /root/newsite.html >/dev/null
    sudo mv -f /root/newsite.html /var/www/html/index.html
    sudo systemctl enable --now httpd >/dev/null 2>&1 || die "httpd did not start"
}
reset_2() { httpd_base; }

# ---- scenario 3: firewalld ---------------------------------------------------------------------
setup_3() {
    httpd_clash 3; httpd_base
    need_pkg firewalld
    sudo systemctl enable --now firewalld >/dev/null 2>&1 || die "firewalld did not start"
    # Safety: never leave this box without ssh.
    sudo firewall-cmd --list-services | grep -qw ssh \
        || die "the default firewalld zone does not allow ssh. Not continuing (you would lock yourself out)."
    sudo firewall-cmd --permanent --remove-service=http >/dev/null 2>&1
    sudo firewall-cmd --reload >/dev/null 2>&1
    sudo firewall-cmd --list-services | grep -qw ssh || die "ssh vanished after reload!"
    sudo systemctl enable --now httpd >/dev/null 2>&1 || die "httpd did not start"
}
reset_3() {
    httpd_base
    if rpm -q firewalld >/dev/null 2>&1; then
        sudo firewall-cmd --permanent --remove-service=http >/dev/null 2>&1
        sudo systemctl disable --now firewalld >/dev/null 2>&1
    fi
}

# ---- scenario 4: systemd service + timer -------------------------------------------------------
setup_4() {
    reset_4
    sudo tee /usr/local/bin/lab-report.sh >/dev/null <<'EOF'
#!/bin/bash
echo "$(date '+%F %T') lab report: all systems nominal" >> /var/log/lab-report.log
EOF
    sudo chmod 644 /usr/local/bin/lab-report.sh          # the fault: not executable
    sudo tee /etc/systemd/system/lab-report.service >/dev/null <<'EOF'
[Unit]
Description=Lab report writer

[Service]
Type=oneshot
ExecStart=/usr/local/bin/lab-report.sh
EOF
    sudo tee /etc/systemd/system/lab-report.timer >/dev/null <<'EOF'
[Unit]
Description=Run the lab report every minute

[Timer]
OnCalendar=*-*-* *:*:00
AccuracySec=1s

[Install]
WantedBy=timers.target
EOF
    sudo systemctl daemon-reload
}
reset_4() {
    sudo systemctl disable --now lab-report.timer >/dev/null 2>&1
    sudo systemctl stop lab-report.service >/dev/null 2>&1
    sudo systemctl reset-failed lab-report.service >/dev/null 2>&1
    sudo rm -f /usr/local/bin/lab-report.sh /etc/systemd/system/lab-report.service \
               /etc/systemd/system/lab-report.timer /var/log/lab-report.log
    sudo systemctl daemon-reload
}

# ---- scenario 5: bad fstab entry -----------------------------------------------------------------
setup_5() {
    reset_5
    need_pkg xfsprogs
    sudo cp -n /etc/fstab "$LAB/fstab.orig"
    sudo truncate -s 512M "$LAB/data.img"
    local loop uuid
    loop=$(sudo losetup --find --show "$LAB/data.img") || die "losetup failed"
    sudo mkfs.xfs -q -L labdata "$loop" || die "mkfs.xfs failed"
    uuid=$(sudo blkid -s UUID -o value "$loop")
    [ -n "$uuid" ] || die "could not read the UUID of $loop"
    sudo mkdir -p /mnt/labdata
    # the fault: the file system on the loop device is XFS, the line says ext4.
    # nofail keeps a bad line from blocking boot. (The loop device itself does not
    # come back after a reboot; that is a limit of the lab, not of fstab.)
    echo "UUID=$uuid /mnt/labdata ext4 defaults,nofail 0 0" | sudo tee -a /etc/fstab >/dev/null
    sudo systemctl daemon-reload
}
reset_5() {
    while findmnt -rn /mnt/labdata >/dev/null 2>&1; do sudo umount /mnt/labdata 2>/dev/null || break; done
    sudo sed -i '\#[[:space:]]/mnt/labdata[[:space:]]#d' /etc/fstab
    sudo systemctl daemon-reload
    for l in $(sudo losetup -j "$LAB/data.img" -O NAME -n 2>/dev/null); do sudo losetup -d "$l"; done
    sudo rm -f "$LAB/data.img"
    sudo rmdir /mnt/labdata 2>/dev/null
    return 0
}

# ---- scenario 6: LV extended, file system not --------------------------------------------------------
setup_6() {
    reset_6
    need_pkg lvm2; need_pkg xfsprogs
    sudo truncate -s 1G "$LAB/lv.img"
    local loop; loop=$(sudo losetup --find --show "$LAB/lv.img") || die "losetup failed"
    sudo pvcreate -y "$loop" >/dev/null     || die "pvcreate failed on $loop"
    sudo vgcreate labvg "$loop" >/dev/null  || die "vgcreate failed"
    sudo lvcreate -y -L 400M -n data labvg >/dev/null || die "lvcreate failed"
    sudo mkfs.xfs -q /dev/labvg/data        || die "mkfs.xfs failed"
    sudo mkdir -p /mnt/lvdata
    sudo mount /dev/labvg/data /mnt/lvdata  || die "mount failed"
    # the fault: grow the LV but forget the file system
    sudo lvextend -L +200M /dev/labvg/data >/dev/null || die "lvextend failed"
}
reset_6() {
    while findmnt -rn /mnt/lvdata >/dev/null 2>&1; do sudo umount /mnt/lvdata 2>/dev/null || break; done
    if rpm -q lvm2 >/dev/null 2>&1; then
        sudo lvremove -f labvg/data >/dev/null 2>&1
        sudo vgremove -f labvg >/dev/null 2>&1
        for l in $(sudo losetup -j "$LAB/lv.img" -O NAME -n 2>/dev/null); do sudo pvremove -ff -y "$l" >/dev/null 2>&1; done
    fi
    for l in $(sudo losetup -j "$LAB/lv.img" -O NAME -n 2>/dev/null); do sudo losetup -d "$l"; done
    sudo rm -f "$LAB/lv.img"
    sudo rmdir /mnt/lvdata 2>/dev/null
    return 0
}

# ---- scenario 7: NFS UID mismatch (server = rhel-2) -------------------------------------------------------
r2_ip() { getent ahostsv4 rhel-2 | awk 'NR==1{print $1}'; }
r2()    { ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 "$(r2_ip)" "$@"; }

setup_7() {
    reset_7
    local R2 ME; R2=$(r2_ip); [ -n "$R2" ] || die "cannot resolve rhel-2"
    ME=$(ip -4 route get "$R2" | grep -oP 'src \K[0-9.]+' | head -1)
    need_pkg nfs-utils
    getent passwd 2001 >/dev/null && die "UID 2001 is already used on this machine"
    # server side (rhel-2): user webdev has UID 2001 there
    r2 "sudo bash -s" <<REMOTE || die "could not set up the NFS server on rhel-2 (is ssh to it working?)"
set -e
rpm -q nfs-utils >/dev/null 2>&1 || dnf install -y nfs-utils >/dev/null
mkdir -p $LAB
systemctl is-active --quiet nfs-server || touch $LAB/nfs-was-off
getent passwd 2001 >/dev/null && { echo "UID 2001 already used on rhel-2" >&2; exit 1; }
getent passwd webdev >/dev/null && { echo "user webdev already exists on rhel-2" >&2; exit 1; }
useradd -u 2001 -M webdev
mkdir -p /srv/labnfs
echo "release notes v1" > /srv/labnfs/notes.txt
chown -R webdev:webdev /srv/labnfs
chmod 755 /srv/labnfs
echo "/srv/labnfs $ME(rw,sync)" > /etc/exports.d/lab-broken.exports
systemctl enable --now nfs-server >/dev/null 2>&1
exportfs -ra
exportfs -v | grep -q labnfs
REMOTE
    # client side (rhel-1): a user with the same NAME but a different UID (the fault)
    getent passwd webdev >/dev/null && die "user webdev already exists on this machine"
    sudo useradd -u 3001 webdev
    sudo mkdir -p /mnt/labnfs
    echo "$R2:/srv/labnfs /mnt/labnfs nfs defaults,_netdev,nofail 0 0" | sudo tee -a /etc/fstab >/dev/null
    sudo systemctl daemon-reload
    sudo mount /mnt/labnfs || die "could not mount the NFS share from $R2"
}
reset_7() {
    while findmnt -rn /mnt/labnfs >/dev/null 2>&1; do sudo umount -l /mnt/labnfs 2>/dev/null || break; done
    sudo sed -i '\#/mnt/labnfs#d' /etc/fstab
    sudo systemctl daemon-reload
    sudo rmdir /mnt/labnfs 2>/dev/null
    # only remove webdev if it is the lab's user (UID 3001 or the fixed 2001), never someone else's
    case "$(getent passwd webdev | cut -d: -f3)" in 3001|2001) sudo userdel -r webdev >/dev/null 2>&1 ;; esac
    if [ -n "$(r2_ip)" ]; then
        r2 "sudo bash -s" <<REMOTE 2>/dev/null || note "(could not reach rhel-2 to clean up the server side)"
rm -f /etc/exports.d/lab-broken.exports
exportfs -ra 2>/dev/null
rm -rf /srv/labnfs
case "\$(getent passwd webdev | cut -d: -f3)" in 2001) userdel -r webdev 2>/dev/null ;; esac
if [ -e $LAB/nfs-was-off ]; then systemctl disable --now nfs-server >/dev/null 2>&1; rm -f $LAB/nfs-was-off; fi
exit 0
REMOTE
    fi
    return 0
}

# ---- front end ----------------------------------------------------------------------------------------------
usage() { echo "Usage: $0 setup N | reset N|all | status    (N = 1-7)"; exit 1; }
valid() { [[ "$1" =~ ^[1-7]$ ]]; }

case "${1:-}" in
  setup)
    valid "${2:-}" || usage
    echo "Breaking scenario $2 ..."
    "setup_$2" && mark "s$2" && echo "Scenario $2 is ready. Go investigate." ;;
  reset)
    if [ "${2:-}" = all ]; then
        for n in 1 2 3 4 5 6 7; do "reset_$n"; unmark "s$n"; done
        echo "All scenarios reset."
    else
        valid "${2:-}" || usage
        "reset_$2"; unmark "s$2"; echo "Scenario $2 reset."
    fi ;;
  status)
    for n in 1 2 3 4 5 6 7; do marked "s$n" && echo "scenario $n: BROKEN (set up)" || echo "scenario $n: clean"; done ;;
  *) usage ;;
esac
