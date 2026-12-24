#!/bin/bash
# The number of the next Hale: one more than the last one, or the one in os-release when a person has raised it there.
# usage: number.sh OS-RELEASE LAST        LAST is the newest release, such as 0.2 or 0.2.7
set -euo pipefail
(($# == 2)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
written=$(sed -nE 's/^VERSION="([0-9.]+)"$/\1/p' "$1")
[[ $written =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ && $2 =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || { echo "number.sh: '$written' or '$2' is not a version" >&2; exit 1; }
IFS=. read -r major minor small <<< "$2"
if [[ $written != "$2" && $(printf '%s\n' "$written" "$2" | sort -V | tail -1) == "$written" ]]; then
    echo "$written"
else
    echo "$major.$minor.$((${small:-0} + 1))"
fi
