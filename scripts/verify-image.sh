#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Read-only inspection of the ISO; no installation and no physical disks.
docker run --rm --platform linux/amd64 -v "$PWD/artifacts:/output:ro" \
    lightdistro-live-builder bash -euo pipefail -c '
cd /output
sha256sum -c SHA256SUMS
xorriso -indev LightDistro-amd64.iso -report_el_torito plain 2>&1 | tee /tmp/boot-report
grep -q "BIOS" /tmp/boot-report
grep -q "UEFI" /tmp/boot-report
xorriso -osirrox on -indev LightDistro-amd64.iso \
    -extract /live/filesystem.squashfs /tmp/root.squashfs >/dev/null 2>&1
unsquashfs -cat /tmp/root.squashfs etc/os-release | grep -q "ID=lightdistro"
unsquashfs -cat /tmp/root.squashfs etc/calamares/settings.conf | grep -q "branding: lightdistro"
unsquashfs -cat /tmp/root.squashfs etc/ssl/certs/ca-certificates.crt | grep "BEGIN CERTIFICATE" >/dev/null
unsquashfs -ll /tmp/root.squashfs > /tmp/files
for required in usr/bin/calamares usr/bin/pkexec usr/sbin/grub-install \
    usr/bin/unsquashfs usr/sbin/mkfs.fat usr/sbin/mkfs.ext4 \
    usr/lib/x86_64-linux-gnu/qt6/plugins/platforms/libqxcb.so \
    usr/lib/user-setup/user-setup-apply usr/libexec/polkit-mate-authentication-agent-1 \
    usr/local/bin/lightdistro-welcome usr/lib/calamares/modules/lightdistro-finish/main.py; do
    grep -q "squashfs-root/$required" /tmp/files
done
version=$(python3 -c '\''import json; print(json.load(open("kernel-source.json"))["version"])'\'')
grep -q "boot/vmlinuz-$version-lightdistro" /tmp/files
grep -q "boot/initrd.img-$version-lightdistro" /tmp/files
grep -q "linux-image-$version-lightdistro" packages.txt
printf "ISO structure, boot entries, installer and kernel checks passed.\n"
'
