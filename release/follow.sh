#!/bin/bash
# Runs inside an installed Hale, as root, and only for a trial: from now on it follows another tag than 45, as if it had been
# installed from there. Nothing is downloaded; Hale Center finds the new version as it does for everybody.
# usage: follow.sh TAG
set -euo pipefail
(($# == 1)) || { sed -n '4s/^# //p' "$0" >&2; exit 64; }
# The disk is read-only below /sysroot. In a room of its own it is not, and that ends with this script.
if [[ -z ${ROOM:-} ]]; then ROOM=1 exec unshare -m bash "$0" "$1"; fi
mount -o remount,rw /sysroot
sed -i "s,hale-linux/hale:45\$,hale-linux/hale:$1," /ostree/deploy/default/deploy/*.origin
# bootc writes down what is new beside the image that it got last under the same name.
known=$(ostree refs | grep 'hale_3A_45$')
ostree refs --create="${known%45}$1" "$known"
echo "it follows $(bootc status --json | jq -r '.status.booted.image.image.image')"
