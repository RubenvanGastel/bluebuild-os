#!/usr/bin/env bash
# Builds Fedora's own kernel with the 15 kHz / interlace patches. Runs inside a fedora:<N>
# container (see .github/workflows/build-kernel-15khz.yml).
#
#   build.sh <version-release> <patch dir> <output dir>
#   e.g. build.sh 7.3.1-200.fc45 /work/linux_kernel_15khz/linux-7.3 /work/out
#
# The result is Fedora's kernel spec with the patches added through its own hook
# (linux-kernel-test.patch) and ".15khz" in the release, so the RPMs are e.g.
# kernel-core-7.3.1-200.15khz.fc45.x86_64.rpm. Only the base x86_64 kernel is built: no
# debug kernel, debuginfo, perf, tools or selftests.
set -euo pipefail

kver=$1
patchdir=$2
out=$3
version=${kver%-*}
release=${kver#*-}
top=/work/rpmbuild

# The patches the 780M (DCN 3.1.4) and other AMD GPUs need; 09 is for Intel Gen9 only.
#   01 15 kHz modes (video=...S at boot), 02 vblank fix for interlace, 03 interlace on DCN1-4
#   (amdgpu, incl. DCN 3.1.4), 04 interlace on DCE, 05 amdgpu PLL fix for low pixel clocks,
#   06 KMS mode setting for switchres/GroovyMAME, 07 DDC oops fix, 08 even field on DCN1
patches=(01 02 03 04 05 06 07 08)

dnf -y install rpm-build rpmdevtools 'dnf5-command(builddep)' cpio sbsigntools

mkdir -p "$top" "$out"
curl -fL --retry 4 -o "/work/kernel-$kver.src.rpm" \
    "https://kojipkgs.fedoraproject.org/packages/kernel/$version/$release/src/kernel-$kver.src.rpm"
rpm -i --define "_topdir $top" "/work/kernel-$kver.src.rpm"

: >"$top/SOURCES/linux-kernel-test.patch"
for n in "${patches[@]}"; do
    f=$(ls "$patchdir"/"${n}"_*.patch)
    echo "Adding $(basename "$f")"
    cat "$f" >>"$top/SOURCES/linux-kernel-test.patch"
done

dnf -y builddep "$top/SPECS/kernel.spec"

# The spec writes a FIPS checksum of vmlinuz with libkcapi's sha512hmac, which needs the
# kernel's AF_ALG sockets; Docker on the GitHub runners doesn't allow them ("Allocation of
# hmac(sha512) cipher failed"). Same output with openssl (libkcapi's default key).
cat >/usr/bin/sha512hmac <<'SHIM'
#!/usr/bin/bash
set -euo pipefail
for f in "$@"; do
    printf '%s  %s\n' "$(openssl dgst -sha512 -hmac FIPS-FTW-RHT2009 -r "$f" | cut -d' ' -f1)" "$f"
done
SHIM
chmod 755 /usr/bin/sha512hmac

rpmbuild -bb "$top/SPECS/kernel.spec" \
    --define "_topdir $top" \
    --define "buildid .15khz" \
    --target x86_64 \
    --with baseonly \
    --without debug --without debuginfo --without doc --without headers --without cross_headers \
    --without perf --without libperf --without tools --without ynl --without selftests \
    --without kabichk --without kabidwchk --without kernel_abi_stablelists \
    --without configchecks --without efiuki

cp "$top"/RPMS/x86_64/kernel-*.rpm "$out/"

# Secure Boot: sign vmlinuz with your own key (the modules are signed during the build with a
# key the kernel itself trusts). install.sh puts this vmlinuz in the image; enroll the
# certificate once with: ujust enroll-15khz-kernel-key
if [ -s /work/sb/MOK.key ] && [ -s /work/sb/MOK.crt ]; then
    tmp=$(mktemp -d)
    (cd "$tmp" && rpm2cpio "$out"/kernel-core-[0-9]*.rpm | cpio -idm --quiet './lib/modules/*/vmlinuz')
    vmlinuz=$(ls "$tmp"/lib/modules/*/vmlinuz)
    sbattach --remove "$vmlinuz" 2>/dev/null || true # drop the build's test signature
    sbsign --key /work/sb/MOK.key --cert /work/sb/MOK.crt --output "$out/vmlinuz.signed" "$vmlinuz"
    openssl x509 -in /work/sb/MOK.crt -outform DER -out "$out/MOK.der"
    echo "vmlinuz signed for Secure Boot"
else
    echo "No Secure Boot key given: vmlinuz is not signed with your key (turn Secure Boot off)"
fi

ls -la "$out"
