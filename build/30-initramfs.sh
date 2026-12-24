#!/bin/bash
# Rebuild the initramfs with the boot splash and without server parts.
set -euo pipefail

kernels=(/usr/lib/modules/*)
[[ ${#kernels[@]} == 1 ]] || { echo "expected exactly one kernel, found: ${kernels[*]}" >&2; exit 1; }
kver=$(basename "${kernels[0]}")
export DRACUT_NO_XATTR=1
mkdir -p /var/roothome  # /root points there, dracut wants it to exist
# The start files get a copy of os-release. Without the number of this version they stay the same from one Hale to the
# next, and nobody has to download these 60 MB again.
release=/usr/lib/os-release
cp -p "$release" /tmp/os-release
sed -i -E '/^VERSION=/d; s/^(PRETTY_NAME="Hale) [0-9.]+"$/\1"/' "$release"
dracut --force --no-hostonly --kver "$kver" --reproducible --zstd "/usr/lib/modules/$kver/initramfs.img" "$kver"
cp -p /tmp/os-release "$release"
chmod 0600 "/usr/lib/modules/$kver/initramfs.img"
ls -la "/usr/lib/modules/$kver/initramfs.img"
