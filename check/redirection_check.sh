#!/bin/bash
# redirection_check.sh (RHCSA practice)
# Checks the files in ~/redir_lab created with redirection from scan.sh:
# found.txt (stdout), errors.txt (stderr), combined.log (both), quiet.txt,
# audit.log (appended), sorted.txt, count.txt. Read-only.

D="$HOME/redir_lab"

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

[ -x "$D/scan.sh" ] || fail "$D/scan.sh is missing. Run the setup script again."

# Expected content (fixed order), written out literally.
FOUND=$'OK cherry\nOK apple\nOK fig\nOK banana'
ERRS=$'ERROR durian missing\nERROR elderberry missing'
BOTH=$'OK cherry\nOK apple\nERROR durian missing\nOK fig\nERROR elderberry missing\nOK banana'
SORTED=$'OK apple\nOK banana\nOK cherry\nOK fig'

# Compare a file with expected text, ignoring trailing blank lines.
same() { [ -f "$1" ] && [ "$(cat "$1")" = "$2" ]; }

same "$D/found.txt" "$FOUND" || fail "found.txt must hold only the normal output of scan.sh (the four OK lines, in order)."
same "$D/errors.txt" "$ERRS" || fail "errors.txt must hold only the error messages of scan.sh (the two ERROR lines)."
same "$D/combined.log" "$BOTH" || fail "combined.log must hold both streams in the order scan.sh produced them (6 lines). Is 2>&1 placed after the > redirection?"
same "$D/quiet.txt" "$FOUND" || fail "quiet.txt must hold only the four OK lines (errors discarded, not saved)."
same "$D/audit.log" $'audit started\nscan complete' || fail "audit.log must be the original line 'audit started' followed by one appended line 'scan complete'."
same "$D/sorted.txt" "$SORTED" || fail "sorted.txt must hold the OK lines from found.txt sorted alphabetically."
[ -f "$D/count.txt" ] || fail "count.txt not found in $D."
n=$(tr -d "[:space:]" < "$D/count.txt")
[ "$n" = "2" ] || fail "count.txt must contain the number of ERROR lines in errors.txt (2), nothing else."
grep -q '^[[:space:]]*[0-9]*[[:space:]]*$' "$D/count.txt" || fail "count.txt must contain only the number."

pass
