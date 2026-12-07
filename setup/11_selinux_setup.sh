#!/bin/bash
# 11_selinux_setup.sh (RHCSA practice)
# Starting state for the "SELinux Enforce" task: SELinux is permissive both
# in /etc/selinux/config (next boot) and right now (running system).
# Idempotent: safe to run again.

[ "$(getenforce)" = "Disabled" ] && { echo "SELinux is disabled on this system; the task cannot be set up."; exit 1; }

# Replace the active SELINUX= line (leave the comments alone).
sudo sed -i -E 's/^[[:space:]]*SELINUX=.*/SELINUX=permissive/' /etc/selinux/config
grep -q '^SELINUX=permissive' /etc/selinux/config || echo 'SELINUX=permissive' | sudo tee -a /etc/selinux/config >/dev/null
sudo setenforce 0

echo "Setup complete: SELinux is permissive now and in /etc/selinux/config."
