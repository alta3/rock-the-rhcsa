#!/bin/bash
# redirection_setup.sh (RHCSA practice)
# Creates ~/redir_lab with a data/ directory, scan.sh (prints OK lines on
# stdout and ERROR lines on stderr, in a fixed order) and audit.log.
# Idempotent (keeps the directory itself so a shell inside it stays valid): re-running wipes ~/redir_lab and starts the task over.

D="$HOME/redir_lab"
mkdir -p "$D"
find "$D" -mindepth 1 -delete
mkdir -p "$D/data"
for n in apple banana cherry fig; do echo "$n" > "$D/data/$n.txt"; done

cat > "$D/scan.sh" <<'SCAN'
#!/bin/bash
# Checks for a data file for each name and reports on it.
dir=$(dirname "$(readlink -f "$0")")/data
for n in cherry apple durian fig elderberry banana; do
    if [ -e "$dir/$n.txt" ]; then
        echo "OK $n"
    else
        echo "ERROR $n missing" >&2
    fi
done
SCAN
chmod 755 "$D/scan.sh"
echo "audit started" > "$D/audit.log"
echo "Setup complete: ~/redir_lab is ready."
