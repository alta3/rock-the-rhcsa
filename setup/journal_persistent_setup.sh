#!/bin/bash
# journal_persistent_setup.sh (RHCSA practice)
# Makes the systemd journal volatile (memory only) so the task has something
# to fix: writes a drop-in with Storage=volatile and restarts systemd-journald.
# Nothing is deleted: the logs already stored in /var/log/journal stay on disk.
# Idempotent: re-running just rewrites the same drop-in.

sudo mkdir -p /etc/systemd/journald.conf.d
printf '[Journal]\nStorage=volatile\n' | sudo tee /etc/systemd/journald.conf.d/50-rhcsa-volatile.conf >/dev/null
sudo systemctl restart systemd-journald
echo "Ready: journald on this machine now keeps its logs in memory only (they are lost at reboot)."
