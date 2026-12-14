#!/bin/bash
set -euo pipefail
export ARCH=x86 CROSS_COMPILE=x86_64-linux-gnu- KBUILD_DEBARCH=amd64
export DEB_BUILD_PROFILES=pkg.linux-upstream.nokernelheaders
export DEB_BUILD_OPTIONS="parallel=${JOBS:-4}"
mkdir -p /output
python3 - <<'PY'
import json, os, re, urllib.request
url = 'https://www.kernel.org/releases.json'
with urllib.request.urlopen(url, timeout=60) as response:
    releases = json.load(response)
stable = next(r for r in releases['releases'] if r['moniker'] == 'stable')
version = os.environ.get('KERNEL_VERSION') or stable['version']
if not re.fullmatch(r'\d+\.\d+(?:\.\d+)?', version):
    raise SystemExit('KERNEL_VERSION must be a stable x.y or x.y.z version')
base = f'https://cdn.kernel.org/pub/linux/kernel/v{version.split(".")[0]}.x'
open('/kernel/version', 'w').write(version)
for name in [f'linux-{version}.tar.xz', 'sha256sums.asc']:
    print(f'Downloading {base}/{name}', flush=True)
    if name == 'sha256sums.asc' or not os.path.exists('/kernel/' + name):
        urllib.request.urlretrieve(f'{base}/{name}', '/kernel/' + name)
import hashlib
name = f'linux-{version}.tar.xz'
lines = open('/kernel/sha256sums.asc').read().splitlines()
expected = next(line.split()[0] for line in lines if line.split()[-1:] == [name])
with open('/kernel/' + name, 'rb') as archive:
    actual = hashlib.file_digest(archive, 'sha256').hexdigest()
if actual != expected:
    raise SystemExit('Kernel source SHA-256 mismatch')
json.dump({'version': version, 'source': f'{base}/{name}', 'sha256': actual,
           'selection': 'latest stable' if not os.environ.get('KERNEL_VERSION') else 'explicit override'},
          open('/output/kernel-source.json', 'w'), indent=2)
PY
version=$(cat /kernel/version)
test -d "linux-$version" || tar -xf "linux-$version.tar.xz"
cd "linux-$version"
make x86_64_defconfig
# Bootable live media, installed disks, virtual machines, common PC hardware.
for flag in BLK_DEV_LOOP SQUASHFS SQUASHFS_XZ SQUASHFS_ZSTD OVERLAY_FS \
    DEVTMPFS DEVTMPFS_MOUNT EFI EFI_STUB EFI_PARTITION NLS_UTF8 \
    BLK_DEV_INITRD RD_GZIP RD_XZ RD_ZSTD EXT4_FS VFAT_FS TMPFS_POSIX_ACL \
    CGROUPS MEMCG NAMESPACES USER_NS SECCOMP SECCOMP_FILTER \
    IKCONFIG IKCONFIG_PROC; do scripts/config --enable "$flag"; done
for flag in VIRTIO_PCI VIRTIO_BLK VIRTIO_NET VIRTIO_CONSOLE VIRTIO_BALLOON \
    SCSI_VIRTIO DRM_VIRTIO_GPU DRM_QXL DRM_BOCHS DRM_VMWGFX DRM_I915 \
    DRM_AMDGPU DRM_NOUVEAU DRM_SIMPLEDRM \
    BLK_DEV_NVME SATA_AHCI ATA_PIIX USB_STORAGE USB_UAS USB_XHCI_HCD \
    USB_EHCI_HCD USB_OHCI_HCD HID_GENERIC USB_HID I2C_HID_ACPI \
    SND_HDA_INTEL SND_USB_AUDIO SND_VIRTIO \
    CFG80211 MAC80211 IWLWIFI IWLMVM ATH9K ATH10K_PCI ATH10K \
    RTW88 RTW88_PCI RTW88_8822BE RTW88_8822CE RTW89 RTW89_8852AE \
    BLK_DEV_DM DM_CRYPT CRYPTO_XTS CRYPTO_AES_NI_INTEL BRCMFMAC MT76x2E MT7921E R8169 E1000 E1000E IGB IGC \
    BT BT_RFCOMM BT_BNEP BT_HCIBTUSB BTRFS_FS EXFAT_FS FUSE_FS; do
    scripts/config --module "$flag"
done
scripts/config --enable WLAN --enable WLAN_VENDOR_INTEL --enable WLAN_VENDOR_ATH \
    --enable WLAN_VENDOR_REALTEK --enable WLAN_VENDOR_BROADCOM \
    --enable WLAN_VENDOR_MEDIATEK --enable NETFILTER --enable INET \
    --enable DRM --enable SOUND --enable SND --enable INPUT_EVDEV \
    --disable DEBUG_INFO --disable DEBUG_INFO_BTF --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT \
    --enable DEBUG_INFO_NONE --disable LOCALVERSION_AUTO --set-str LOCALVERSION '-lightdistro'
make olddefconfig
# The latest kernel may rename options: fail explicitly if a boot-critical
# feature disappears rather than silently producing an unusable image.
for feature in MODULES BLK_DEV_INITRD DEVTMPFS SQUASHFS SQUASHFS_XZ OVERLAY_FS \
    ISO9660_FS EXT4_FS VFAT_FS EFI EFI_STUB BLK_DEV_NVME SATA_AHCI \
    USB_STORAGE USB_XHCI_HCD VIRTIO_BLK VIRTIO_NET DRM_VIRTIO_GPU DM_CRYPT; do
    grep -Eq "^CONFIG_${feature}=[ym]$" .config || {
        echo "Missing required kernel feature: $feature" >&2; exit 1;
    }
done
make -j"${JOBS:-4}" bindeb-pkg KDEB_PKGVERSION="$version-1" \
    KDEB_CHANGELOG_DIST=trixie KBUILD_BUILD_USER=lightdistro KBUILD_BUILD_HOST=builder
rm -f /output/linux-image-*.deb
cp ../linux-image-*.deb /output/
cp .config /output/kernel.config
