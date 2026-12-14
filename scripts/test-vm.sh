#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-bios}
case "$mode" in bios|uefi) ;; *) echo 'Usage: test-vm.sh bios|uefi'; exit 1;; esac
name=${VM_NAME:-lightdistro-test-$mode}
case "$name" in *[!a-zA-Z0-9_-]*) echo 'Invalid VM_NAME'; exit 1;; esac
command -v qemu-system-x86_64 >/dev/null
iso="$PWD/artifacts/LightDistro-amd64.iso"
test -f "$iso" || { echo 'Build the ISO first.'; exit 1; }
mkdir -p artifacts/vm
disk="$PWD/artifacts/vm/$name.qcow2"
test -e "$disk" || qemu-img create -f qcow2 "$disk" 24G
firmware=()
if [ "$mode" = uefi ]; then
    for prefix in /opt/homebrew/share/qemu /usr/share/OVMF /usr/share/edk2/x64; do
        for variant in edk2-x86_64-code.fd OVMF_CODE_4M.fd OVMF_CODE.fd; do
            if [ -f "$prefix/$variant" ]; then : "${OVMF_CODE:=$prefix/$variant}"; fi
        done
        for variant in edk2-i386-vars.fd OVMF_VARS_4M.fd OVMF_VARS.fd; do
            if [ -f "$prefix/$variant" ]; then : "${OVMF_VARS:=$prefix/$variant}"; fi
        done
    done
    : "${OVMF_CODE:?Set OVMF_CODE to your OVMF code firmware}"
    : "${OVMF_VARS:?Set OVMF_VARS to the matching OVMF variables template}"
    test -e "artifacts/vm/$name-vars.fd" || cp "$OVMF_VARS" "artifacts/vm/$name-vars.fd"
    firmware=(-drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" -drive "if=pflash,format=raw,file=$PWD/artifacts/vm/$name-vars.fd")
fi
exec qemu-system-x86_64 -machine q35 -m 3072 -smp 2 \
    -drive "file=$disk,if=virtio,format=qcow2" -cdrom "$iso" -boot menu=on \
    -device virtio-vga -nic user,model=virtio-net-pci "${firmware[@]}"
