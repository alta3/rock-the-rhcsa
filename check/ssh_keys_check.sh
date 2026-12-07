#!/bin/bash
# ssh_keys_check.sh (RHCSA practice) - run on rhel-2 as the student
# 1. ~/.ssh/milhouse_key (no passphrase) and its .pub exist.
# 2. That key alone logs in to milhouse@rhel-1 with no password.
# 3. ~/.ssh/config has a "Host mil" entry, so plain `ssh mil` logs in as
#    milhouse on rhel-1 with that key.
# Changes nothing: it doesn't even save rhel-1's host key to known_hosts.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

KEY="$HOME/.ssh/milhouse_key"

[ -f "$KEY" ]     || fail "The private key $KEY does not exist."
[ -f "$KEY.pub" ] || fail "The public key $KEY.pub does not exist."

# An empty passphrase must unlock the key (this only reads the file).
ssh-keygen -y -P '' -f "$KEY" &>/dev/null || fail "The key $KEY has a passphrase (or is not a valid key). It must have none."

# Never ask a question, never use a password, an agent or another key, never hang.
OPTS=(-o IdentitiesOnly=yes -o IdentityAgent=none
      -o BatchMode=yes -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no
      -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no -o LogLevel=ERROR
      -o ConnectTimeout=10)

timeout 30 ssh -i "$KEY" "${OPTS[@]}" milhouse@rhel-1 true </dev/null &>/dev/null \
    || fail "Logging in to milhouse@rhel-1 with $KEY did not work without a password. Is the public key installed for milhouse (with the right permissions) on rhel-1?"

# The ~/.ssh/config entry: no -i, no user name. (Command-line -o options only
# switch off questions; the Host entry must supply the user, host and key.)
resolved=$(ssh -G mil 2>/dev/null)
echo "$resolved" | grep -qiE '^user milhouse$' \
    || fail "~/.ssh/config has no 'Host mil' entry with 'User milhouse'."
echo "$resolved" | grep -qiE '^identityfile .*milhouse_key$' \
    || fail "The 'Host mil' entry does not use IdentityFile ~/.ssh/milhouse_key."

timeout 30 ssh -o IdentityAgent=none -o BatchMode=yes -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
    -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no -o LogLevel=ERROR -o ConnectTimeout=10 \
    mil 'test "$(id -un)" = milhouse && test "$(hostname -s)" = rhel-1' </dev/null &>/dev/null \
    || fail "'ssh mil' does not log you in as milhouse on rhel-1. Check HostName (rhel-1), User and IdentityFile in the 'Host mil' entry."

pass
