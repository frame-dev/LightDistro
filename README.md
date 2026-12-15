# LightDistro

A Debian 13 (Trixie) desktop with Xfce and the Calamares graphical installer. The AMD64 PC image uses a custom upstream kernel. The ARM64 virtual machine image uses Debian's ARM64 kernel.

## ARM64 ISO for Apple Silicon and Windows on Arm

Use an ARM64 UEFI virtual machine. On Apple Silicon, use **Virtualize → Linux** in
[UTM](https://docs.getutm.app/guides/debian/) with the ARM64 ISO. On Windows on Arm,
use a hypervisor that supports ARM64 Linux guests and UEFI. Give the VM 4 GB of
memory, two CPUs and an empty 30 GB virtual disk. Attach the ISO as an optical
drive and disable Secure Boot in that VM. Choose **Live desktop and installer**.
For a permanent installation, open **Install LightDistro**, select only the empty
virtual disk, then eject the ISO when the installation finishes.

This is an experimental VM image. Direct boot on an Apple Silicon Mac requires
an [Apple-specific boot chain](https://asahilinux.org/docs/sw/tethered-boot/).
Physical Windows on Arm laptops may require device-specific firmware and drivers.
The ARM64 image does not provide those hardware-specific installation paths.

### Build the ARM64 ISO

Start Docker Desktop with Linux containers. Double-click **build-arm64.cmd**
on Windows or run `.\build.cmd -Arm64`. On macOS or Linux run
`bash build.sh --arm64`. An Intel/AMD host needs Docker's ARM64 emulation.
The build uses BuildKit, with no privileged container or host disk mounts.
To choose another Debian registry on Windows, use
`.\build.cmd -Arm64 -DebianImage public.ecr.aws/docker/library/debian:trixie`.

The outputs are `artifacts/LightDistro-arm64.iso`, `LightDistro-arm64.iso.sha256`
and `packages-arm64.txt` in the same directory. Verification checks the EFI
boot catalog, ARM64 loader, kernel, initramfs, desktop and shell files. A boot
test is still required on each hypervisor. The separate AMD64 and WSL builds
keep their original filenames.

## Install the AMD64 PC edition without a terminal

1. Flash `artifacts/LightDistro-amd64.iso` to a USB drive with a graphical image writer such as Raspberry Pi Imager or balenaEtcher. Flashing overwrites that USB drive.
2. Boot the PC from the USB and choose **Live system** in the boot menu. Disable Secure Boot: the custom kernel and ISO bootloader are unsigned.
3. The Xfce desktop signs into the temporary live session automatically. Click **Install LightDistro** in the welcome window or on the desktop.
4. Choose your language, time zone, keyboard, disk layout and user account in Calamares. Review the proposed disk changes before confirming. **Erase disk deletes the selected drive's existing data.**
5. Finish, restart and remove the USB. Sign into your new account.

Installation copies the complete desktop from the USB and does not need an Internet connection. Use the network menu for Wi-Fi when desired. The temporary live user is `live` with password `live` if an authorization dialog asks. It is not copied into the installed system. The installed account is created by the installer.

Both legacy BIOS and x86-64 UEFI boot are intended. Start the USB in the same firmware mode you intend to use for the installed system. Use the installer's manual partitioning only if you understand the existing disk layout. Back up files before changing partitions.

<<<<<<< HEAD
The same AMD64 image targets older AMD laptops such as the HP 655 with an E-300, E1-1200 or E2-1800 APU. It uses a generic x86-64 kernel with the legacy Radeon driver and firmware. Xfce starts with window compositing off to reduce GPU load. You can turn it on in Window Manager Tweaks. Boot the live USB first to check graphics and Wi-Fi on your laptop, since HP shipped several wireless adapters.

=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
## Run LightDistro in WSL 2

Double-click **`install-wsl.cmd`** on 64-bit Intel/AMD Windows. It checks WSL,
builds the package with Docker if missing or stale, verifies its SHA-256 checksum and
registers **LightDistro** under its own name. If Windows requires a restart,
reboot and run the same launcher again. Choose a Linux username and password
on first launch. The account uses Zsh and can run commands with `sudo`.
The installer also registers the bundled Hack fonts for your Windows account.
Restart Windows Terminal if the LightDistro profile initially shows a fallback
font. If you install the portable `.wsl` file directly, install
[Hack](https://github.com/source-foundry/Hack) separately on Windows.

Start it again from Windows Terminal or PowerShell with `wsl -d LightDistro`.
Existing distributions stay in place. The installer does not replace an
existing LightDistro registration.

This edition uses the WSL 2 kernel with systemd enabled. It includes Fastfetch, htop, Git, Maven
and OpenJDK 25. With WSLg, launch `thunar`, `mousepad` or `xfce4-terminal`
as individual windows. For a full Xfce desktop session, use the ISO.

### Build a portable WSL package

Run `.\build.cmd -Wsl` on Windows or `./build.sh --wsl` on Linux/macOS
with Docker BuildKit. This creates `artifacts/LightDistro.wsl`, its SHA-256 checksum
and `LightDistro.wsl.inputs` without building the ISO. The Windows launcher uses
the input hashes to detect changes to the packages, shell setup and WSL files.
On another PC with [WSL 2.4.4 or newer](https://learn.microsoft.com/windows/wsl/build-custom-distro),
install the package directly without Docker from the folder containing it.

```powershell
wsl --install --from-file .\LightDistro.wsl --name LightDistro --version 2
```

## Refresh both editions on Windows

Run `.\build.cmd -Both` from the checkout you edited. It builds WSL first, then
the ISO, and prints the verified paths. In VMware, select that exact ISO in
the CD/DVD settings and boot from it. A different checkout's `artifacts`
directory and an existing virtual hard disk still contain the old system.

If Docker Hub returns HTTP 429 while resolving Debian, the Windows launcher
retries once using Amazon ECR Public and keeps that registry for the remaining
stages. To select it from the start, run
`.\build.cmd -Both -DebianImage public.ecr.aws/docker/library/debian:trixie`.
You can also set `LIGHTDISTRO_DEBIAN_IMAGE` on Windows, Linux or macOS to a
trusted Debian Trixie image. An explicit choice disables automatic fallback.

Rebuilding leaves existing WSL registrations and home directories unchanged.
To test the new defaults alongside an existing LightDistro installation, use
a free registration name and create a new Linux user when prompted.

```powershell
wsl --install --from-file .\artifacts\LightDistro.wsl --name LightDistro-Test --version 2
wsl -d LightDistro-Test
```

## Build the ISO

### Windows (Intel/AMD 64-bit)

Double-click **`build.cmd`** in the project folder. Keep the full checkout together.
Use Windows 10/11 with hardware virtualization enabled, an Internet connection
and at least 25 GB free for Docker's build data.

The launcher reuses a running Linux Docker engine. Otherwise it checks WSL 2,
installs or updates it if needed, downloads and verifies the signed Docker Desktop
installer if missing, and starts Docker Desktop. Approve the Windows administrator
prompt for WSL if shown. If asked to restart, reboot and open `build.cmd` again.
Complete Docker Desktop's first-run prompts. Use Linux containers.

Docker downloads Debian, the compiler, kernel sources and ISO tools. The launcher
then builds and checks `artifacts\LightDistro-amd64.iso`. No separate Git Bash,
Python or Linux distribution installation is needed.

From PowerShell, use `.\build.cmd -NoPause` for unattended runs after setup.
To change the compiler job count or pin a kernel version, run
`.\build.cmd -Jobs 8 -KernelVersion 7.3.8`. Arguments skip the final keypress.

### macOS and Linux

On macOS (including Apple Silicon) or Linux, install and start Docker, then run:

```sh
./build.sh
```

### Build details

Docker uses a native cross compiler for the kernel and an amd64 Linux container for Debian live-build. The live-build container needs privileged mode to mount its temporary filesystems. Docker copies the build scripts and configuration into the builder images and restores Linux line endings and permissions there. Build data stays in named Docker volumes and outputs go to `artifacts/`.

Allow several GB of downloads, at least 25 GB of free build space, and substantial build time. Apple Silicon emulates the amd64 image-building stage. `JOBS=4` is the default compile parallelism; change it with `JOBS=8 ./build.sh` if memory permits.

The build reads [kernel.org/releases.json](https://www.kernel.org/releases.json), selects `stable` (never a release candidate), verifies the source archive against kernel.org's SHA-256 list over HTTPS, builds the kernel Debian package, and installs that same kernel into the live and installed OS. `artifacts/kernel-source.json` records the exact version, source URL and hash; `kernel.config` records its configuration. HTTPS checksum validation is used; detached PGP verification is not currently implemented.

To reproduce a particular kernel build, use `KERNEL_VERSION=7.3.8 ./build.sh`. Debian package versions depend on the current Trixie repositories; this is not a bit-for-bit reproducible build.

Outputs:

- `artifacts/LightDistro-amd64.iso` — bootable USB/DVD image
- `artifacts/SHA256SUMS` — image checksum
- `artifacts/packages.txt` — included package versions
- `artifacts/linux-image-*.deb` — custom kernel package
- `artifacts/kernel-source.json` and `kernel.config` — kernel provenance
- `artifacts/live-build.log` — live image build diagnostics

The kernel work volume is `lightdistro-kernel`; the live image work volume is `lightdistro-live`. Use `./scripts/clean-build.sh` to discard only these project's temporary build volumes before a clean rebuild. It preserves output artifacts. Do not run two builds concurrently.

## Desktop and maintenance

<<<<<<< HEAD
The Xfce desktop includes Thunar, Mousepad, Chromium, VSCodium, NetworkManager, PipeWire, Bluetooth and Synaptic. Chromium is the default browser. VSCodium is available offline from the application menu and receives updates through its signed APT repository after installation. Bash remains available for scripts. **Fastfetch, htop, OpenJDK 25 JDK, Maven and Git** are preinstalled and available offline. Run `fastfetch` for a system summary.

### Themes, icons and login

Open **LightDistro Appearance** from the applications menu or the live welcome window. Greybird, Arc and Yaru each have a dark and light preset with matching Papirus icons and Xfce window borders. All six presets are available offline. Use Xfce's Appearance settings to mix individual themes and icon sets.
=======
The Xfce desktop includes Thunar, Mousepad, Firefox ESR, NetworkManager, PipeWire, Bluetooth and Synaptic. Bash remains available for scripts. **Fastfetch, htop, OpenJDK 25 JDK, Maven and Git** are preinstalled and available offline. Run `fastfetch` for a system summary.

### Themes, icons and login

Open **LightDistro Appearance** from the applications menu or the live welcome window. Dark pairs Greybird-dark with Papirus-Dark icons. Light pairs Greybird with Papirus-Light. Each preset also changes Xfce window borders. Use Xfce's Appearance settings to mix individual themes and icon sets.
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b

Pick **Alpine Moon**, **Amber Dunes**, **Polar Silk** or **LightDistro Classic** separately. The selection applies to all connected displays on the default shared workspace background. Signing in again preserves your selection. New displays start with Alpine Moon.

![Top row shows Alpine Moon and Amber Dunes. Bottom row shows Polar Silk and LightDistro Classic.](docs/wallpapers.png)

The installed system uses the dark LightDM login screen with Alpine Moon and the LightDistro leaf. Open **LightDM GTK+ Greeter Settings** with administrator rights to change the system login theme, icons or background. The wallpapers are in `/usr/share/backgrounds/lightdistro/`. The live image still signs in automatically.

### Hardware and networking

Open **LightDistro Hardware** before or after installing to check the system overview, radio blocks, network devices, disks, PCI drivers, USB devices and audio. Use the panel network menu to join Wi-Fi and **Bluetooth** to pair devices. The viewer runs local checks without administrator rights.

The ISO includes drivers and firmware for a range of Intel, Realtek, Qualcomm Atheros, MediaTek, Broadcom and Marvell adapters. It also includes USB Ethernet and tethering drivers, Bluetooth audio, UVC webcam and SD card support, Xfce Power Manager, and exFAT and NTFS utilities. Compatibility depends on the exact chipset and available firmware.

VMs typically see a virtual Ethernet adapter even when the host uses Wi-Fi. For a radio test, use physical hardware or attach a spare USB adapter to the guest. WSL uses the Windows host's networking and its own kernel. The Xfce login screen and hardware drivers are ISO features.

### Shell and fonts

The live session, new installed accounts and WSL use Zsh with [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh),
the `simple` theme and [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions).
Type the start of a previous command and press Right Arrow to accept the suggestion.
Xfce Terminal uses Hack. Both images include Hack and Powerline Symbols.

The shared build hook fetches pinned GitHub revisions into `/usr/local/share/oh-my-zsh`.
Shell startup works offline and automatic framework updates are disabled. Customize
`~/.zshrc` per account. Rebuild the images to apply changes to the bundled versions.

Both builds test the prompt and a history suggestion as an unprivileged user.
They compare the packaged `/etc/skel/.zshrc` with the source file and check the
packaged dpkg database against `config/package-lists/common.list.chroot`.
The ISO also checks the desktop, installer and VirtualBox packages.

### VMware and VirtualBox guests

Use the same `artifacts/LightDistro-amd64.iso` for either hypervisor. Create a Debian 64-bit VM with two CPUs, 4 GB RAM and a new 30 GB virtual disk. Attach the ISO as a virtual DVD, disable Secure Boot and boot the VM. Eject the ISO after installation.

| Host software | Suggested virtual hardware | Guest integration |
| --- | --- | --- |
| VMware Workstation | SATA, NVMe, LSI Logic or PVSCSI disk and VMXNET3 networking | Open VM Tools and desktop integration |
| VirtualBox | SATA disk, Intel PRO/1000 networking and VMSVGA graphics | VirtualBox guest utilities and X11 client |

If VMware shows a disk but the installer cannot find it, open **LightDistro Hardware → Disks** in the live session. Older images without the LSI Logic driver can boot from a SATA DVD while missing a SCSI disk. Boot a rebuilt ISO or power off the VM and add a new SATA virtual disk. Confirm the target by controller and model before erasing anything.

The guest services start only on their matching hypervisor. Enable shared clipboard or folders in the VM settings if needed. To access VirtualBox auto-mounted shares, run `sudo adduser "$USER" vboxsf` in the guest and sign out and back in.

The build uses [Debian Fast Track](https://fasttrack.debian.net/) for `virtualbox-guest-utils` and `virtualbox-guest-x11`. APT verifies the archive with Debian's Fast Track keyring and limits it to those two packages. The installed system keeps this source for updates. Guest drivers come from the custom kernel.

### Updates

Debian applications receive updates from Trixie, Trixie security and updates repositories. The custom upstream kernel is **not** updated by Debian's kernel metapackages. Rebuild the image for new upstream kernel releases and install the resulting kernel package on existing systems; kernel updates currently require administrator maintenance. Do not deploy unattended until a kernel update channel is provided.

The ISO is a development distribution. Test installation in a disposable VM before using a real drive. See `tests/README.md` for acceptance checks and `artifacts/README.md` for checks performed on the current artifact, when available.

## Source and licenses

Project scripts/configuration are available in this directory. Included Debian packages retain their own licenses; installed copyright notices are in `/usr/share/doc/*/copyright`. The kernel is GPL-2.0-only with the Linux syscall exception. Its exact unmodified upstream source is linked in `kernel-source.json`; the build configuration and all configuration changes are supplied here. Retain these with redistributed binary images and provide corresponding source in accordance with each package's license. Debian source packages are available from Debian's package mirrors.

After a macOS or Linux build, run `./scripts/verify-image.sh` to verify its checksum, BIOS/UEFI boot entries, live filesystem, installer files and custom kernel before boot testing. The Windows launcher runs these checks automatically.
