#!/bin/bash
# Is there anything to release? Writes versions.txt, changed.txt and name, a short name of these versions, to the folder NEXT.
# usage: look.sh [--main] NEXT        --main as for newest.sh
#
# Ends with 0 when there is: a new tag, or a week without a release, because every build also brings what Fedora has repaired.
# Ends with 3 when nothing is new, or when these very versions failed before and the issue about them is still open: the same
# is not built again and again. What is held back like this does not hold back Fedora's repairs: after a week the published
# versions are built once more. What newest.sh finds odd lies in odd.txt. Needs gh, and GITHUB_REPOSITORY.
set -euo pipefail
here=$(dirname "$(realpath "$0")")
main=(); if [[ ${1:-} == --main ]]; then main=(--main); shift; fi
(($# == 1)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
mkdir -p "$1"
published=${VERSIONS:-$here/versions.txt}
code=0; "$here/newest.sh" "${main[@]}" "$published" "$1/versions.txt" > "$1/changed.txt" 2> "$1/odd.txt" || code=$?
cat "$1/odd.txt" >&2; cat "$1/changed.txt"
((code == 0)) || exit 1
titles=$("$here/tell.sh" --open)
# A Memo that Hale's changes do not fit waits for new changes. Everything else goes on without it.
memo=$(awk '$1 == "memo" { print $3 }' "$1/changed.txt")
if [[ $memo ]] && grep -q "^Memo $memo " <<< "$titles" && ! grep -q '^memo-package ' "$1/changed.txt"; then
    echo "Memo $memo waits for changes that fit"
    sed -i '/^memo /d' "$1/changed.txt"; sed -i "s/^memo .*/$(grep '^memo ' "$published")/" "$1/versions.txt"
fi
failed() { sha256sum < "$1/versions.txt" | cut -c1-12 > "$1/name"; grep -qF "($(cat "$1/name"))" <<< "$titles"; }
why=; if failed "$1"; then why="these versions failed before, and the issue about it is open"; fi
if [[ ! -s $1/changed.txt ]]; then why="nothing is new"; fi
if [[ $why ]]; then
    last=$(gh release view -R "$GITHUB_REPOSITORY" --json publishedAt --jq .publishedAt); last=$(date -d "$last" +%s)
    if (($(date +%s) - last < 7 * 86400)); then echo "$why"; exit 3; fi
    # versions.txt is older than what the computers have then.
    if grep -q "is not written down" <<< "$titles"; then echo "a release has to be written down first"; exit 3; fi
    cp "$published" "$1/versions.txt"; : > "$1/changed.txt"
    if failed "$1"; then echo "a week has passed, but the last attempt failed, and the issue about it is open"; exit 3; fi
    echo "a week has passed: it is time for what Fedora has repaired"
fi
