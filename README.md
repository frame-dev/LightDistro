# LightDistro

A small Debian 13 (Trixie) desktop with Xfce, the latest **stable** upstream Linux kernel, and the Calamares graphical hard-drive installer. Target: 64-bit Intel/AMD PCs (amd64). This is not an Apple Silicon operating system.

## Install without a terminal

1. Flash `artifacts/LightDistro-amd64.iso` to a USB drive with a graphical image writer such as Raspberry Pi Imager or balenaEtcher. Flashing overwrites that USB drive.
2. Boot the PC from the USB and choose **Live system** in the boot menu. Disable Secure Boot: the custom kernel and ISO bootloader are unsigned.
3. The Xfce desktop signs into the temporary live session automatically. Click **Install LightDistro** in the welcome window or on the desktop.
4. Choose your language, time zone, keyboard, disk layout and user account in Calamares. Review the proposed disk changes before confirming. **Erase disk deletes the selected drive's existing data.**
5. Finish, restart and remove the USB. Sign into your new account.

Installation copies the complete desktop from the USB and does not need an Internet connection. Use the network menu for Wi-Fi when desired. The temporary live user is `live` with password `live` if an authorization dialog asks. It is not copied into the installed system. The installed account is created by the installer.

Both legacy BIOS and x86-64 UEFI boot are intended. Start the USB in the same firmware mode you intend to use for the installed system. Use the installer's manual partitioning only if you understand the existing disk layout. Back up files before changing partitions.

## Build the ISO

On macOS (including Apple Silicon) or Linux, install and start Docker, then run:

```sh
./build.sh
```

Building is a developer task; installing the resulting OS is entirely graphical. Docker uses a native cross compiler for the kernel and an amd64 Linux container for Debian live-build. The live-build container needs privileged mode to mount its temporary filesystems. It mounts this project read-only and writes artifacts under `artifacts/` and named Docker volumes.

Allow several GB of downloads, at least 25 GB of free build space, and substantial build time. Apple Silicon emulates the amd64 image-building stage. `JOBS=4` is the default compile parallelism; change it with `JOBS=8 ./build.sh` if memory permits.

The build reads [kernel.org/releases.json](https://www.kernel.org/releases.json), selects `stable` (never a release candidate), verifies the source archive against kernel.org's SHA-256 list over HTTPS, builds the kernel Debian package, and installs that same kernel into the live and installed OS. `artifacts/kernel-source.json` records the exact version, source URL and hash; `kernel.config` records its configuration. HTTPS checksum validation is used; detached PGP verification is not currently implemented.

To reproduce a particular kernel build, use `KERNEL_VERSION=7.3.8 ./build.sh`. Debian package versions depend on the current Trixie repositories; this is not a bit-for-bit reproducible build.

Outputs:

- `artifacts/LightDistro-amd64.iso` — bootable USB/DVD image
- `artifacts/SHA256SUMS` — image checksum
- `artifacts/packages.txt` — included package versions
- `artifacts/linux-image-*.deb` — custom kernel package
- `artifacts/kernel-source.json` and `kernel.config` — kernel provenance
- `artifacts/build.log` and `live-build.log` — build diagnostics

The kernel work volume is `lightdistro-kernel`; the live image work volume is `lightdistro-live`. Use `./scripts/clean-build.sh` to discard only these project's temporary build volumes before a clean rebuild. It preserves output artifacts. Do not run two builds concurrently.

## Desktop and maintenance

Xfce, Thunar, Mousepad, Firefox ESR, NetworkManager, PipeWire, Bluetooth and Synaptic provide a usable desktop without a large office or development suite. A selection of common PC and virtual-machine drivers and Debian firmware is included. Hardware compatibility and idle RAM use must be measured on the target hardware; no minimum-memory claim has been validated.

Debian applications receive updates from Trixie, Trixie security and updates repositories. The custom upstream kernel is **not** updated by Debian's kernel metapackages. Rebuild the image for new upstream kernel releases and install the resulting kernel package on existing systems; kernel updates currently require administrator maintenance. Do not deploy unattended until a kernel update channel is provided.

The ISO is a development distribution. Test installation in a disposable VM before using a real drive. See `tests/README.md` for acceptance checks and `artifacts/README.md` for checks performed on the current artifact, when available.

## Source and licenses

Project scripts/configuration are available in this directory. Included Debian packages retain their own licenses; installed copyright notices are in `/usr/share/doc/*/copyright`. The kernel is GPL-2.0-only with the Linux syscall exception. Its exact unmodified upstream source is linked in `kernel-source.json`; the build configuration and all configuration changes are supplied here. Retain these with redistributed binary images and provide corresponding source in accordance with each package's license. Debian source packages are available from Debian's package mirrors.

After a build, run `./scripts/verify-image.sh` to verify its checksum, BIOS/UEFI boot entries, live filesystem, installer files and custom kernel before boot testing.
