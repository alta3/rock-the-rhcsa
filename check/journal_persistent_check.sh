#!/bin/bash
# journal_persistent_check.sh (RHCSA practice)
# The journal must be persistent: the EFFECTIVE journald configuration
# (main file plus drop-ins, as systemd-analyze cat-config reads it) says
# Storage=persistent (or Storage=auto with /var/log/journal present),
# /var/log/journal exists, systemd-journald is active, and the RUNNING journald
# really writes its system.journal under /var/log/journal (so a config edit
# without a restart fails). Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

systemctl is-active --quiet systemd-journald || fail "systemd-journald is not running."

# Effective value: the last uncommented Storage= line in the combined config wins.
storage=$(systemd-analyze cat-config systemd/journald.conf 2>/dev/null \
    | sed -n 's/^[[:space:]]*Storage[[:space:]]*=[[:space:]]*//p' | tail -n 1 | sed 's/[[:space:]]*$//')
storage=${storage:-auto}

case "$storage" in
    persistent) ;;
    auto)       sudo test -d /var/log/journal || fail "Storage=auto only keeps logs on disk if /var/log/journal exists, and it doesn't." ;;
    volatile)   fail "The effective setting is still Storage=volatile. Run: systemd-analyze cat-config systemd/journald.conf, and find which file sets it." ;;
    none)       fail "The effective setting is Storage=none: the journal keeps nothing." ;;
    *)          fail "The effective setting is Storage=$storage, which is not valid. Check the spelling." ;;
esac

sudo test -d /var/log/journal || fail "/var/log/journal does not exist."

pid=$(systemctl show -p MainPID --value systemd-journald)
if ! sudo ls -l /proc/"$pid"/fd 2>/dev/null | grep -q '/var/log/journal/.*/system\.journal'; then
    fail "The configuration is right, but the running journald is not writing to /var/log/journal yet. Did you restart systemd-journald?"
fi

pass
