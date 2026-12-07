#!/bin/bash
# tar_archive_check.sh (RHCSA practice)
# Checks (read-only):
#  1. /srv/tar_archive/backup/site.tar.xz  is really xz-compressed and holds the
#     site/ directory (index.html, css/style.css, notes.txt) with the right content.
#  2. /srv/tar_archive/backup/logs.tar.gz  is really gzip-compressed and holds the
#     logs/ directory (app.log, old/error.log) with the right content.
#  3. incoming/reports.tar.xz was extracted into /srv/tar_archive/restore, giving
#     restore/reports/{q1,q2,summary}.txt with the right content.
# Member names may be "site/x", "./site/x" or "srv/tar_archive/site/x"
# (tar strips a leading "/"), so -C and absolute-path archives both pass.

B=/srv/tar_archive

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

command -v file >/dev/null || fail "The 'file' command is missing on this system."
[ -d "$B/site" ] && [ -d "$B/logs" ] || fail "$B is missing. Run the setup script again."

# check_archive <archive> <kind-regex> <kind-name> <dir> <relative files...>
check_archive() {
    local arc=$1 re=$2 kind=$3 dir=$4; shift 4
    [ -f "$arc" ] || fail "$arc does not exist."
    file -b "$arc" | grep -qiE "$re" \
        || fail "$arc is not $kind-compressed (file says: $(file -b "$arc" | cut -d, -f1))."
    local members
    members=$(tar -tf "$arc" 2>/dev/null) || fail "$arc cannot be read by tar."
    members=$(echo "$members" | sed -e 's#^\./##' -e 's#^/##')
    local rel src m
    for rel in "$@"; do
        src="$B/$dir/$rel"
        if   echo "$members" | grep -qx "$dir/$rel";          then m="$dir/$rel"
        elif echo "$members" | grep -qx "srv/tar_archive/$dir/$rel"; then m="srv/tar_archive/$dir/$rel"
        else fail "$(basename "$arc") has no member for $dir/$rel (expected the $dir directory inside it)."; fi
        # Find the original (possibly ./-prefixed or /-prefixed) member name to extract it
        local orig
        orig=$(tar -tf "$arc" | sed -e 's#^\./##' -e 's#^/##' | grep -nx "$m" | head -1 | cut -d: -f1)
        orig=$(tar -tf "$arc" | sed -n "${orig}p")
        tar -xOf "$arc" "$orig" 2>/dev/null | cmp -s - "$src" \
            || fail "$(basename "$arc"): $dir/$rel content differs from the original."
    done
}

check_archive "$B/backup/site.tar.xz" 'XZ compressed' xz site index.html css/style.css notes.txt
check_archive "$B/backup/logs.tar.gz" 'gzip compressed' gzip logs app.log old/error.log

want() { # want <file> <content>
    [ -f "$1" ] || fail "$1 does not exist. Extract reports.tar.xz into $B/restore."
    [ "$(cat "$1")" = "$2" ] || fail "$1 has the wrong content."
}
want "$B/restore/reports/q1.txt"      'Q1 revenue: 1200'
want "$B/restore/reports/q2.txt"      'Q2 revenue: 1850'
want "$B/restore/reports/summary.txt" 'Final review: approved'

pass
