#!/bin/bash
# 05_journalctl_check.sh (RHCSA practice)
# /home/student/sshd-boot.txt must hold the journal messages of the sshd unit
# from the CURRENT boot in the default (short) format. The file is compared with
# what `sudo journalctl -u sshd -b` prints now:
#   - every line of the file must also be in the fresh output (rejects other
#     units, previous boots, a plain `journalctl > file`, other -o formats,
#     edited or invented lines); lines logged AFTER the export are fine;
#   - the file must hold at least 90% of the fresh unit lines (rejects a
#     truncated or filtered-down export) and not more than the fresh count
#     plus a few lines (rejects a file appended twice).
# `-b`, `-b 0`, `--no-pager`, `-u sshd`, `-u sshd.service`, `>` and `| tee` all pass.
# Read-only: changes nothing.

FILE=/home/student/sshd-boot.txt

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

[ -f "$FILE" ] || fail "$FILE does not exist."
[ -s "$FILE" ] || fail "$FILE is empty. Did you run journalctl without sudo? A regular user cannot read the sshd messages."

fresh=$(mktemp) ; mine=$(mktemp)
trap 'rm -f "$fresh" "$mine"' EXIT

sudo journalctl --no-pager -u sshd.service -b 2>/dev/null | grep -v '^-- ' > "$fresh"
grep -v '^-- ' "$FILE" > "$mine"

nf=$(wc -l < "$fresh"); nm=$(wc -l < "$mine")
[ "$nf" -gt 0 ] || fail "journalctl returned no sshd messages for this boot; nothing to compare with."
[ "$nm" -gt 0 ]  || fail "$FILE has no log messages in it (\"-- No entries --\" or only headers). Without sudo you only see your own messages; with a filter that is too strict there is nothing left. Check your journalctl options."

# Lines of the file that are not in the fresh output.
bad=$(awk 'NR==FNR { seen[$0]=1; next } !($0 in seen) { n++; if (!ex) ex=$0 } END { print n+0 "|" ex }' "$fresh" "$mine")
nbad=${bad%%|*}; example=${bad#*|}
if [ "$nbad" -gt 0 ]; then
    fail "$nbad line(s) in $FILE are not sshd messages from the current boot in the default format. For example: ${example:0:100}"
fi

[ "$nm" -ge $(( nf * 9 / 10 )) ] || fail "$FILE has $nm lines but the sshd unit has $nf for this boot. Is the export complete?"
[ "$nm" -le $(( nf + 5 )) ] || fail "$FILE has more lines ($nm) than the sshd unit has for this boot ($nf). Did you append twice?"

pass
