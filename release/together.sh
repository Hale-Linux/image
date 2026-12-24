#!/bin/bash
# Fetches the sources that NEXT/versions.txt names, see fetch.sh. A new Memo and Hale's changes to it (memo-package) may not fit each
# other. Then one of them waits, or both, and everything else goes on with what Hale has: versions.txt and changed.txt say afterwards
# what was taken. waits.txt has the names of those that wait, title.txt and why.txt the words for a person; look.sh reads the title.
# usage: together.sh PUBLISHED NEXT FOLDER        PUBLISHED is the versions.txt of the published Hale
set -euo pipefail
(($# == 3)) || { sed -n '5s/^# //p' "$0" >&2; exit 64; }
here=$(dirname "$(realpath "$0")") published=$1 next=$2 folder=$3
tag() { awk -v name="$2" '$1 == name { print $2 }' "$1"; }
code=0; said=$("$here/fetch.sh" "$next/versions.txt" "$folder") || code=$?
if ((code != 3)); then echo "$said"; exit "$code"; fi
memo=$(tag "$next/versions.txt" memo) changes=$(tag "$next/versions.txt" memo-package) had=$(tag "$published" memo) hers=$(tag "$published" memo-package)
cp "$next/versions.txt" "$next/newest.txt"; cp "$next/changed.txt" "$next/tags.txt"
for waits in memo memo-package "memo memo-package"; do
    cp "$next/newest.txt" "$next/versions.txt"; cp "$next/tags.txt" "$next/changed.txt"
    for name in $waits; do
        if ! grep -q "^$name " "$next/changed.txt"; then continue 2; fi    # it is the one that Hale has
        sed -i "/^$name /d" "$next/changed.txt"; sed -i "s/^$name .*/$(grep "^$name " "$published")/" "$next/versions.txt"
    done
    rm -rf "$folder/memo" "$folder/memo-package"
    grep -E '^memo(-package)? ' "$next/versions.txt" > "$next/pair.txt"
    code=0; "$here/fetch.sh" "$next/pair.txt" "$folder" > /dev/null || code=$?
    if ((code == 3)); then continue; elif ((code)); then exit "$code"; fi
    case $waits in
        memo) who="Memo waits" keeps="Memo $had" ;;
        memo-package) who="the changes wait" keeps="its changes $hers" ;;
        *) who="both wait" keeps="Memo $had with the changes $hers" ;;
    esac
    echo "$waits" > "$next/waits.txt"
    echo "Memo $memo does not fit Hale's changes $changes; $who" > "$next/title.txt"
    echo "The first change that does not fit is \"$(sed -E 's/^does not fit: (\[PATCH[^]]*\] )?//' <<< "$said")\". Until it does, Hale keeps $keeps." \
        "Adapt the changes in memo-package (make newer-memo) and set a tag there. Were they made for a Memo without a tag, Memo needs one." > "$next/why.txt"
    cat "$next/title.txt" "$next/why.txt"
    exit 0
done
echo "$said"; exit 3
