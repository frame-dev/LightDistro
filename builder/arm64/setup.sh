#!/bin/bash
set -euo pipefail
cd /tmp/overlay
rm -f etc/apt/{preferences.d/lightdistro-virtualbox,sources.list.d/lightdistro-virtualbox.sources}
rm -f etc/systemd/system/{open-vm-tools,virtualbox-guest-utils}.service.d/lightdistro.conf
LC_ALL=C grep -rIlZ '' . | xargs -0 -r sed -i 's/\r$//'
find . -type d -exec chmod 755 {} +
find . -type f -exec chmod 644 {} +
chmod 755 usr/local/bin/* etc/skel/Desktop/install-lightdistro.desktop
cp -a . /
cd /

# Include storage transports for optical media and VM disks, including
# SATA optical drives in Parallels. Only add drivers present as modules.
images=(/boot/vmlinuz-*-arm64)
[[ ${#images[@]} == 1 && -s ${images[0]} ]]
version=${images[0]#/boot/vmlinuz-}
for driver in ahci virtio_pci virtio_mmio virtio_blk virtio_scsi scsi_mod sd_mod sr_mod \
              hv_vmbus hv_storvsc hv_netvsc hid_hyperv iso9660 isofs squashfs overlay loop \
              xhci_pci usb_storage uas nvme; do
    if modinfo -k "$version" -F filename "$driver" 2>/dev/null | grep -q '^/'; then
        echo "$driver" >> /etc/initramfs-tools/modules
    fi
done
printf 'MODULES=most\nCOMPRESS=zstd\n' > /etc/initramfs-tools/conf.d/lightdistro
for hook in /tmp/hooks/*.hook.chroot; do sh "$hook"; done
update-initramfs -u -k "$version"
lsinitramfs "/boot/initrd.img-$version" > /tmp/initrd.files
grep -Fx 'scripts/live' /tmp/initrd.files
grep -Eq '/virtio_blk\.ko(\.|$)' /tmp/initrd.files || grep -Fx 'CONFIG_VIRTIO_BLK=y' "/boot/config-$version"
grep -Eq '/ahci\.ko(\.|$)' /tmp/initrd.files || grep -Fx 'CONFIG_SATA_AHCI=y' "/boot/config-$version"
sh /tmp/check-packages.sh /var/lib/dpkg/status /tmp/arm64.list
test -x /usr/bin/chromium
test -x /usr/bin/codium
test -x /usr/bin/calamares-install-debian
test -s /usr/lib/grub/arm64-efi/linux.mod
install -d /usr/share/lightdistro
dpkg-query -W -f='${binary:Package}\t${Version}\n' > /usr/share/lightdistro/packages-arm64.txt

# Drop container-only defaults and per-build identities before first boot.
rm -f /usr/sbin/policy-rc.d /etc/apt/apt.conf.d/docker-* /etc/dpkg/dpkg.cfg.d/docker \
    /var/lib/dbus/machine-id /var/lib/systemd/random-seed /etc/ssh/ssh_host_* \
    /tmp/{setup.sh,check-packages.sh,arm64.list,initrd.files}
rm -rf /tmp/overlay /tmp/hooks
truncate -s 0 /etc/machine-id
ln -sf /etc/machine-id /var/lib/dbus/machine-id
printf 'lightdistro\n' > /etc/hostname
apt-get clean
rm -rf /var/lib/apt/lists/*
