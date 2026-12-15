# The ARM64 VM uses virtio or Hyper-V synthetic devices. Skip PC firmware
# and the x86 guest integrations, but keep all shared desktop and live tools.
{ sub(/#.*/, ""); sub(/\r$/, "") }
NF == 0 { next }
/^(open-vm-tools(-desktop)?|xserver-xorg-video-(vmware|radeon)|fasttrack-archive-keyring)$/ { next }
/^(amd64-microcode|intel-microcode|grub-pc-bin|grub-efi-amd64-bin|firmware-.*)$/ { next }
{ print }
END {
    print "linux-image-arm64"
    print "grub-efi-arm64-bin"
    print "live-boot-initramfs-tools"
    print "dbus-x11"
    print "dbus-user-session"
    print "libpam-systemd"
    print "init"
    print "procps"
    print "less"
    print "nano"
    print "busybox"
}
