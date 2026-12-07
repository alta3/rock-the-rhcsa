#!/bin/bash
# shell_script_check.sh (RHCSA practice: write a shell script)
# Runs /home/student/txtcount.sh against throw-away directories (in a temp dir,
# removed afterwards) and compares its output and exit codes with the task.
# Does not care how the script is written (bash/sh, for/while, [ ]/test).
# Read-only apart from its own temp dir.

S=/home/student/txtcount.sh

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

[ -f "$S" ] || fail "$S does not exist."
[ -x "$S" ] || fail "$S is not executable (chmod u+x)."

T=$(mktemp -d) || fail "Could not create a temp dir."
trap 'rm -rf "$T"' EXIT

# run <args...>: sets OUT (stdout+stderr, trailing newlines dropped) and RC
run() {
    OUT=$(cd "$T" && timeout 5 "$S" "$@" </dev/null 2>&1)
    RC=$?
    [ $RC -eq 124 ] && fail "txtcount.sh ran for more than 5 seconds with arguments: ${*:-(none)}"
}

# --- no argument
run
[ "$OUT" = "Usage: txtcount.sh DIRECTORY" ] || fail "With no argument the output should be exactly: Usage: txtcount.sh DIRECTORY (got: '$OUT')."
[ $RC -eq 1 ] || fail "With no argument the exit code should be 1 (got $RC)."

# --- directory 1: .txt files mixed with other files
D1="$T/d1"; mkdir -p "$D1"
for n in a b z; do echo "$n" > "$D1/$n.txt"; done
echo x > "$D1/c.log"
echo x > "$D1/notes"
run "$D1"
WANT="Found: $D1/a.txt
Found: $D1/b.txt
Found: $D1/z.txt
Total: 3"
[ "$OUT" = "$WANT" ] || fail "Output for a directory with 3 .txt files is wrong. Expected:
$WANT
Got:
$OUT
(only files ending in .txt count, and each line shows the directory and the file name)"
[ $RC -eq 0 ] || fail "A valid directory should exit 0 (got $RC)."

# --- directory 2: different data, so fixed output can't pass
D2="$T/d2"; mkdir -p "$D2"
echo y > "$D2/only.txt"
echo y > "$D2/other.dat"
run "$D2"
WANT="Found: $D2/only.txt
Total: 1"
[ "$OUT" = "$WANT" ] || fail "Output for a second directory is wrong. Expected:
$WANT
Got:
$OUT"

# --- relative path
run d2
[ "$OUT" = "Found: d2/only.txt
Total: 1" ] || fail "A relative directory name (d2) did not give: Found: d2/only.txt then Total: 1 (got: '$OUT')."

pass
