#!/bin/bash
# 12_selinux_context_check.sh (RHCSA practice)
# Everything under /srv/webroot must have the type httpd_sys_content_t now, AND
# that type must be the policy default (a persistent semanage fcontext rule),
# including for files created later. chcon alone is rejected because restorecon
# would undo it. Read-only: changes nothing.

DIR=/srv/webroot
WANT=httpd_sys_content_t

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

sudo test -d "$DIR" || fail "$DIR does not exist (run the setup script again)."

# 1. Current labels: the directory and everything in it
bad=$(sudo find "$DIR" -exec stat -c '%C|%n' {} + | awk -F'|' -v w="$WANT" '{split($1,c,":"); if (c[3]!=w) {print $2" is "c[3]; exit}}')
[ -z "$bad" ] || fail "Wrong type now: $bad (expected $WANT)."

# 2. Persistence: a relabel (restorecon) must not change anything
change=$(sudo restorecon -n -v -R "$DIR" 2>&1)
if [ -n "$change" ]; then
    echo "$change" | head -1 | grep -q "^Would relabel" || fail "restorecon reported: $(echo "$change" | head -1)"
    fail "Not persistent: restorecon would reset a label ($(echo "$change" | head -1 | sed 's/^Would relabel //')). Add a semanage fcontext rule."
fi

# 3. Files and directories created later must get the type too
for p in "$DIR/zz_new_file.html" "$DIR/images/zz_new_file.png" "$DIR/zz_newdir/zz_deep/file.txt"; do
    t=$(sudo matchpathcon -n "$p" 2>/dev/null | cut -d: -f3)
    [ "$t" = "$WANT" ] || fail "The default type for a new file like $p would be '${t:-unknown}', not $WANT. The rule must cover the directory and everything under it."
done

pass
