#!/bin/bash
# The list of versions as it lies in the image, /usr/share/hale/versions.txt. Hale Center reads it.
# usage: inside.sh VERSIONS CHANGED        both as newest.sh writes them
set -euo pipefail
(($# == 2)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
echo "# What this Hale is made of: repository, tag, commit, and the tag before it where this version brought a new one."
awk 'FILENAME == ARGV[1] { was[$1] = $2; next } $1 != "" && $1 !~ /^#/ { print $1, $2, $3 ($1 in was ? " " was[$1] : "") }' "$2" "$1"
