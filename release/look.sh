#!/bin/bash
# Is there anything to release? Writes versions.txt, changed.txt and name, a short name of this attempt, to the folder NEXT.
# usage: look.sh [--main] NEXT        --main as for newest.sh
#
# Ends with 0 when there is: a new tag, or a week without a release, because every build also brings what Fedora has repaired.
# Ends with 3 when nothing is new, or when these very versions failed before and the issue about them is still open: the same
# is not built again and again. What is held back like this does not hold back Fedora's repairs: after a week the published
# versions are built once more, and the file held says that something newer goes on waiting. What newest.sh finds odd lies in
# odd.txt. Needs gh, and GITHUB_REPOSITORY.
set -euo pipefail
here=$(dirname "$(realpath "$0")")
main=(); if [[ ${1:-} == --main ]]; then main=(--main); shift; fi
(($# == 1)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
mkdir -p "$1"; rm -f "$1/held"
published=${VERSIONS:-$here/versions.txt}
code=0; "$here/newest.sh" "${main[@]}" "$published" "$1/versions.txt" > "$1/changed.txt" 2> "$1/odd.txt" || code=$?
cat "$1/odd.txt" >&2; cat "$1/changed.txt"
((code == 0)) || exit 1
titles=$("$here/tell.sh" --open)
# A Memo and Hale's changes to it that did not fit each other wait as together.sh said, until one of the two has a newer tag.
# Everything else goes on without them.
tag() { awk -v name="$1" '$1 == name { print $2 }' "$next/versions.txt"; }
next=$1 waits=
case $(grep -F "Memo $(tag memo) does not fit Hale's changes $(tag memo-package); " <<< "$titles" | head -1) in
    *"; Memo waits") waits=memo ;; *"; the changes wait") waits=memo-package ;; *"; both wait") waits="memo memo-package" ;;
esac
for name in $waits; do
    echo "$name $(tag "$name") waits, see the issue"
    sed -i "/^$name /d" "$next/changed.txt"; sed -i "s/^$name .*/$(grep "^$name " "$published")/" "$next/versions.txt"
done
# The same list means the same attempt; for Fedora's repairs, which stand in no list, only within one week.
week=
failed() { { cat "$1/versions.txt"; echo -n "$week"; } | sha256sum | cut -c1-12 > "$1/name"; grep -qF "($(cat "$1/name"))" <<< "$titles"; }
why=; if failed "$1"; then why="these versions failed before, and the issue about it is open"; fi
if [[ ! -s $1/changed.txt ]]; then why="nothing is new"; fi
if [[ $why ]]; then
    last=$(gh release view -R "$GITHUB_REPOSITORY" --json publishedAt --jq .publishedAt); last=$(date -d "$last" +%s)
    if (($(date +%s) - last < 7 * 86400)); then echo "$why"; exit 3; fi
    # versions.txt is older than what the computers have then.
    if grep -q "is not written down" <<< "$titles"; then echo "a release has to be written down first"; exit 3; fi
    if [[ -s $1/changed.txt ]]; then cp "$1/changed.txt" "$1/held"; fi
    cp "$published" "$1/versions.txt"; : > "$1/changed.txt"; week=$(date +%G-%V)
    if failed "$1"; then echo "a week has passed, but the last attempt failed, and the issue about it is open"; exit 3; fi
    echo "a week has passed: it is time for what Fedora has repaired"
fi
