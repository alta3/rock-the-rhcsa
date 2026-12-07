#!/bin/bash
# shell_script_setup.sh (RHCSA practice: write a shell script)
# Creates sample data in /home/student/script_data and removes any earlier
# attempt (/home/student/txtcount.sh). Safe to re-run.

rm -f /home/student/txtcount.sh /home/student/dirreport.sh
rm -rf /home/student/script_data
mkdir -p /home/student/script_data
cd /home/student/script_data || exit 1
printf 'alpha\n' > a.txt
printf 'beta\n' > b.txt
printf 'gamma\n' > c.txt
printf 'log line\n' > notes.log
printf 'readme\n' > readme.md
echo "Setup complete: sample data is in /home/student/script_data"
