#!/bin/bash
# Rebuild the initramfs with the boot splash and without server parts.
set -euo pipefail

kernels=(/usr/lib/modules/*)
[[ ${#kernels[@]} == 1 ]] || { echo "expected exactly one kernel, found: ${kernels[*]}" >&2; exit 1; }
kver=$(basename "${kernels[0]}")
export DRACUT_NO_XATTR=1
mkdir -p /var/roothome  # /root points there, dracut wants it to exist
dracut --force --no-hostonly --kver "$kver" --reproducible --zstd "/usr/lib/modules/$kver/initramfs.img" "$kver"
chmod 0600 "/usr/lib/modules/$kver/initramfs.img"
ls -la "/usr/lib/modules/$kver/initramfs.img"
