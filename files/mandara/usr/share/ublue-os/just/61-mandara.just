# niri image ujust recipes (imported from /usr/share/ublue-os/justfile by setup-mandara.sh)

# Replace ~/.config/niri with the image's Mandara config (keeps a backup), e.g. after rebasing from another image
mandara-niri-config:
    #!/usr/bin/env bash
    set -euo pipefail
    dir="${XDG_CONFIG_HOME:-$HOME/.config}/niri"
    if [ -e "$dir" ]; then
        backup="$dir.backup-$(date +%Y%m%d-%H%M%S)"
        mv "$dir" "$backup"
        echo "Old config moved to $backup"
    fi
    /usr/libexec/mandara-niri-config
    echo "Done. Log out and back in to start Mandara."
