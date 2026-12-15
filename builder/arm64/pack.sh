#!/bin/bash
set -euo pipefail
export LC_ALL=C
mkdir -p /out /iso/{EFI/BOOT,boot/grub,live,.disk}
cd /iso
cp /rootfs/boot/vmlinuz-*-arm64 live/vmlinuz
cp /rootfs/boot/initrd.img-*-arm64 live/initrd.img
cp /rootfs/usr/share/lightdistro/packages-arm64.txt /out/
printf 'LightDistro 1.0 ARM64\n' > .disk/info
cp .disk/info live/lightdistro-arm64
cp /build/grub.cfg boot/grub/grub.cfg
grub-mkstandalone -O arm64-efi -d /rootfs/usr/lib/grub/arm64-efi \
    --locales='' --fonts='' --modules='part_gpt part_msdos fat iso9660 search search_fs_file linux normal' \
    -o EFI/BOOT/BOOTAA64.EFI 'boot/grub/grub.cfg=/build/grub.cfg'
truncate -s 16M boot/grub/efi.img
mkfs.fat -n LIGHTEFI boot/grub/efi.img
mmd -i boot/grub/efi.img ::/EFI
mmd -i boot/grub/efi.img ::/EFI/BOOT
mcopy -i boot/grub/efi.img EFI/BOOT/BOOTAA64.EFI ::/EFI/BOOT/
mksquashfs /rootfs live/filesystem.squashfs -noappend -no-progress -comp zstd -b 1M \
    -processors 4 -mem 512M -wildcards -e 'dev/*' 'proc/*' 'sys/*' 'run/*' 'tmp/*' etc/hosts etc/resolv.conf
du -sb /rootfs | cut -f1 > live/filesystem.size
iso=/out/LightDistro-arm64.iso
xorriso -as mkisofs -R -J -joliet-long -V LIGHTDISTRO_ARM64 -A LightDistro \
    -e boot/grub/efi.img -no-emul-boot -o "$iso" /iso

# Read back the optical boot image and the actual packaged root filesystem.
xorriso -indev "$iso" -report_el_torito plain > /tmp/boot.txt
grep -E 'UEFI[[:space:]]+y' /tmp/boot.txt
xorriso -osirrox on -indev "$iso" -extract /live /tmp/live -extract /boot/grub/efi.img /tmp/efi.img
mcopy -i /tmp/efi.img ::/EFI/BOOT/BOOTAA64.EFI /tmp/boot.efi
file /tmp/boot.efi | grep -Ei 'aarch64|arm64'
file /tmp/live/vmlinuz | grep -i 'ARM64'
cmp live/vmlinuz /tmp/live/vmlinuz
cmp live/initrd.img /tmp/live/initrd.img
for path in usr/bin/zsh usr/bin/calamares usr/bin/xfce4-session etc/skel/.zshrc \
            usr/local/share/oh-my-zsh/themes/simple.zsh-theme usr/share/lightdistro/packages-arm64.txt; do
    unsquashfs -cat /tmp/live/filesystem.squashfs "$path" | cmp - "/rootfs/$path"
done
cd /out
sha256sum LightDistro-arm64.iso > LightDistro-arm64.iso.sha256
