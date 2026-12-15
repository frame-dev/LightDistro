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
<<<<<<< HEAD
# Keep the baseline x86-64 target for older CPUs, including AMD Bobcat.
scripts/config --disable X86_NATIVE_CPU --enable CPU_SUP_AMD
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
# Detect VMware disks before udev or the initramfs can load modules. Workstation's
# "lsilogic" controller uses mptspi, distinct from LSI SAS and PVSCSI.
vm_storage=(
    PCI SCSI SCSI_LOWLEVEL BLK_DEV_SD BLK_DEV_SR
    FUSION FUSION_SPI FUSION_SAS VMWARE_PVSCSI
    ATA SATA_AHCI ATA_PIIX BLK_DEV_NVME
)
for flag in "${vm_storage[@]}"; do scripts/config --enable "$flag"; done
# Bootable live media, installed disks, virtual machines, common PC hardware.
for flag in BLK_DEV_LOOP SQUASHFS SQUASHFS_XZ SQUASHFS_ZSTD OVERLAY_FS \
    DEVTMPFS DEVTMPFS_MOUNT EFI EFI_STUB EFI_PARTITION NLS_UTF8 \
    BLK_DEV_INITRD RD_GZIP RD_XZ RD_ZSTD EXT4_FS VFAT_FS TMPFS_POSIX_ACL \
    CGROUPS MEMCG NAMESPACES USER_NS SECCOMP SECCOMP_FILTER \
    HYPERVISOR_GUEST VIRT_DRIVERS MISC_FILESYSTEMS MOUSE_PS2 MOUSE_PS2_VMMOUSE \
    NET_VENDOR_INTEL NET_VENDOR_AMD NET_VENDOR_REALTEK NET_VENDOR_BROADCOM \
    NET_VENDOR_ATHEROS NET_VENDOR_AQUANTIA USB_NET_DRIVERS SND_PCI \
    FW_LOADER FW_LOADER_COMPRESS FW_LOADER_COMPRESS_XZ FW_LOADER_COMPRESS_ZSTD \
    WIRELESS RFKILL RFKILL_INPUT WLAN_VENDOR_RALINK WLAN_VENDOR_MARVELL \
    ATH9K_PCI BRCMFMAC_PCIE BRCMFMAC_USB BRCMFMAC_SDIO \
    GPIOLIB SERIAL_DEV_BUS SERIAL_DEV_CTRL_TTYPORT HIDRAW NEW_LEDS LEDS_CLASS \
    BT_BREDR BT_LE BT_RFCOMM_TTY BT_HCIBTUSB_BCM BT_HCIBTUSB_MTK BT_HCIBTUSB_RTL \
    BT_HCIUART_SERDEV BT_HCIUART_H4 BT_HCIUART_INTEL BT_HCIUART_BCM BT_HCIUART_RTL BT_HCIUART_QCA \
    MEDIA_SUPPORT_FILTER MEDIA_CAMERA_SUPPORT MEDIA_USB_SUPPORT \
    IKCONFIG IKCONFIG_PROC; do scripts/config --enable "$flag"; done
# Both VMware SVGA and VirtualBox VMSVGA use vmwgfx.
guest_drivers=(
    VMXNET3 VMWARE_VMCI VSOCKETS VMWARE_VMCI_VSOCKETS DRM_VMWGFX
    VBOXGUEST VBOXSF_FS DRM_VBOXVIDEO E1000 E1000E
)
wifi_drivers=(
    CFG80211 MAC80211 IWLWIFI IWLDVM IWLMVM IWLMLD IWL4965 IWL3945
    ATH9K ATH9K_HTC ATH10K ATH10K_PCI ATH11K ATH11K_PCI ATH12K
    RTL_CARDS RTL8723BE RTL8188EE RTL8821AE RTL8192CU RTL8XXXU
    RTW88 RTW88_8822BE RTW88_8822CE RTW88_8822BU RTW88_8822CU RTW88_8821CE
    RTW88_8821CU RTW88_8723DE RTW88_8723DU RTW88_8812AU RTW88_8821AU
    RTW89 RTW89_8851BE RTW89_8852AE RTW89_8852BE RTW89_8852CE RTW89_8922AE
    RTW89_8851BU RTW89_8852AU RTW89_8852BU RTW89_8852CU
    MT7601U MT76x0U MT76x0E MT76x2U MT76x2E MT7615E MT7663U
    MT7921E MT7921U MT7925E MT7925U RT2X00 RT2800USB RT2800PCI
    BRCMFMAC BRCMSMAC MWIFIEX MWIFIEX_PCIE MWIFIEX_SDIO MWIFIEX_USB
)
bluetooth_drivers=(
    BT BT_RFCOMM BT_BNEP BT_HIDP UHID BT_HCIBTUSB BT_ATH3K BT_HCIUART BT_INTEL_PCIE
)
ethernet_drivers=(
    R8169 IGB IGC ATL1C ALX ATLANTIC TIGON3 USB_RTL8152 USB_USBNET
    USB_NET_AX8817X USB_NET_AX88179_178A USB_NET_CDCETHER USB_NET_CDC_NCM USB_NET_RNDIS_HOST
)
for flag in "${guest_drivers[@]}" "${wifi_drivers[@]}" "${bluetooth_drivers[@]}" "${ethernet_drivers[@]}" \
    VMWARE_BALLOON SCSI_MPT3SAS PCNET32 SND_ENS1371 SND_INTEL8X0 \
    VIRTIO_PCI VIRTIO_BLK VIRTIO_NET VIRTIO_CONSOLE VIRTIO_BALLOON \
    SCSI_VIRTIO DRM_VIRTIO_GPU DRM_QXL DRM_BOCHS DRM_I915 \
<<<<<<< HEAD
    DRM_AMDGPU DRM_RADEON DRM_NOUVEAU DRM_SIMPLEDRM \
=======
    DRM_AMDGPU DRM_NOUVEAU DRM_SIMPLEDRM \
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    USB_STORAGE USB_UAS USB_XHCI_HCD \
    USB_EHCI_HCD USB_OHCI_HCD HID_GENERIC USB_HID I2C_HID_ACPI \
    I2C_DESIGNWARE_PLATFORM I2C_DESIGNWARE_PCI LEDS_CLASS_MULTICOLOR \
    HID_MULTITOUCH HID_LOGITECH HID_LOGITECH_HIDPP HID_LOGITECH_DJ HID_APPLE \
    MMC MMC_BLOCK MMC_SDHCI MMC_SDHCI_PCI MMC_SDHCI_ACPI MISC_RTSX_PCI MMC_REALTEK_PCI \
    MEDIA_SUPPORT VIDEO_DEV USB_VIDEO_CLASS \
    SND_HDA_INTEL SND_USB_AUDIO SND_VIRTIO SND_HDA_GENERIC SND_HDA_CODEC_REALTEK \
    SND_HDA_CODEC_HDMI SND_HDA_CODEC_CONEXANT SND_HDA_CODEC_CIRRUS \
    BLK_DEV_DM DM_CRYPT CRYPTO_XTS CRYPTO_AES_NI_INTEL BTRFS_FS EXFAT_FS FUSE_FS; do
    # Kconfig names such as MT76x2E contain a lowercase x.
    scripts/config --keep-case --module "$flag"
done
scripts/config --enable WLAN --enable WLAN_VENDOR_INTEL --enable WLAN_VENDOR_ATH \
    --enable WLAN_VENDOR_REALTEK --enable WLAN_VENDOR_BROADCOM \
    --enable WLAN_VENDOR_MEDIATEK --enable NETFILTER --enable INET \
    --enable DRM --enable SOUND --enable SND --enable INPUT_EVDEV \
    --disable DEBUG_INFO --disable DEBUG_INFO_BTF --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT \
    --enable DEBUG_INFO_NONE --disable LOCALVERSION_AUTO --set-str LOCALVERSION '-lightdistro'
make olddefconfig
<<<<<<< HEAD
for feature in CPU_SUP_AMD "${vm_storage[@]}"; do
    grep -Fxq "CONFIG_${feature}=y" .config || {
        echo "Missing built-in kernel support: CONFIG_${feature}=y" >&2; exit 1;
    }
done
if grep -Fxq 'CONFIG_X86_NATIVE_CPU=y' .config; then
    echo 'The distribution kernel must use the generic x86-64 target.' >&2
    exit 1
fi
=======
for feature in "${vm_storage[@]}"; do
    grep -Fxq "CONFIG_${feature}=y" .config || {
        echo "Missing built-in storage support: CONFIG_${feature}=y" >&2; exit 1;
    }
done
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
# The latest kernel may rename options: fail explicitly if a boot-critical
# feature disappears rather than silently producing an unusable image.
for feature in MODULES BLK_DEV_INITRD DEVTMPFS SQUASHFS SQUASHFS_XZ OVERLAY_FS \
    ISO9660_FS EXT4_FS VFAT_FS EFI EFI_STUB \
    USB_STORAGE USB_XHCI_HCD VIRTIO_BLK VIRTIO_NET DRM_VIRTIO_GPU DM_CRYPT \
<<<<<<< HEAD
    DRM_RADEON MOUSE_PS2 SERIO_I8042 ATH9K BRCMSMAC RT2800PCI \
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    RFKILL CFG80211 MAC80211 IWLWIFI IWLMVM ATH11K_PCI BRCMFMAC_PCIE \
    RTW88_8821CU RTW89_8852BE MT76x2E MT7921E MT7921U \
    BT BT_LE BT_HCIBTUSB BT_HCIBTUSB_MTK BT_HCIBTUSB_RTL BT_HCIBTUSB_BCM UHID \
    R8169 USB_RTL8152 USB_NET_CDCETHER USB_VIDEO_CLASS SND_USB_AUDIO MMC_BLOCK \
    "${guest_drivers[@]}"; do
    grep -Eq "^CONFIG_${feature}=[ym]$" .config || {
        echo "Missing required kernel feature: $feature" >&2; exit 1;
    }
done
make -j"${JOBS:-4}" bindeb-pkg KDEB_PKGVERSION="$version-1" \
    KDEB_CHANGELOG_DIST=trixie KBUILD_BUILD_USER=lightdistro KBUILD_BUILD_HOST=builder
# The persistent build volume may also contain older kernels without these drivers.
release=$(make -s kernelrelease)
package="../linux-image-${release}_${version}-1_amd64.deb"
test -s "$package" || { echo "Kernel package not found: $package" >&2; exit 1; }
rm -f /output/linux-image-*.deb
cp "$package" /output/
cp .config /output/kernel.config
