#!/bin/bash
# ssh_server_setup.sh (RHCSA practice) - run on rhel-2 as student
# Resets the SSH server settings the task is about and plants one trap: the
# drop-in /etc/ssh/sshd_config.d/30-legacy.conf sets MaxAuthTries 10. Because
# the first value sshd reads wins, a MaxAuthTries line in a file that sorts
# after 30- (or at the end of sshd_config) is ignored.
# Re-running it undoes an earlier attempt (it restores sshd_config from the
# copy it saves on the first run and removes drop-ins that set the two
# options). It never restarts sshd and never changes the port, root's or
# student's access.

ORIG=/etc/ssh/sshd_config.exam-orig
DROP=/etc/ssh/sshd_config.d

sudo test -f "$ORIG" || sudo cp -p /etc/ssh/sshd_config "$ORIG"
sudo cp -p "$ORIG" /etc/ssh/sshd_config

# Remove earlier attempts: drop-ins (other than the shipped 50-* files) that set either option.
for f in $(sudo ls "$DROP"); do
    case "$f" in 50-cloud-init.conf|50-redhat.conf) continue ;; esac
    if sudo grep -qiE '^[[:space:]]*(PermitRootLogin|MaxAuthTries)[[:space:]]' "$DROP/$f"; then
        sudo rm -f "$DROP/$f"
    fi
done

printf '# Legacy hardening, kept from the old image.\nMaxAuthTries 10\n' | sudo tee "$DROP/30-legacy.conf" >/dev/null
sudo chmod 600 "$DROP/30-legacy.conf"

if ! sudo sshd -t; then
    sudo rm -f "$DROP/30-legacy.conf"
    echo "Setup failed: sshd -t reports an error (see above)."
    exit 1
fi

echo "Setup is complete. Begin your task!"
