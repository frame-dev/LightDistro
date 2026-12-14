#!/bin/bash
set -euo pipefail
# Only remove this project's build caches. Never touch disks or output files.
docker volume rm lightdistro-kernel lightdistro-live
