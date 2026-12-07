#!/bin/bash
# 12_selinux_context_setup.sh (RHCSA practice: persistent SELinux file contexts)
# Creates /srv/webroot (index.html, images/logo.txt) with the WRONG SELinux type
# (default_t) and no fcontext rule for it. The student must give the whole tree
# httpd_sys_content_t persistently.
# Idempotent: re-running removes any earlier answer (local fcontext rules for
# /srv/webroot) and recreates the tree.

# Remove local fcontext rules whose path starts with /srv/webroot
sudo semanage fcontext -l -C -n 2>/dev/null | awk '$1 ~ /^\/srv\/webroot/ {print $1}' | while read -r spec; do
    sudo semanage fcontext -d "$spec" >/dev/null 2>&1
done

sudo rm -rf /srv/webroot
sudo mkdir -p /srv/webroot/images
echo "<h1>Welcome</h1>" | sudo tee /srv/webroot/index.html >/dev/null
echo "logo placeholder" | sudo tee /srv/webroot/images/logo.txt >/dev/null
sudo chcon -R -t default_t /srv/webroot

echo "Setup complete! /srv/webroot is ready."
