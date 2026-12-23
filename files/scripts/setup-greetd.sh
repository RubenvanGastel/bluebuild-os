#!/usr/bin/env bash
# gravity, niri and hyprland images: fail the build when the login screen can't start,
# instead of publishing an image nobody can log in to.
set -euo pipefail

config=/etc/greetd/config.toml
greeter=$(sed -n 's/^command = "\([^ "]*\).*/\1/p' "$config")
user=$(sed -n 's/^user = "\(.*\)"/\1/p' "$config")

"$greeter" --version </dev/null
getent passwd "$user" >/dev/null || { echo "greetd: no user '$user'" >&2; exit 1; }
compgen -G '/usr/share/wayland-sessions/*.desktop' >/dev/null || { echo "greetd: no session to start" >&2; exit 1; }
