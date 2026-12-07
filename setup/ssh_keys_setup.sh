#!/bin/bash
# ssh_keys_setup.sh (RHCSA practice) - run on rhel-2 as student
# Creates the throwaway user milhouse (password: thrillho) on rhel-1 with an
# empty ~/.ssh, so no key is authorized yet, and clears any earlier attempt on
# rhel-2 (the key milhouse_key and a "Host mil" entry in ~/.ssh/config).
# Re-running it resets the task. It does not touch sshd, its config, the
# student/root accounts or the student's own key (id_rsa).

USER_NAME=milhouse
USER_PASS=thrillho

if ! ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new rhel-1 "
    id $USER_NAME &>/dev/null || sudo useradd $USER_NAME || exit 1
    echo '$USER_NAME:$USER_PASS' | sudo chpasswd || exit 1
    sudo rm -rf /home/$USER_NAME/.ssh
" </dev/null; then
    echo "Could not set up $USER_NAME on rhel-1 - see the error above."
    exit 1
fi

rm -f "$HOME/.ssh/milhouse_key" "$HOME/.ssh/milhouse_key.pub"

# Drop an earlier "Host mil" block from ~/.ssh/config (up to the next Host line).
CFG="$HOME/.ssh/config"
if [ -f "$CFG" ] && grep -qiE '^[[:space:]]*Host[[:space:]]+mil[[:space:]]*$' "$CFG"; then
    tmp=$(mktemp)
    awk 'BEGIN{skip=0}
         /^[[:space:]]*[Hh]ost[[:space:]]/ { skip = ($0 ~ /^[[:space:]]*[Hh]ost[[:space:]]+mil[[:space:]]*$/) }
         !skip' "$CFG" > "$tmp" && cat "$tmp" > "$CFG"
    rm -f "$tmp"
fi

echo "Setup is complete. Begin your task!"
