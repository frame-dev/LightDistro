ARG DEBIAN_IMAGE=debian:trixie
FROM ${DEBIAN_IMAGE}
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    live-build debootstrap ca-certificates curl python3 xorriso isolinux \
    syslinux-common syslinux-utils grub-pc-bin grub-efi-amd64-bin mtools \
    dosfstools squashfs-tools apt-utils cpio file rsync && rm -rf /var/lib/apt/lists/*
WORKDIR /build
COPY config/ /project/config/
COPY scripts/build-live.sh scripts/check-iso.sh scripts/check-packages.sh /project/scripts/
# Windows checkouts can have CRLF text and no Unix executable bits. Restore
# Linux modes in the image before live-build copies these files into the ISO.
RUN LC_ALL=C grep -rIlZ '' /project | xargs -0 -r sed -i 's/\r$//' && \
    find /project -type d -exec chmod 755 {} + && \
    find /project -type f -exec chmod 644 {} + && \
    chmod 755 /project/scripts/*.sh /project/config/hooks/live/*.hook.* \
        /project/config/includes.chroot/usr/local/bin/* \
        /project/config/includes.chroot/etc/skel/Desktop/install-lightdistro.desktop
