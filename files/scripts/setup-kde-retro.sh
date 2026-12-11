#!/usr/bin/env bash
# kde-retro image: add its ujust recipes and check that the 15 kHz kernel is in place.
set -euo pipefail

# ujust only imports 60-custom.just by itself (shared by all images)
justfile=/usr/share/ublue-os/justfile
if ! grep -q '61-kde-retro.just' "$justfile"; then
    echo 'import "/usr/share/ublue-os/just/61-kde-retro.just"' >>"$justfile"
fi

# Fail the build rather than ship the stock kernel by mistake
kernels=$(ls /usr/lib/modules)
echo "Kernel(s): $kernels"
if [ "$(wc -w <<<"$kernels")" -ne 1 ] || [[ "$kernels" != *.15khz.* ]]; then
    echo "Expected exactly one .15khz kernel in /usr/lib/modules" >&2
    exit 1
fi

# kde-retro-nvidia: NVIDIA's modules must be there for that kernel
if rpm -q nvidia-driver >/dev/null 2>&1; then
    modinfo -k "$kernels" -n nvidia
fi
