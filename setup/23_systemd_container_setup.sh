#!/bin/bash
# 23_systemd_container_setup.sh (RHCSA practice)
# Prepares the starting state for the "Podman- Systemd" task, in case the
# previous tasks were skipped: Podman installed, nginx:examprep in student's
# store, ~/woody/index.html, and a running container "toystory" (host port
# 8080, ~/woody at /usr/share/nginx/html with :Z), started by hand.
# Removes leftovers from earlier attempts so it can be re-run.
# Run as student (uses sudo only to install Podman).

export XDG_RUNTIME_DIR=/run/user/$(id -u)
command -v podman >/dev/null || sudo dnf install -y podman >/dev/null 2>&1 || { echo "Could not install podman."; exit 1; }
systemctl --user disable --now container-toystory.service >/dev/null 2>&1
rm -f ~/.config/systemd/user/container-toystory.service ~/.config/containers/systemd/container-toystory.container
systemctl --user daemon-reload >/dev/null 2>&1
loginctl disable-linger student >/dev/null 2>&1
podman rm -f toystory >/dev/null 2>&1
podman image exists docker.io/library/nginx:alpine || podman pull -q docker.io/library/nginx:alpine >/dev/null || { echo "Could not pull the image."; exit 1; }
podman tag docker.io/library/nginx:alpine nginx:examprep
mkdir -p ~/woody
echo "Howdy from Woody" > ~/woody/index.html
podman run -d --name toystory -p 8080:80 -v /home/student/woody:/usr/share/nginx/html:Z nginx:examprep >/dev/null || { echo "Could not start toystory."; exit 1; }
echo "Setup complete: container toystory is running (started by hand) on port 8080."
