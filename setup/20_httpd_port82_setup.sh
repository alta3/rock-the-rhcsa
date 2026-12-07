#!/bin/bash
# 20_httpd_port82_setup.sh (RHCSA practice: SELinux Port, httpd on 82)
# Installs httpd, makes it listen on port 82 (not 80), creates the page and
# tries to start it. With SELinux enforcing, httpd is not allowed to bind
# port 82, so the start fails: that is the problem to solve.
# Idempotent: removes an earlier attempt first (the port label, the service state).

sudo dnf install -y httpd policycoreutils-python-utils >/dev/null 2>&1 || { echo "dnf install failed"; exit 1; }

sudo systemctl stop httpd 2>/dev/null
sudo systemctl disable httpd >/dev/null 2>&1
sudo setenforce 1 2>/dev/null
sudo sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config
# Forget any earlier local label on port 82 (any type, tcp or udp)
sudo semanage port -l -C | awk 'NR>1 && $0 ~ /(^|[ ,])82(,|$)/ {print $1, $2}' | while read -r t p; do
    sudo semanage port -d -t "$t" -p "$p" 82 >/dev/null 2>&1
done

sudo sed -i -E 's/^Listen .*/Listen 82/' /etc/httpd/conf/httpd.conf
echo "Wubba Lubba Dub Dub!" | sudo tee /var/www/html/index.html >/dev/null
sudo restorecon /var/www/html/index.html

sudo systemctl enable httpd >/dev/null 2>&1
sudo systemctl start httpd >/dev/null 2>&1   # fails on purpose

echo "Setup complete! httpd is installed and set to Listen 82, but it is not running."
