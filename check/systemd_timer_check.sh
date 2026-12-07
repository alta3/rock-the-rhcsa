#!/bin/bash
# systemd_timer_check.sh (RHCSA practice)
# datestamp.service runs /usr/local/bin/datestamp.sh; datestamp.timer fires it
# daily at 03:15 (Persistent=true) and is enabled and active. Both units live
# in /etc/systemd/system, are loaded (daemon-reload done), and the service was
# run at least once successfully. Read-only: changes nothing.

SVC=datestamp.service
TMR=datestamp.timer
SCRIPT=/usr/local/bin/datestamp.sh
LOG=/var/log/datestamp.log
WANT_CAL='*-*-* 03:15:00'

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }
prop() { systemctl show -P "$2" "$1" 2>/dev/null; }

for u in $SVC $TMR; do
    [ -f "/etc/systemd/system/$u" ] || fail "/etc/systemd/system/$u does not exist (unit files belong in /etc/systemd/system)."
    [ "$(prop $u FragmentPath)" = "/etc/systemd/system/$u" ] || fail "$u is not loaded from /etc/systemd/system. Did you run daemon-reload?"
    [ "$(prop $u LoadState)" = loaded ] || fail "$u is not loaded. Did you run systemctl daemon-reload?"
    [ "$(prop $u NeedDaemonReload)" = no ] || fail "$u has changed on disk since systemd loaded it. Run systemctl daemon-reload."
done

[ "$(systemctl is-enabled $TMR 2>/dev/null)" = enabled ] || fail "$TMR is not enabled, so it won't start at boot (use systemctl enable, and check [Install] WantedBy=timers.target)."
[ "$(systemctl is-active $TMR 2>/dev/null)" = active ] || fail "$TMR is not active (running). Start it with systemctl start, or use enable --now."
[ "$(prop $TMR Unit)" = "$SVC" ] || fail "$TMR does not trigger $SVC."

# Schedule: exactly one OnCalendar, equal to the wanted one after normalising.
cals=$(prop $TMR TimersCalendar | grep -o 'OnCalendar=[^;]*' | sed 's/^OnCalendar=//; s/ *$//')
n=$(printf '%s\n' "$cals" | grep -c .)
[ "$n" -ge 1 ] || fail "$TMR has no OnCalendar= schedule."
[ "$n" -eq 1 ] || fail "$TMR has $n OnCalendar= lines; it should have exactly one."
[ -z "$(prop $TMR TimersMonotonic)" ] || fail "$TMR also has a monotonic timer (OnBootSec=/OnUnitActiveSec=...); it should only use OnCalendar=."
norm() { systemd-analyze calendar "$1" 2>/dev/null | sed -n 's/^ *Normalized form: *//p'; }
have=$(norm "$cals")
want=$(norm "$WANT_CAL")
[ -n "$have" ] && [ "$have" = "$want" ] || fail "Schedule is '${have:-invalid}', but it should run every day at 03:15 ($want)."
[ "$(prop $TMR Persistent)" = yes ] || fail "$TMR does not have Persistent=true."

# Service: runs the script, and has been run (started once by hand).
exe=$(prop $SVC ExecStart)
case "$exe" in *"$SCRIPT"*) ;; *) fail "$SVC does not run $SCRIPT." ;; esac
[ -n "$(prop $SVC ExecMainStartTimestamp)" ] || fail "$SVC has not been run yet. Run it once with systemctl start to test it."
[ "$(prop $SVC Result)" = success ] || fail "The last run of $SVC failed (Result=$(prop $SVC Result)). Check journalctl -u $SVC."
[ "$(prop $SVC ExecMainStatus)" = 0 ] || fail "The last run of $SVC exited with status $(prop $SVC ExecMainStatus)."
sudo grep -q 'datestamp' "$LOG" 2>/dev/null || fail "$LOG has no datestamp line. The service didn't write the log."

pass
