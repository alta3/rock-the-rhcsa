#!/bin/bash
# 20_httpd_port82_check.sh (RHCSA practice: SELinux Port, httpd on 82)
# httpd must be running and enabled, listening on 82 and serving the page;
# SELinux must still be enforcing (now and in /etc/selinux/config); and
# tcp port 82 must carry the http_port_t label persistently (semanage).
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

# SELinux must not be switched off or loosened to get the service running
[ "$(getenforce)" = "Enforcing" ] || fail "SELinux is not in Enforcing mode. Fix the problem, don't turn SELinux down."
cfg=$(sudo awk -F= '/^SELINUX=/{v=$2} END{print v}' /etc/selinux/config)
[ "$cfg" = "enforcing" ] || fail "SELINUX in /etc/selinux/config is '$cfg', not enforcing."

rpm -q httpd &>/dev/null || fail "httpd is not installed."

# The port must still be 82 (not moved to another port)
sudo grep -qE '^Listen[[:space:]]+82[[:space:]]*$' /etc/httpd/conf/httpd.conf \
    || fail "httpd.conf no longer has 'Listen 82'. The service has to run on port 82."

systemctl is-active --quiet httpd || fail "httpd is not running. Look at systemctl status httpd and at the SELinux denials."
systemctl is-enabled --quiet httpd || fail "httpd is not enabled to start at boot."

sudo ss -tlnH 'sport = :82' | grep -q . || fail "Nothing is listening on tcp port 82."

# Persistent SELinux port label (semanage keeps it across reboots)
labels=$(sudo semanage port -l | awk '$2=="tcp"{ $1=$1; print }' | grep -E '(^| |,)82(,|$)' | awk '{print $1}')
if ! echo "$labels" | grep -qx http_port_t; then
    if [ -z "$labels" ]; then
        fail "Port 82/tcp has no SELinux port label that allows httpd. Look at 'semanage port -l'."
    fi
    fail "Port 82/tcp is labelled '$(echo $labels)'; httpd's own ports use http_port_t."
fi

curl -s --max-time 5 localhost:82 | grep -q "Wubba Lubba Dub Dub!" \
    || fail "curl localhost:82 does not return the expected text."

pass
