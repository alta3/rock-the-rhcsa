#!/bin/bash
# shell_script_check.sh (RHCSA practice)
# Runs /home/student/dirreport.sh against throw-away directories (in a temp dir,
# removed afterwards) and compares its output and exit codes with the task.
# Does not care how the script is written (bash/sh, for/while, [ ]/test).
# Read-only apart from its own temp dir.

S=/home/student/dirreport.sh

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

[ -f "$S" ] || fail "$S does not exist."
[ -x "$S" ] || fail "$S is not executable (chmod +x)."

T=$(mktemp -d) || fail "Could not create a temp dir."
trap 'rm -rf "$T"' EXIT

# run <args...>: sets OUT (stdout+stderr, trailing newlines dropped) and RC
run() {
    OUT=$(cd "$T" && timeout 5 "$S" "$@" </dev/null 2>&1)
    RC=$?
    [ $RC -eq 124 ] && fail "dirreport.sh ran for more than 5 seconds with arguments: ${*:-(none)}"
}

# --- wrong usage
run
[ "$OUT" = "Usage: dirreport.sh DIRECTORY" ] || fail "With no argument the output should be exactly: Usage: dirreport.sh DIRECTORY (got: '$OUT')."
[ $RC -eq 1 ] || fail "With no argument the exit code should be 1 (got $RC)."

run "$T" "$T"
[ "$OUT" = "Usage: dirreport.sh DIRECTORY" ] || fail "With two arguments the output should be exactly: Usage: dirreport.sh DIRECTORY (got: '$OUT')."
[ $RC -eq 1 ] || fail "With two arguments the exit code should be 1 (got $RC)."

# --- not a directory
touch "$T/plainfile"
run "$T/nosuchdir"
[ "$OUT" = "Not a directory: $T/nosuchdir" ] || fail "For a missing directory the output should be exactly: Not a directory: <argument> (got: '$OUT')."
[ $RC -eq 2 ] || fail "For a missing directory the exit code should be 2 (got $RC)."
run "$T/plainfile"
[ "$OUT" = "Not a directory: $T/plainfile" ] || fail "For a regular file given as the argument the output should be: Not a directory: <argument> (got: '$OUT')."
[ $RC -eq 2 ] || fail "For a regular file given as the argument the exit code should be 2 (got $RC)."

# --- directory 1: mixed content
D1="$T/d1"; mkdir -p "$D1/sub"
printf 'p\nq\nr\n' > "$D1/a.txt"
printf '1\n' > "$D1/bb"
: > "$D1/empty.dat"
printf 'a\nb\nc\nd\ne\nf\ng\n' > "$D1/zeta report.txt"
printf 'h\n' > "$D1/.hidden"
printf 'in\nsub\n' > "$D1/sub/inner.txt"
run "$D1"
WANT="a.txt: 3 lines
bb: 1 lines
empty.dat: empty
zeta report.txt: 7 lines
Total: 4 files"
[ "$OUT" = "$WANT" ] || fail "Output for a directory with 4 files is wrong. Expected:
$WANT
Got:
$OUT
(hidden files and sub-directories are skipped; files print in name order)"
[ $RC -eq 0 ] || fail "A valid directory should exit 0 (got $RC)."

# --- directory 2: different data, so fixed output can't pass
D2="$T/d2"; mkdir -p "$D2"
seq 1 12 > "$D2/n1.log"
printf 'solo\n' > "$D2/n2.log"
run "$D2/"
WANT="n1.log: 12 lines
n2.log: 1 lines
Total: 2 files"
[ "$OUT" = "$WANT" ] || fail "Output for a second directory is wrong. Expected:
$WANT
Got:
$OUT"
[ $RC -eq 0 ] || fail "A valid directory should exit 0 (got $RC)."

# --- empty directory
D3="$T/d3"; mkdir -p "$D3"
run "$D3"
[ "$OUT" = "Total: 0 files" ] || fail "An empty directory should print only: Total: 0 files (got: '$OUT')."
[ $RC -eq 0 ] || fail "An empty directory should exit 0 (got $RC)."

# --- relative path
run d2
[ "$OUT" = "$WANT" ] || fail "A relative directory name (d2) did not give the right output."

pass
