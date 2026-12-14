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

## QEMU

`./scripts/test-vm.sh bios` starts an isolated VM with a new disk. `./scripts/test-vm.sh uefi` uses OVMF; set `OVMF_CODE` and `OVMF_VARS` if automatic discovery cannot find the firmware. macOS/ARM uses emulation and is slower. The VM script reuses only its own named virtual disk; use a different `VM_NAME` for a new test. It never selects a host disk.
