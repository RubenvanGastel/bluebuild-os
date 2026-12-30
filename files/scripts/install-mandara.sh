#!/usr/bin/env bash
# niri images: install the newest Mandara release. It has no Fedora repository or COPR, only
# RPMs on GitHub with the version in the file name, which SHA256SUMS lists.
set -euo pipefail

base=https://github.com/theHamdiz/mandara/releases/latest/download
dir=$(mktemp -d)
cd "$dir"

curl -fsSL --retry 3 "$base/SHA256SUMS" -o SHA256SUMS
rpm=$(awk '$2 ~ /^mandara-[0-9.]+-[0-9]+\.x86_64\.rpm$/ {print $2}' SHA256SUMS)
[ -n "$rpm" ] || { echo "mandara: no x86_64 RPM in the latest release" >&2; exit 1; }
curl -fsSL --retry 3 "$base/$rpm" -o "$rpm"
grep -F "  $rpm" SHA256SUMS | sha256sum -c -

dnf -y install "./$rpm"
cd /
rm -rf "$dir"
mandara --version
