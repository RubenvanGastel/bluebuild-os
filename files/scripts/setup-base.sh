#!/usr/bin/env bash
# gravity, niri and hyprland images: finish what base-modules.yml installs.
set -euo pipefail

# Download image updates in the background, ready for the next reboot
cp /usr/share/ublue-os/update-services/etc/rpm-ostreed.conf /etc/rpm-ostreed.conf
grep -qx 'AutomaticUpdatePolicy=stage' /etc/rpm-ostreed.conf

# The kernel and NVIDIA driver are signed with BlueBuild's key, not Universal Blue's
key=/etc/pki/akmods/certs/akmods-blue-build.der
recipes=/usr/share/ublue-os/just/00-default.just
[ -f "$key" ]
sed -i 's|/etc/pki/akmods/certs/akmods-ublue.der|'"$key"'|; s|universalblue|bluebuild|g' "$recipes"
grep -q "SECUREBOOT_KEY=$key" "$recipes"
grep -q 'ENROLLMENT_PASSWORD="bluebuild"' "$recipes"

# Fail the build when the base image's kernel isn't signed with that key, or its NVIDIA
# driver is for another kernel, instead of publishing an image that doesn't start properly
kernel=$(rpm -q kernel-core --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}')
openssl x509 -in "$key" -out /tmp/blue-build.crt
sbverify --list "/usr/lib/modules/$kernel/vmlinuz"
sbverify --cert /tmp/blue-build.crt "/usr/lib/modules/$kernel/vmlinuz"
rm /tmp/blue-build.crt
if rpm -q nvidia-driver >/dev/null; then
    modinfo -k "$kernel" -F version nvidia
fi
