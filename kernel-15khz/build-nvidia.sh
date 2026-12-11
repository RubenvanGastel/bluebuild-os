#!/usr/bin/env bash
# Builds the NVIDIA open kernel modules for the 15 kHz kernel, the same way Universal Blue
# builds them for Fedora's kernel: negativo17's akmod-nvidia, built with akmods against our
# kernel-devel. Runs inside a fedora:<N> container, after build.sh (or with the RPMs of an
# earlier kernel build in the output dir). Fast (minutes), so it runs every time: the driver
# then matches negativo17's current userspace when the image is built.
#
#   build-nvidia.sh <output dir>     (the dir with kernel-devel-*.rpm; writes <dir>/nvidia/)
set -euo pipefail

out=$1
devel=$(ls "$out"/kernel-devel-[0-9]*.rpm)
kver=$(rpm -qp --qf '%{VERSION}-%{RELEASE}.%{ARCH}' "$devel")
echo "Building NVIDIA modules for $kver"

curl -fL --retry 4 -o /etc/yum.repos.d/fedora-nvidia.repo https://negativo17.org/repos/fedora-nvidia.repo
mkdir -p /etc/nvidia
echo 'MODULE_VARIANT=kernel-open' >/etc/nvidia/kernel.conf # open modules (RTX 20xx / GTX 16xx and newer)
dnf -y install akmods gcc make xz cpio "$devel"
# akmods also wants the kernel itself (System.map, modules dir). Its scriptlets (dracut,
# grub) are useless in a container: skip them.
dnf -y install --setopt=tsflags=noscripts "$out"/kernel-core-[0-9]*.rpm "$out"/kernel-modules-core-[0-9]*.rpm
# Its scriptlet tries to build for the runner's kernel, which has no kernel-devel here: skip it
dnf -y install --setopt=tsflags=noscripts akmod-nvidia

if ! akmods --force --kernels "$kver" --kmod nvidia; then
    cat /var/cache/akmods/nvidia/*.log 2>/dev/null || true
    exit 1
fi
rm -rf "$out/nvidia"
mkdir -p "$out/nvidia"
if ! cp /var/cache/akmods/nvidia/kmod-nvidia-"$kver"-*.rpm "$out/nvidia/" 2>/dev/null; then
    echo "akmods made no kmod-nvidia for $kver" >&2
    cat /var/cache/akmods/nvidia/*.log 2>/dev/null || true
    exit 1
fi

# Secure Boot: sign the modules with your own key. install-nvidia.sh puts them over the
# ones from the RPM.
if [ -s /work/sb/MOK.key ] && [ -s /work/sb/MOK.crt ]; then
    tmp=$(mktemp -d)
    (cd "$tmp" && rpm2cpio "$out"/nvidia/kmod-nvidia-*.rpm | cpio -idm --quiet)
    signfile=/usr/src/kernels/$kver/scripts/sign-file
    while IFS= read -r -d '' ko; do
        case $ko in
        *.xz)
            xz -d "$ko"
            "$signfile" sha256 /work/sb/MOK.key /work/sb/MOK.crt "${ko%.xz}"
            xz --check=crc32 --lzma2=dict=1MiB "${ko%.xz}"
            ;;
        *) "$signfile" sha256 /work/sb/MOK.key /work/sb/MOK.crt "$ko" ;;
        esac
    done < <(find "$tmp" -name '*.ko' -print0 -o -name '*.ko.xz' -print0)
    (cd "$tmp" && find . -name '*.ko*' -type f -print0 | tar --null -T - -cf "$out/nvidia/nvidia-signed.tar")
    echo "NVIDIA modules signed for Secure Boot"
fi

ls -la "$out/nvidia"
