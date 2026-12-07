#!/bin/bash
# systemd_timer_setup.sh (RHCSA practice)
# Creates the script /usr/local/bin/datestamp.sh (appends the date to
# /var/log/datestamp.log) and removes any earlier datestamp units and log,
# so the task starts clean. Safe to re-run.

sudo systemctl disable --now datestamp.timer >/dev/null 2>&1
sudo systemctl stop datestamp.service >/dev/null 2>&1
sudo rm -f /etc/systemd/system/datestamp.service /etc/systemd/system/datestamp.timer \
    /etc/systemd/system/timers.target.wants/datestamp.timer \
    /usr/lib/systemd/system/datestamp.service /usr/lib/systemd/system/datestamp.timer \
    /var/log/datestamp.log
sudo rm -rf /var/lib/systemd/timers/stamp-datestamp.timer
sudo systemctl daemon-reload
sudo systemctl reset-failed datestamp.service datestamp.timer >/dev/null 2>&1

sudo tee /usr/local/bin/datestamp.sh >/dev/null <<'SCRIPT'
#!/bin/bash
echo "datestamp: $(date)" >> /var/log/datestamp.log
SCRIPT
sudo chmod 755 /usr/local/bin/datestamp.sh

echo "Setup complete: /usr/local/bin/datestamp.sh is ready."
