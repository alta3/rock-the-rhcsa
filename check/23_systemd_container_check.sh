#!/bin/bash
# 23_systemd_container_check.sh (RHCSA practice)
# As student (rootless): the container "toystory" is managed by the user service
# container-toystory.service, which is enabled for boot, and linger is on so the
# service starts without anyone logging in. The container runs from nginx:examprep
# with port 8080 -> 80 and ~/woody at /usr/share/nginx/html, and curl returns the page.
# Accepts a unit from "podman generate systemd" or a Quadlet container-toystory.container.
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

export XDG_RUNTIME_DIR=/run/user/$(id -u)
command -v podman >/dev/null || fail "podman is not installed."
DIR=/home/student/woody
U=container-toystory.service

if ! systemctl --user cat "$U" >/dev/null 2>&1; then
    systemctl cat "$U" >/dev/null 2>&1 && fail "$U exists as a system (root) service. This task needs a user service for student (~/.config/systemd/user/)."
    fail "No user service named $U (looked in ~/.config/systemd/user/ and ~/.config/containers/systemd/)."
fi

[ "$(loginctl show-user student -p Linger --value 2>/dev/null)" = yes ] || fail "Linger is not enabled for student (loginctl enable-linger student), so the service would not start at boot without a login."

state=$(systemctl --user is-enabled "$U" 2>/dev/null)
case "$state" in
    enabled) ;;
    generated)
        f=$(ls ~/.config/containers/systemd/container-toystory.container 2>/dev/null)
        grep -q '^WantedBy=.*default.target' "$f" 2>/dev/null || fail "The Quadlet file needs an [Install] section with WantedBy=default.target to start at boot."
        ;;
    *) fail "$U is not enabled (systemctl --user is-enabled says '${state:-not enabled}'). It would not start at boot." ;;
esac

[ "$(systemctl --user is-active "$U" 2>/dev/null)" = active ] || fail "$U is not active. If a toystory container you started by hand still exists, remove it (podman rm -f toystory) and start the service."

podman container exists toystory 2>/dev/null || fail "No container named toystory in student's Podman store."
[ "$(podman inspect toystory --format '{{.State.Running}}')" = true ] || fail "The toystory container is not running."
[ "$(podman inspect toystory --format '{{.ImageName}}')" = localhost/nginx:examprep ] || fail "toystory does not use nginx:examprep (it uses $(podman inspect toystory --format '{{.ImageName}}'))."
podman inspect toystory --format '{{range .Mounts}}{{.Type}} {{.Source}} {{.Destination}}{{"\n"}}{{end}}' | grep -qx "bind $DIR /usr/share/nginx/html" || fail "The service's container must have $DIR mounted at /usr/share/nginx/html, as in the previous task."
[ "$(podman inspect toystory --format '{{with index .NetworkSettings.Ports "80/tcp"}}{{(index . 0).HostPort}}{{end}}')" = 8080 ] || fail "Host port 8080 is not published to container port 80."

# The container must belong to the service, not be a hand-started leftover.
mainpid=$(systemctl --user show "$U" -p MainPID --value)
cpid=$(podman inspect toystory --format '{{.State.ConmonPid}}')
cg=$(systemctl --user show "$U" -p ControlGroup --value)
if ! { [ -n "$cg" ] && grep -q "$cg" /proc/$cpid/cgroup 2>/dev/null; } && [ "$mainpid" != "$cpid" ]; then
    fail "The toystory container is running, but it was not started by $U. Remove it and let the service create it."
fi

curl -s --max-time 5 http://localhost:8080 | grep -q 'Howdy from Woody' || fail "curl http://localhost:8080 does not return the page from $DIR."

pass
