#!/bin/bash
# What is new, for people: the changes of every repository since the last release, from the output of newest.sh.
# usage: notes.sh NUMBER FOLDER < CHANGED        FOLDER is that of fetch.sh
set -euo pipefail
(($# == 2)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
echo "Kurulu bilgisayarlar Hale $1 sürümünü güncelleme olarak alır: Hale Merkezi, *Güncellemeler*. Yeniden kurmak gerekmez."
echo
echo "Installed computers get Hale $1 as an update: Hale Center, *Updates*. Nothing has to be installed again."
echo
echo "Fedora'nın bugüne kadarki düzeltmeleri de içindedir. · Fedora's repairs up to today are part of it."
while read -r name old new from to; do
    where=Hale-Linux/$name
    if [[ $name == memo ]]; then where=BugraAkdemir/memo; fi
    if [[ $old == - ]]; then old=${from:0:7}; fi
    printf '\n### %s %s\n\n' "$name" "$new"
    # The commits themselves, without merges; the whole list is one click away.
    if git -C "$2/$name" fetch -q --filter=blob:none --unshallow "https://github.com/$where" "$to" 2>/dev/null || git -C "$2/$name" cat-file -e "$from" 2>/dev/null; then
        git -C "$2/$name" log -20 --no-merges --format='* %s' "$from..$to"
    fi
    printf '\n[All changes](https://github.com/%s/compare/%s...%s)\n' "$where" "$from" "$to"
done
