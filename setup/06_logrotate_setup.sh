#!/bin/bash
# 06_logrotate_setup.sh (RHCSA practice)
# Creates the log file the logrotate task asks the student to rotate:
# /var/log/shopapp/shop.log (root-owned, with some lines in it).
# Idempotent: re-running removes any earlier answer (/etc/logrotate.d/shopapp)
# and the old rotated copies, then starts fresh.

sudo rm -f /etc/logrotate.d/shopapp
sudo rm -rf /var/log/shopapp
sudo sed -i '/shopapp/d' /var/lib/logrotate/logrotate.status 2>/dev/null
sudo mkdir -p /var/log/shopapp
for i in 1 2 3 4 5 6 7 8; do
    echo "$(date '+%F %T') shopapp order $i processed"
done | sudo tee /var/log/shopapp/shop.log >/dev/null
sudo chown root:root /var/log/shopapp /var/log/shopapp/shop.log
sudo chmod 755 /var/log/shopapp
sudo chmod 644 /var/log/shopapp/shop.log
sudo restorecon -R /var/log/shopapp 2>/dev/null
echo "Setup complete: /var/log/shopapp/shop.log is ready."
