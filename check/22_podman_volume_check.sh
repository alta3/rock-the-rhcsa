#!/bin/bash
# 22_podman_volume_check.sh (RHCSA practice)
# As student (rootless): container "toystory" runs from nginx:examprep, publishes
# host port 8080 -> 80, and has /home/student/woody bind-mounted at
# /usr/share/nginx/html with an SELinux label a container may use (:Z / :z),
# so curl returns the page from ~/woody/index.html ("Howdy from Woody").
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

export XDG_RUNTIME_DIR=/run/user/$(id -u)
command -v podman >/dev/null || fail "podman is not installed."
DIR=/home/student/woody

[ -d "$DIR" ] || fail "$DIR does not exist."
grep -q 'Howdy from Woody' "$DIR/index.html" 2>/dev/null || fail "$DIR/index.html must contain the line: Howdy from Woody"

if ! podman container exists toystory 2>/dev/null; then
    sudo podman container exists toystory 2>/dev/null && fail "toystory exists in root's store (sudo podman). Create it as student, without sudo."
    fail "No container named toystory in student's Podman store."
fi
[ "$(podman inspect toystory --format '{{.State.Running}}')" = true ] || fail "toystory exists but is not running (podman ps -a)."
[ "$(podman inspect toystory --format '{{.ImageName}}')" = localhost/nginx:examprep ] || fail "toystory was not created from nginx:examprep (it uses $(podman inspect toystory --format "{{.ImageName}}"))."

mnt=$(podman inspect toystory --format '{{range .Mounts}}{{.Type}} {{.Source}} {{.Destination}}{{"\n"}}{{end}}')
echo "$mnt" | grep -qx "bind $DIR /usr/share/nginx/html" || fail "$DIR must be bind-mounted at /usr/share/nginx/html inside toystory (found: $(echo $mnt | tr '\n' ';'))."

[ "$(podman inspect toystory --format '{{with index .NetworkSettings.Ports "80/tcp"}}{{(index . 0).HostPort}}{{end}}')" = 8080 ] || fail "Host port 8080 is not published to container port 80 (podman port toystory)."

code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://localhost:8080)
if [ "$code" = 403 ]; then
    fail "curl gets 403 Forbidden: SELinux blocks the container from the directory. Check ls -Zd $DIR and the :Z option."
fi
[ "$code" = 200 ] || fail "curl http://localhost:8080 returned '$code', not 200. Give nginx a second to start."
curl -s --max-time 5 http://localhost:8080 | grep -q 'Howdy from Woody' || fail "The web server answers, but not with the page from $DIR."

ls -Zd "$DIR" | grep -q container_file_t || fail "$DIR does not have the container_file_t SELinux label."

pass
