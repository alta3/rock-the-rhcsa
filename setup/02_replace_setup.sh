#!/bin/bash
# 02_replace_setup.sh (RHCSA practice: sed / search and replace)
# Writes /home/student/characters.txt. The file is generated here (it used to be
# downloaded from a third-party repo, with Windows line endings that made a
# correct vim answer fail). Several lines contain "from" twice, so a replace
# without the g flag is caught. Re-running it resets the file.
FILE=/home/student/characters.txt
cat > "$FILE" <<'DATA'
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
echo "Setup complete! Your file is $FILE"
