#!/bin/bash
# 06_logrotate_check.sh (RHCSA practice)
# /var/log/shopapp/shop.log must be rotated daily, keep 5 rotations, and be
# compressed, as logrotate itself sees the configuration (/etc/logrotate.conf
# plus everything it includes), so comments, other logs' settings, a typo or
# a file in the wrong directory cannot fool it.
#   1. logrotate -d on the real config: no errors (typos, duplicate entries)
#      and /var/log/shopapp/shop.log must be handled by some block.
#   2. The same config is replayed on a throw-away copy of the log in a temp
#      directory (logrotate -d, a dry run: nothing is rotated), so the answer
#      does not depend on whether the real log is empty or was already rotated.
#      Frequency and rotation count come from "rotating pattern:", compression
#      from the gzip steps of a forced dry-run.
# Read-only for the real system: only a temp directory is created and removed.

LOG=/var/log/shopapp/shop.log

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

command -v logrotate >/dev/null || fail "logrotate is not installed."

# 1. The real configuration
real=$(sudo logrotate -d /etc/logrotate.conf 2>&1)
err=$(echo "$real" | grep -m1 '^error:')
[ -z "$err" ] || fail "logrotate reports a problem in the configuration: $err"
echo "$real" | grep -qF "considering log $LOG" \
    || fail "logrotate does not handle $LOG. Is the rule in /etc/logrotate.d/ (or /etc/logrotate.conf) and does it name the file?"

# 2. Replay in a sandbox
tmp=$(sudo mktemp -d) || fail "could not create a temp directory."
trap 'sudo rm -rf "$tmp"' EXIT
# dateext/dateformat only change the rotated file names; drop them in the copy so
# a delaycompress answer can still be told apart from nocompress by its .gz steps.
NODATE='/^[[:space:]]*date\(ext\|format\|yesterday\)\b/d'
sudo mkdir -p "$tmp/log" "$tmp/d"
echo "check line" | sudo tee "$tmp/log/shop.log" >/dev/null
for f in /etc/logrotate.d/*; do
    [ -f "$f" ] && grep -q '/var/log/shopapp' "$f" && sudo sed -e "s#/var/log/shopapp#$tmp/log#g" -e "$NODATE" "$f" | sudo tee "$tmp/d/$(basename "$f")" >/dev/null
done
sudo sed -e "$NODATE" -e "s#/var/log/shopapp#$tmp/log#g" -e "s#^[[:space:]]*include[[:space:]]\+/etc/logrotate.d/\?[[:space:]]*\$#include $tmp/d#" \
    /etc/logrotate.conf | sudo tee "$tmp/logrotate.conf" >/dev/null

sudo touch "$tmp/state"
sb() { sudo logrotate -d "$@" -s "$tmp/state" "$tmp/logrotate.conf" 2>&1; }
plain=$(sb)
forced=$(sb -f)
echo "$plain" | grep -q '^error:' && fail "logrotate reports an error: $(echo "$plain" | grep -m1 '^error:')"

block=$(echo "$plain" | awk -v RS= -v L="considering log $tmp/log/shop.log" 'index($0, L) {print; exit}')
[ -n "$block" ] || fail "logrotate does not pick up the rule for $LOG."
line=$(echo "$block" | grep -m1 '^rotating pattern:')

echo "$line" | grep -q 'after 1 days' \
    || fail "$LOG is not rotated daily (logrotate sees: $(echo "$line" | sed "s/^rotating pattern: [^ ]*  //")). Use the daily directive."
echo "$line" | grep -q '(5 rotations)' \
    || fail "$LOG does not keep 5 rotations (logrotate sees: $(echo "$line" | sed "s/^rotating pattern: [^ ]*  //"))."

fblock=$(echo "$forced" | awk -v RS= -v L="considering log $tmp/log/shop.log" 'index($0, L) {print; exit}')
echo "$fblock" | grep -Eq 'compressing log with:|shop\.log\.[0-9]+\.gz' \
    || fail "$LOG is not compressed when rotated (is compress missing, commented out, or cancelled by nocompress?)."

pass
