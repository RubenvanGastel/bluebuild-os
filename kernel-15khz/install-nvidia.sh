#!/usr/bin/env bash
# Runs during the kde-retro-nvidia image build, after install.sh: installs the NVIDIA open
# modules built for the 15 kHz kernel (build-nvidia.sh) and negativo17's matching driver,
# the same driver Universal Blue's NVIDIA images use.
set -euo pipefail

rpms=${1:-$(dirname "$0")}
kmod=$(ls "$rpms"/nvidia/kmod-nvidia-*.rpm)
echo "NVIDIA: $(basename "$kmod")"

# negativo17's repo: Universal Blue's images may already have it (disabled)
if ls /etc/yum.repos.d/*nvidia*.repo >/dev/null 2>&1 && grep -q '^\[fedora-nvidia\]' /etc/yum.repos.d/*nvidia*.repo; then
    dnf5 config-manager setopt fedora-nvidia.enabled=1
else
    curl -fL --retry 4 -o /etc/yum.repos.d/fedora-nvidia.repo https://negativo17.org/repos/fedora-nvidia.repo
fi
mkdir -p /etc/nvidia
echo 'MODULE_VARIANT=kernel-open' >/etc/nvidia/kernel.conf

# The kmod requires exactly its own driver version, so dnf picks the matching userspace
dnf -y install "$kmod" nvidia-driver nvidia-driver-cuda nvidia-settings libva-nvidia-driver
dnf5 config-manager setopt fedora-nvidia.enabled=0 # updates come with the image

if [ -s "$rpms/nvidia/nvidia-signed.tar" ]; then
    tar --keep-directory-symlink -xf "$rpms/nvidia/nvidia-signed.tar" -C /
    echo "Installed the NVIDIA modules signed with your Secure Boot key"
fi
kver=$(ls /usr/lib/modules)
depmod -a "$kver"

# nouveau off, NVIDIA's KMS on (as on Universal Blue's NVIDIA images)
cat >/usr/lib/modprobe.d/00-nouveau-blacklist.conf <<'CONF'
blacklist nouveau
options nouveau modeset=0
CONF
mkdir -p /usr/lib/bootc/kargs.d /usr/lib/dracut/dracut.conf.d
cat >/usr/lib/bootc/kargs.d/00-nvidia.toml <<'CONF'
kargs = ["rd.driver.blacklist=nouveau", "modprobe.blacklist=nouveau", "nvidia-drm.modeset=1", "nvidia-drm.fbdev=1"]
CONF
echo 'omit_drivers+=" nouveau "' >/usr/lib/dracut/dracut.conf.d/99-nvidia.conf

# Keep video memory across suspend
for s in nvidia-suspend nvidia-resume nvidia-hibernate; do
    if [ -f "/usr/lib/systemd/system/$s.service" ]; then
        systemctl enable "$s.service"
    fi
done

modinfo -k "$kver" nvidia | grep -E '^(filename|version|license)'
