FROM debian:trixie
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    live-build debootstrap ca-certificates curl python3 xorriso isolinux \
    syslinux-common syslinux-utils grub-pc-bin grub-efi-amd64-bin mtools \
    dosfstools squashfs-tools apt-utils cpio file rsync && rm -rf /var/lib/apt/lists/*
WORKDIR /build
