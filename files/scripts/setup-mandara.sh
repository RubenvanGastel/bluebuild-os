#!/usr/bin/env bash
# niri images: check the niri config and add the Mandara ujust recipes.
set -euo pipefail

# Fail the build instead of publishing an image whose desktop doesn't start
niri validate -c /etc/niri/config.kdl

# ujust only imports 60-custom.just by itself (shared by all images)
justfile=/usr/share/ublue-os/justfile
if ! grep -q '61-mandara.just' "$justfile"; then
    echo 'import "/usr/share/ublue-os/just/61-mandara.just"' >>"$justfile"
fi
