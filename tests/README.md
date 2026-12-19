# Acceptance checks

Run `python3 -m unittest discover -s tests -v` for source/configuration checks.

A successful source check or ISO build does not prove installation works. Before release:

1. Boot the ISO in an amd64 VM with 2+ GB RAM and a new, empty virtual disk (20+ GB). Test BIOS and UEFI separately. Never pass through a physical drive.
2. Confirm Xfce autologin and welcome appear. Run `uname -r` for verification; this developer check is not part of the installation flow.
3. Disconnect the VM's network. Open Install LightDistro, complete language/keyboard/timezone/user setup, choose the disposable disk and confirm installation.
4. Confirm progress finishes successfully, eject the ISO and reboot from the virtual disk.
5. Confirm the installed system boots the custom kernel, asks for the new account's password, has no live user, and has working networking, display, sound, restart and shutdown.
6. Verify there is no passwordless live sudo rule, no live autologin and no installer shortcut on the installed desktop.
7. Repeat with UEFI/GPT and BIOS partitioning; test manual partitioning separately before advertising dual boot or encrypted installs.

## Desktop and VM guest checks

In both the live desktop and installed account, open Xfce Terminal. Check that
`echo "$ZSH_VERSION"` prints a version and `getent passwd "$USER"` ends in
`/usr/bin/zsh`. Check `fastfetch`, `htop --version`, `git --version`, `javac -version`
and `mvn --version`. Both the compiler and Maven should report Java 25.

With networking disabled, start a new shell and check `echo "$ZSH_THEME"` prints
`simple`. Run `echo lightdistro-suggestion`, type `echo lightdistro-sug` and press
Right Arrow to accept the remaining text. Check that
`printf '\uE0B0 \uE0B2 \u2714 \u2717\n'` renders two separators, a check and a
cross in Xfce Terminal and in the LightDistro Windows Terminal profile.

Test VMware Workstation with an LSI Logic parallel SCSI disk as the only
hard disk and the ISO on a SATA DVD drive. Confirm that `lsblk -d -o NAME,SIZE,MODEL,TRAN`
lists the disk, that Calamares offers it, and that the installed system boots
without the DVD. Repeat with LSI SAS, PVSCSI and SATA disks in separate VMs.

Repeat the offline installation in VMware and VirtualBox. Check network access
before disconnecting and verify that the installer can see the virtual disk.
Resize the VM window and test clipboard sharing with the host feature enabled.
In VMware, check `systemctl is-active open-vm-tools` and `vmware-toolbox-cmd -v`.
In VirtualBox, check `systemctl is-active virtualbox-guest-utils` and
`VBoxControl --version`. Verify that the other guest service stays inactive.
On QEMU, both services should stay inactive.

## Desktop appearance and devices

1. On the live desktop, open LightDistro Appearance. Check all four previews and apply each wallpaper. Try both variants of Greybird, Arc and Yaru. Verify icon, window border and GTK style changes while the wallpaper stays selected.
2. After installation, check the Alpine Moon greeter, clock, keyboard layout and power controls. Sign in, switch wallpapers, sign out and back in. Check that the selected desktop wallpaper persists and the greeter stays separate.
3. Open LightDistro Hardware, check the virtual disk model and controller, and refresh the tabs. With no Bluetooth adapter attached, confirm the other tabs still work.
4. On supported hardware or with spare USB adapters passed to a guest, connect to Wi-Fi, pair headphones, select them in Sound and play audio. Test reconnecting after suspend. Verify Ethernet, an SD card and a UVC webcam where available.

## WSL 2

Build with `.\build.cmd -Wsl` and use a fresh registration name for testing.
Run `wsl --install --from-file .\artifacts\LightDistro.wsl --name LightDistro-Test --version 2`.
Create a user, check `id -u` reports 1000, and verify `sudo -v` accepts
the new password. Run the desktop tool checks above. Launch Mousepad if WSLg
is available. Exit and reopen with `wsl -d LightDistro-Test` to check that
your account persists and the setup prompt does not repeat.

## QEMU

`./scripts/test-vm.sh bios` starts an isolated VM with a new disk. `./scripts/test-vm.sh uefi` uses OVMF; set `OVMF_CODE` and `OVMF_VARS` if automatic discovery cannot find the firmware. macOS/ARM uses emulation and is slower. The VM script reuses only its own named virtual disk; use a different `VM_NAME` for a new test. It never selects a host disk.

`./scripts/test-vm.sh hp655` uses legacy BIOS, 2 GiB of RAM, a SATA disk and an older AMD CPU model with SSSE3 and SSE4a. In the live session, open Xfce's Web Browser launcher and VSCodium, and check that `xdg-mime query default x-scheme-handler/https` returns `chromium.desktop`. Repeat after an offline install. Try the live USB on a physical HP 655 to validate its Radeon graphics, Wi-Fi, sound and suspend.

## Parallels Desktop on Apple silicon

Use `LightDistro-arm64.iso` in a new ARM Linux VM with UEFI, two CPUs, 4 GB
of RAM and an empty 30 GB disk. Check that the optical image starts the Xfce
live session and that Calamares sees the virtual hard disk. Complete an
offline installation, disconnect the ISO, and check that the VM boots from
its own disk. Verify networking, display and input using the default VM
hardware.
