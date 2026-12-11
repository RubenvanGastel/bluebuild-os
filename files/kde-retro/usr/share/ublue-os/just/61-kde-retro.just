# kde-retro image ujust recipes (imported from /usr/share/ublue-os/justfile by setup-kde-retro.sh)

# Enroll the key the 15 kHz kernel is signed with, for Secure Boot (asks for a one-time password)
enroll-15khz-kernel-key:
    #!/usr/bin/env bash
    set -euo pipefail
    der=/usr/share/kernel-15khz/MOK.der
    if [ ! -f "$der" ]; then
        echo "This image's kernel isn't signed with a key of your own: turn Secure Boot off in the firmware."
        exit 1
    fi
    echo "Pick a one-time password; after the reboot choose 'Enroll MOK' and enter it."
    sudo mokutil --import "$der"
    echo "Reboot to finish: systemctl reboot"

# Turn a display connector on at boot (for a CRT on a DAC that sends no EDID), e.g. ujust crt-connector DP-1 720x480i
crt-connector connector mode="":
    #!/usr/bin/env bash
    set -euo pipefail
    # 'e' turns the connector on; 'S' picks one of the 15 kHz kernel's built-in modes
    arg="video={{ connector }}:{{ if mode == "" { "e" } else { mode + "eS" } }}"
    old=$(rpm-ostree kargs | tr ' ' '\n' | grep "^video={{ connector }}:" || true)
    if [ -n "$old" ]; then
        rpm-ostree kargs --delete="$old" --append="$arg"
    else
        rpm-ostree kargs --append="$arg"
    fi
    echo "Added $arg to the kernel command line. Reboot to use it."
    echo "Built-in modes: 320x240 384x288 640x240 640x480i 648x480i 720x480i 768x576i 800x576i 1280x480i"

# Remove a connector setting that crt-connector added, e.g. ujust crt-connector-reset DP-1
crt-connector-reset connector:
    #!/usr/bin/env bash
    set -euo pipefail
    old=$(rpm-ostree kargs | tr ' ' '\n' | grep "^video={{ connector }}:" || true)
    [ -n "$old" ] && rpm-ostree kargs --delete="$old" && echo "Removed $old. Reboot to apply." || echo "Nothing set for {{ connector }}"
