#!/usr/bin/env bash
# Runs during the kde-retro image build (recipes/recipe-kde-retro.yml), with the RPMs from
# ghcr.io/rubenvangastel/kernel-15khz mounted at the directory given as $1. Swaps the base
# image's kernel for the 15 kHz one. The initramfs is rebuilt at the end of the recipe.
set -euo pipefail

rpms=${1:-$(dirname "$0")/rpms}
old=$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' kernel-core | head -n1)
new=$(rpm -qp --qf '%{VERSION}-%{RELEASE}.%{ARCH}' "$rpms"/kernel-core-[0-9]*.rpm)
echo "Kernel: $old -> $new"

# Swap every kernel package of the old version that we have a new RPM for
# (kernel, kernel-core, kernel-modules, kernel-modules-core, kernel-modules-extra, ...)
swap=()
files=()
while read -r name vr; do
    [ "$vr" = "$old" ] || continue
    f=$(ls "$rpms/$name-"[0-9]*.rpm 2>/dev/null | head -n1 || true)
    if [ -n "$f" ]; then
        swap+=("$name")
        files+=("$f")
    fi
done < <(rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}.%{ARCH}\n' 'kernel*')

# Kernel modules built for the old kernel (e.g. kmod-* from akmods) can't load in the new
# one: remove them, so the image has a single kernel.
mapfile -t stale < <(rpm -qf --qf '%{NAME}\n' $(find "/usr/lib/modules/$old" -type f) 2>/dev/null \
    | grep -v 'not owned' | sort -u | grep -vxF -f <(printf '%s\n' "${swap[@]}") || true)
if [ "${#stale[@]}" -gt 0 ]; then
    echo "Removing modules built for $old: ${stale[*]}"
    rpm -e --nodeps "${stale[@]}"
fi

rpm -e --nodeps "${swap[@]}"
dnf -y install "${files[@]}"
rm -rf "/usr/lib/modules/$old"

if [ -s "$rpms/vmlinuz.signed" ]; then
    install -m 0755 "$rpms/vmlinuz.signed" "/usr/lib/modules/$new/vmlinuz"
    install -Dm 0644 "$rpms/MOK.der" /usr/share/kernel-15khz/MOK.der
    echo "Installed the vmlinuz signed with your Secure Boot key"
fi

ls /usr/lib/modules
