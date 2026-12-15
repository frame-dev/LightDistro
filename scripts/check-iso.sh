#!/bin/bash
set -euo pipefail
cd /output
sha256sum -c SHA256SUMS
xorriso -indev LightDistro-amd64.iso -report_el_torito plain 2>&1 | tee /tmp/boot-report
grep -q "BIOS" /tmp/boot-report
grep -q "UEFI" /tmp/boot-report
xorriso -osirrox on -indev LightDistro-amd64.iso \
    -extract /live/filesystem.squashfs /tmp/root.squashfs >/dev/null 2>&1
unsquashfs -cat /tmp/root.squashfs etc/os-release | grep -q "ID=lightdistro"
unsquashfs -cat /tmp/root.squashfs etc/calamares/settings.conf | grep -q "branding: lightdistro"
unsquashfs -cat /tmp/root.squashfs etc/calamares/modules/users.conf | grep -Eq '^[[:space:]]+shell: /usr/bin/zsh$'
unsquashfs -cat /tmp/root.squashfs etc/adduser.conf | grep -Fxq 'DSHELL=/usr/bin/zsh'
unsquashfs -cat /tmp/root.squashfs etc/default/useradd | grep -Fxq 'SHELL=/usr/bin/zsh'
unsquashfs -cat /tmp/root.squashfs etc/skel/.zshrc | cmp - /project/config/includes.chroot/etc/skel/.zshrc
unsquashfs -cat /tmp/root.squashfs var/lib/dpkg/status > /tmp/dpkg-status
<<<<<<< HEAD
printf '%s\n' arc-theme yaru-theme-gtk codium virtualbox-guest-utils virtualbox-guest-x11 > /tmp/hook-packages
/project/scripts/check-packages.sh /tmp/dpkg-status /project/config/package-lists/*.list.chroot \
    /project/config/package-lists/*.list.chroot_live /tmp/hook-packages
for config in etc/xdg/mimeapps.list etc/xdg/xfce4/helpers.rc \
    etc/apt/sources.list.d/lightdistro-vscodium.sources etc/apt/preferences.d/lightdistro-vscodium \
    etc/apt/keyrings/lightdistro-vscodium.asc; do
    unsquashfs -cat /tmp/root.squashfs "$config" | cmp - "/project/config/includes.chroot/$config"
done
unsquashfs -cat /tmp/root.squashfs etc/ssl/certs/ca-certificates.crt | grep "BEGIN CERTIFICATE" >/dev/null
codium_desktop=$(unsquashfs -cat /tmp/root.squashfs usr/share/codium/resources/app/product.json |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["linuxDesktopName"])')
unsquashfs -cat /tmp/root.squashfs "usr/share/applications/${codium_desktop%.desktop}.desktop" |
    grep -Fx 'Name=VSCodium' >/dev/null
=======
printf '%s\n' virtualbox-guest-utils virtualbox-guest-x11 > /tmp/guest-packages
/project/scripts/check-packages.sh /tmp/dpkg-status /project/config/package-lists/*.list.chroot \
    /project/config/package-lists/*.list.chroot_live /tmp/guest-packages
unsquashfs -cat /tmp/root.squashfs etc/ssl/certs/ca-certificates.crt | grep "BEGIN CERTIFICATE" >/dev/null
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
unsquashfs -ll /tmp/root.squashfs > /tmp/files
for required in usr/bin/calamares usr/bin/pkexec usr/sbin/grub-install \
    usr/bin/zsh etc/skel/.zshrc usr/bin/htop usr/bin/git usr/bin/mvn usr/bin/javac \
    usr/bin/fastfetch usr/bin/nmcli usr/bin/blueman-manager usr/sbin/rfkill \
<<<<<<< HEAD
    usr/bin/chromium usr/bin/codium usr/share/applications/chromium.desktop \
    usr/lib/chromium/chrome-sandbox usr/lib/firmware/radeon/PALM_me.bin usr/lib/firmware/radeon/PALM_pfp.bin \
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    usr/local/bin/lightdistro-hardware usr/local/bin/lightdistro-appearance \
    usr/share/applications/lightdistro-hardware.desktop usr/share/applications/lightdistro-appearance.desktop \
    etc/xdg/autostart/lightdistro-background.desktop etc/lightdm/lightdm-gtk-greeter.conf \
    usr/share/pixmaps/lightdistro.svg usr/share/backgrounds/lightdistro/alpine-moon.svg \
    usr/share/backgrounds/lightdistro/amber-dunes.svg usr/share/backgrounds/lightdistro/polar-silk.svg \
    usr/share/themes/Greybird-dark/gtk-3.0/gtk.css usr/share/themes/Greybird/gtk-3.0/gtk.css \
<<<<<<< HEAD
    usr/share/themes/Arc-Dark/xfwm4/themerc usr/share/themes/Arc/xfwm4/themerc \
    usr/share/themes/Yaru-dark/xfwm4/themerc usr/share/themes/Yaru/xfwm4/themerc \
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    usr/share/icons/Papirus-Dark/index.theme usr/share/icons/Papirus-Light/index.theme \
    usr/share/fonts/opentype/PowerlineSymbols.otf usr/share/fonts/truetype/hack/Hack-Regular.ttf \
    etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml \
    usr/local/share/oh-my-zsh/oh-my-zsh.sh usr/local/share/oh-my-zsh/themes/simple.zsh-theme \
    usr/local/share/oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh \
    usr/local/share/oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
    usr/bin/vmtoolsd usr/sbin/VBoxService usr/bin/VBoxClient \
    etc/apt/sources.list.d/lightdistro-virtualbox.sources \
    etc/apt/preferences.d/lightdistro-virtualbox \
    usr/bin/unsquashfs usr/sbin/mkfs.fat usr/sbin/mkfs.ext4 \
    usr/lib/x86_64-linux-gnu/qt6/plugins/platforms/libqxcb.so \
    usr/lib/user-setup/user-setup-apply usr/libexec/polkit-mate-authentication-agent-1 \
    usr/local/bin/lightdistro-welcome usr/lib/calamares/modules/lightdistro-finish/main.py; do
    grep -Fq "squashfs-root/$required" /tmp/files || {
        echo "Missing ISO file: /$required" >&2
        exit 1
    }
done
version=$(python3 -c 'import json; print(json.load(open("kernel-source.json"))["version"])')
release="$version-lightdistro"
# Verify the kernel shipped to the installed system and the one the live DVD boots.
unsquashfs -cat /tmp/root.squashfs "boot/config-$release" > /tmp/installed.config
<<<<<<< HEAD
for feature in CPU_SUP_AMD BLK_DEV_SD FUSION FUSION_SPI FUSION_SAS VMWARE_PVSCSI SATA_AHCI BLK_DEV_NVME; do
=======
for feature in BLK_DEV_SD FUSION FUSION_SPI FUSION_SAS VMWARE_PVSCSI SATA_AHCI BLK_DEV_NVME; do
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    grep -Fxq "CONFIG_${feature}=y" /tmp/installed.config || {
        echo "ISO kernel lacks built-in CONFIG_${feature}. Rebuild the kernel and ISO." >&2
        exit 1
    }
done
<<<<<<< HEAD
if grep -Fxq 'CONFIG_X86_NATIVE_CPU=y' /tmp/installed.config; then
    echo 'ISO kernel uses the build host CPU target.' >&2
    exit 1
fi
for feature in DRM_RADEON MOUSE_PS2 SERIO_I8042 ATH9K BRCMSMAC RT2800PCI \
    RFKILL IWLWIFI ATH11K_PCI BRCMFMAC_PCIE RTW89_8852BE MT76x2E MT7921U \
=======
for feature in RFKILL IWLWIFI ATH11K_PCI BRCMFMAC_PCIE RTW89_8852BE MT76x2E MT7921U \
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    BT_HCIBTUSB BT_HCIBTUSB_MTK BT_HCIBTUSB_RTL BT_HCIBTUSB_BCM UHID USB_RTL8152 USB_VIDEO_CLASS; do
    grep -Eq "^CONFIG_${feature}=[ym]$" /tmp/installed.config || {
        echo "ISO kernel lacks CONFIG_${feature}. Rebuild the kernel and ISO." >&2
        exit 1
    }
done
cmp kernel.config /tmp/installed.config
xorriso -osirrox on -indev LightDistro-amd64.iso \
    -extract /live/vmlinuz /tmp/live-kernel >/dev/null 2>&1
unsquashfs -cat /tmp/root.squashfs "boot/vmlinuz-$release" | cmp - /tmp/live-kernel
grep -q "boot/initrd.img-$version-lightdistro" /tmp/files
grep -q "linux-image-$version-lightdistro" packages.txt
printf "ISO structure, boot entries, installer, desktop tools, VM guest tools and kernel checks passed.\n"
