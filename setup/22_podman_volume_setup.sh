#!/bin/bash
# 22_podman_volume_setup.sh (RHCSA practice)
# Prepares the starting state for the "Podman- Volumes" task, in case the
# previous task was skipped: Podman installed, and student's store holds
# docker.io/library/nginx:alpine tagged as nginx:examprep. Removes anything
# left from earlier attempts (the toystory container, ~/woody) so it can be re-run.
# Run as student (uses sudo only to install Podman).

export XDG_RUNTIME_DIR=/run/user/$(id -u)
command -v podman >/dev/null || sudo dnf install -y podman >/dev/null 2>&1 || { echo "Could not install podman."; exit 1; }
systemctl --user disable --now container-toystory.service >/dev/null 2>&1
rm -f ~/.config/systemd/user/container-toystory.service ~/.config/containers/systemd/container-toystory.container
systemctl --user daemon-reload >/dev/null 2>&1
podman rm -f toystory >/dev/null 2>&1
rm -rf ~/woody
podman image exists docker.io/library/nginx:alpine || podman pull -q docker.io/library/nginx:alpine >/dev/null || { echo "Could not pull the image."; exit 1; }
podman tag docker.io/library/nginx:alpine nginx:examprep
echo "Setup complete: nginx:examprep is ready in student's Podman store."
