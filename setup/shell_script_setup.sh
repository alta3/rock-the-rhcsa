#!/bin/bash
# shell_script_setup.sh (RHCSA practice)
# Creates sample data in /home/student/script_data for the "Write a Shell Script"
# task and removes any earlier attempt (/home/student/dirreport.sh). Safe to re-run.

rm -f /home/student/dirreport.sh
rm -rf /home/student/script_data
mkdir -p /home/student/script_data/archive
cd /home/student/script_data || exit 1
printf 'alpha\nbeta\ngamma\n' > a.txt
printf 'one\ntwo\n' > b.log
printf 'only line\n' > c.conf
: > empty.dat
printf 'x\ny\nz\nw\nv\nu\n' > "zeta report.txt"
printf 'hidden\n' > .hidden
printf 'inside\n' > archive/old.txt
echo "Setup complete: sample data is in /home/student/script_data"
