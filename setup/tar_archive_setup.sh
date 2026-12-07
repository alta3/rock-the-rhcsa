#!/bin/bash
# tar_archive_setup.sh (RHCSA practice)
# Builds /srv/tar_archive with a small "site" and "logs" tree to be archived,
# an empty restore/ directory, and incoming/reports.tar.xz to be extracted.
# Idempotent: re-running resets everything. Uses only tar, gzip and xz
# (bzip2 is not needed). Run as student; sudo is used for /srv.

B=/srv/tar_archive
sudo rm -rf "$B"
sudo mkdir -p "$B" && sudo chown "$(id -un):$(id -gn)" "$B" || exit 1

mkdir -p "$B/site/css" "$B/logs/old" "$B/backup" "$B/restore" "$B/incoming"
echo '<html><body><h1>Welcome to the archive test</h1></body></html>' > "$B/site/index.html"
echo 'body { color: #224466; }' > "$B/site/css/style.css"
echo 'Deploy notes: version 4.2 released' > "$B/site/notes.txt"
echo 'app started OK' > "$B/logs/app.log"
echo 'error: disk 83% full' > "$B/logs/old/error.log"

# The archive the student must extract into /srv/tar_archive/restore
W=$(mktemp -d)
mkdir -p "$W/reports"
echo 'Q1 revenue: 1200' > "$W/reports/q1.txt"
echo 'Q2 revenue: 1850' > "$W/reports/q2.txt"
echo 'Final review: approved' > "$W/reports/summary.txt"
tar -C "$W" -cJf "$B/incoming/reports.tar.xz" reports
rm -rf "$W"

echo "tar_archive setup ready: work in $B"
