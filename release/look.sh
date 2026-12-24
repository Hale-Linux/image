#!/bin/bash
# Is there anything to release? Writes versions.txt, changed.txt and name, a short name of these versions, to the folder NEXT.
# usage: look.sh [--main] NEXT        --main as for newest.sh
#
# Ends with 0 when there is. Ends with 3 when nothing is new, or when these very versions failed before and the issue about
# them is still open: the same is not built again and again. Needs gh, and GITHUB_REPOSITORY.
set -euo pipefail
here=$(dirname "$(realpath "$0")")
main=(); if [[ ${1:-} == --main ]]; then main=(--main); shift; fi
(($# == 1)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
mkdir -p "$1"
"$here/newest.sh" "${main[@]}" "${VERSIONS:-$here/versions.txt}" "$1/versions.txt" > "$1/changed.txt"
cat "$1/changed.txt"
sha256sum < "$1/versions.txt" | cut -c1-12 > "$1/name"
if [[ ! -s $1/changed.txt ]]; then echo "nothing is new"; exit 3; fi
titles=$(gh issue list -R "$GITHUB_REPOSITORY" --state open --limit 200 --json title --jq '.[].title')
if grep -qF "($(cat "$1/name"))" <<< "$titles"; then echo "these versions failed before, and the issue about it is open"; exit 3; fi
