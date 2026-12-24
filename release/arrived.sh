#!/bin/bash
# Closes the issues about a Memo and Hale's changes to it that did not fit each other, when both are in the published Hale, or newer
# ones. Until then such an issue stays open, whatever else is released.
# usage: arrived.sh VERSIONS NUMBER        VERSIONS is the versions.txt of Hale NUMBER; for the rest see tell.sh
set -euo pipefail
(($# == 2)) || { sed -n '4s/^# //p' "$0" >&2; exit 64; }
here=$(dirname "$(realpath "$0")")
tag() { awk -v name="$1" '$1 == name { print $2 }' "$versions"; }
reached() { [[ $(printf '%s\n' "$1" "$2" | sort -V | tail -1) == "$2" ]]; }
versions=$1 memo=$(tag memo) changes=$(tag memo-package)
"$here/tell.sh" --open | sed -nE "s/^Memo (v[0-9.]+) does not fit Hale's changes (v[0-9.]+);.*/\1 \2/p" | while read -r one its; do
    if reached "$one" "$memo" && reached "$its" "$changes"; then
        "$here/tell.sh" --done "^Memo $one does not fit Hale's changes $its;" "Memo $memo with the changes $changes is in Hale $2."
    fi
done
