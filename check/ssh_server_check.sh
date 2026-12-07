#!/bin/bash
# ssh_server_check.sh (RHCSA practice) - run on rhel-2 as the student
# The configuration sshd really uses (sudo sshd -T, which reads sshd_config and
# every drop-in) must have PermitRootLogin no and MaxAuthTries 3, and must be
# valid (sshd -t). It also insists that sshd is still enabled and still
# listens on port 22, so the task can never lock anyone out.
# Read-only: it changes nothing and never connects to sshd.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

err=$(sudo -n sshd -t 2>&1) || fail "sshd -t reports an error: $(echo "$err" | head -1)"

eff=$(sudo -n sshd -T 2>/dev/null) || fail "sshd -T failed."

root=$(echo "$eff" | awk '$1=="permitrootlogin"{print $2}')
tries=$(echo "$eff" | awk '$1=="maxauthtries"{print $2}')

[ "$root" = "no" ] || fail "PermitRootLogin is '$root' in the configuration sshd uses. It must be 'no'. (sudo sshd -T shows the effective value.)"

if [ "$tries" != "3" ]; then
    fail "MaxAuthTries is '$tries' in the configuration sshd uses. It must be 3. If you already set it, another file that sshd reads earlier overrides yours: the first value wins."
fi

echo "$eff" | awk '$1=="port"{print $2}' | grep -qx 22 || fail "sshd no longer listens on port 22. Keep Port 22."
systemctl is-enabled sshd &>/dev/null || fail "The sshd service is not enabled."
systemctl is-active sshd &>/dev/null  || fail "The sshd service is not running."

pass
