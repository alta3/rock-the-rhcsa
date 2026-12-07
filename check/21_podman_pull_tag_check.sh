#!/bin/bash
# 21_podman_pull_tag_check.sh (RHCSA practice)
# As student (rootless): docker.io/library/nginx:alpine must be pulled and
# carry a second tag, nginx:examprep (shown by Podman as localhost/nginx:examprep).
# Read-only: changes nothing.

pass() { echo -e "\e[32mSUCCESS!\e[0m"; exit 0; }
fail() { echo -e "\e[31mNO PASS - TRY AGAIN!\e[0m"; [ -n "$1" ] && echo "$1"; exit 1; }

export XDG_RUNTIME_DIR=/run/user/$(id -u)
command -v podman >/dev/null || fail "podman is not installed."

want=localhost/nginx:examprep
tagged=$(podman image inspect "$want" --format '{{.Id}}' 2>/dev/null)
if [ -z "$tagged" ]; then
    if sudo podman image inspect "$want" >/dev/null 2>&1; then
        fail "The nginx:examprep tag exists only in root's store (sudo podman). Do the task as student, without sudo."
    fi
    if podman images --format '{{.Repository}}:{{.Tag}}' | grep -qi 'examprep'; then
        fail "An image has an 'examprep' tag, but it is not named exactly nginx:examprep. Check 'podman images'."
    fi
    fail "No image tagged nginx:examprep in student's Podman store (podman images)."
fi

orig=$(podman image inspect docker.io/library/nginx:alpine --format '{{.Id}}' 2>/dev/null)
[ -n "$orig" ] || fail "docker.io/library/nginx:alpine is not in student's store. Pull it, then add the tag (do not rename or remove the original)."
[ "$orig" = "$tagged" ] || fail "nginx:examprep is a different image than docker.io/library/nginx:alpine. Tag the alpine image you pulled."

pass
