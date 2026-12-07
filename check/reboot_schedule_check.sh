#!/bin/bash
# reboot_schedule_check.sh (RHCSA practice)
# A REBOOT (not a power-off) must be scheduled 60 minutes from now with the
# wall message "Kernel update". Reads /run/systemd/shutdown/scheduled
# (USEC, MODE, WALL_MESSAGE). Accepts 30-65 minutes ahead so the check can be
# run a few minutes later. Read-only: changes nothing.

WANT_MSG="Kernel update"
FILE=/run/systemd/shutdown/scheduled

pass() { echo -e "\e[32mSUCCESS!\e[0m"; echo "Now cancel it with: sudo shutdown -c"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

if [ ! -e "$FILE" ]; then
    show=$(shutdown --show 2>&1 | head -1)
    fail "no shutdown or reboot is scheduled (shutdown --show says: $show)"
fi

data=$(sudo cat "$FILE" 2>/dev/null) || fail "cannot read $FILE."
field() { printf '%s\n' "$data" | sed -n "s/^$1=//p" | head -1; }
mode=$(field MODE); usec=$(field USEC); msg=$(field WALL_MESSAGE)

case "$mode" in
    reboot) ;;
    poweroff|halt|kexec) fail "a $mode is scheduled, not a reboot. Cancel it with 'sudo shutdown -c' and schedule a reboot (shutdown -r)." ;;
    *) fail "the scheduled action is '${mode:-unknown}', not a reboot." ;;
esac

[[ "$usec" =~ ^[0-9]+$ ]] || fail "cannot read the scheduled time."
mins=$(( (usec/1000000 - $(date +%s)) / 60 ))
[ "$mins" -ge 30 ] || fail "the reboot is only about $mins minutes away. It should be 60 minutes from when you scheduled it."
[ "$mins" -le 65 ] || fail "the reboot is about $mins minutes away. It should be 60 minutes from now."

[ "$msg" = "$WANT_MSG" ] || fail "the wall message is '${msg:-none}', not '$WANT_MSG'."

pass
