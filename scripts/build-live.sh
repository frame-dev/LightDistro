#!/bin/bash
set -euo pipefail
mkdir -p /build/work
cd /build/work
# Clear previous stage markers before rebuilding from changed configuration.
if [ -d .build ]; then lb clean --purge; fi
# Source configuration is authoritative; discard generated configuration from
# earlier builds so removed source files cannot leak into a later image.
python3 - <<'CLEAN_CONFIG'
import shutil
shutil.rmtree('/build/work/config', ignore_errors=True)
CLEAN_CONFIG
release=$(dpkg-deb -f /output/linux-image-*.deb Package)
flavour=${release#linux-image-}
lb config --mode debian --distribution trixie --architectures amd64 \
    --archive-areas 'main contrib non-free non-free-firmware' \
    --firmware-chroot false --firmware-binary false \
    --binary-images iso-hybrid --bootloaders 'syslinux grub-efi' \
    --debian-installer none --uefi-secure-boot disable --apt-recommends false --security true \
    --updates true --memtest none --iso-application LightDistro \
    --iso-publisher LightDistro --iso-volume LIGHTDISTRO \
    --linux-packages linux-image --linux-flavours "$flavour" \
    --bootappend-live 'boot=live components username=live hostname=lightdistro quiet splash locales=en_US.UTF-8 keyboard-layouts=us'
cp -a /project/config/. config/
mkdir -p config/packages.chroot
find config/packages.chroot -maxdepth 1 -name 'linux-image-*.deb' -delete
cp /output/linux-image-*.deb config/packages.chroot/
lb build 2>&1 | tee /output/live-build.log
cp live-image-amd64.hybrid.iso /output/LightDistro-amd64.iso
cp live-image-amd64.packages /output/packages.txt
cd /output
sha256sum LightDistro-amd64.iso > SHA256SUMS
