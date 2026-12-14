#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Read-only inspection of the ISO; no installation and no physical disks.
docker run --rm --platform linux/amd64 -v "$PWD/artifacts:/output:ro" \
    lightdistro-live-builder /project/scripts/check-iso.sh
