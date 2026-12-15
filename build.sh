#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v docker >/dev/null || { echo 'Install and start Docker Desktop (or Docker Engine on Linux).'; exit 1; }
docker info >/dev/null 2>&1 || { echo 'Start Docker before building.'; exit 1; }
mkdir -p artifacts
build_image() {
    docker build --build-arg "DEBIAN_IMAGE=${LIGHTDISTRO_DEBIAN_IMAGE:-debian:trixie}" "$@"
}
<<<<<<< HEAD
if [[ ${1:-} == --arm64 ]]; then
    build_image --platform linux/arm64 -f builder/Dockerfile.arm64 --output type=local,dest=artifacts .
    (
        cd artifacts
        if command -v sha256sum >/dev/null; then
            sha256sum -c LightDistro-arm64.iso.sha256
        else
            shasum -a 256 -c LightDistro-arm64.iso.sha256
        fi
    )
    printf '\nCreated and verified %s/artifacts/LightDistro-arm64.iso\n' "$PWD"
    exit 0
elif [[ ${1:-} == --wsl ]]; then
=======
if [[ ${1:-} == --wsl ]]; then
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    build_image --platform linux/amd64 -f builder/Dockerfile.wsl --output type=local,dest=artifacts .
    printf '\nCreated %s/artifacts/LightDistro.wsl\n' "$PWD"
    exit 0
fi
# Kernel compilation uses the host architecture with a cross compiler.
build_image -f builder/Dockerfile.kernel -t lightdistro-kernel-builder .
docker volume create lightdistro-kernel >/dev/null
docker run --rm -e JOBS="${JOBS:-4}" -e KERNEL_VERSION="${KERNEL_VERSION:-}" \
    -v lightdistro-kernel:/kernel -v "$PWD/artifacts:/output" \
    lightdistro-kernel-builder /scripts/build-kernel.sh
# Live-build needs a Linux kernel and mounts; privileged container contains only build paths.
build_image --platform linux/amd64 -f builder/Dockerfile -t lightdistro-live-builder .
docker volume create lightdistro-live >/dev/null
docker run --rm --privileged --platform linux/amd64 \
    -v lightdistro-live:/build -v "$PWD/artifacts:/output" \
    lightdistro-live-builder /project/scripts/build-live.sh
./scripts/verify-image.sh
printf '\nCreated and verified %s/artifacts/LightDistro-amd64.iso\n' "$PWD"
