#!/bin/bash
# 02_replace_check.sh (RHCSA practice: sed / search and replace)
# Passes when every "from" in /home/student/characters.txt has become
# "appears in" and nothing else changed. Line endings and a missing final
# newline are ignored, so sed -i, vim :%s and other editors all pass.
# Read-only: changes nothing.
FILE=/home/student/characters.txt

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

[ -f "$FILE" ] || fail "$FILE not found. Run the setup script first."

expected() {
cat <<'DATA' | sed 's/from/appears in/g'
Elsa from Frozen
Anna from Frozen
Rapunzel from Tangled
Simba from The Lion King
Woody from Toy Story, a toy from Andy's room
Buzz Lightyear from Toy Story
Moana from Moana, sailing from Motunui
Mulan from Mulan
Stitch from Lilo & Stitch, an alien from planet Turo
Belle from Beauty and the Beast
Aladdin from Aladdin
Marlin from Finding Nemo, searching from the reef to Sydney
Dory from Finding Dory
Mike Wazowski from Monsters, Inc.
Rogue from Marvel
DATA
}
# Normalise: drop carriage returns, make sure the last line ends with a newline.
normal() { tr -d '\r' < "$1" | sed -e '$a\'; }

left=$(grep -o 'from' "$FILE" | wc -l)
[ "$left" -eq 0 ] || fail "$left occurrence(s) of 'from' are still in the file. Some lines contain it twice."

diff -q <(normal "$FILE") <(expected) >/dev/null \
    || fail "Every 'from' is gone, but the file doesn't match what's expected. Check that each became exactly 'appears in' and nothing else changed."

pass
