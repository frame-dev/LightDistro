#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-bios}
case "$mode" in bios|uefi|hp655) ;; *) echo 'Usage: test-vm.sh bios|uefi|hp655'; exit 1;; esac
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
hardware=(-m 3072 -drive "file=$disk,if=virtio,format=qcow2" -device virtio-vga -nic user,model=virtio-net-pci)
if [ "$mode" = hp655 ]; then
    # Bobcat has SSSE3 and SSE4a, and predates SSE4.1, SSE4.2 and AVX.
    hardware=(-accel tcg -cpu Opteron_G3,+ssse3,-misalignsse -m 2048
        -drive "file=$disk,if=ide,format=qcow2" -nic user,model=e1000)
fi
exec qemu-system-x86_64 -machine q35 -smp 2 -cdrom "$iso" -boot menu=on \
    "${hardware[@]}" "${firmware[@]}"
