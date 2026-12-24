#!/bin/bash
# Fetch every repository as versions.txt names it, for the scripts in tooling/colab.
# usage: fetch.sh VERSIONS FOLDER
#
# Memo gets the changes from memo-package/patches here, so that a new Memo needs no work on them as long as they fit. When they
# do not, this ends with 3 and names the first one: they have to be adapted in memo-package, and that needs a tag there.
set -euo pipefail
(($# == 2)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
versions=$(realpath "$1") folder=$2
mkdir -p "$folder"
one() {
    local name=$1 commit=$2 from=${HALE_GIT:-https://github.com/Hale-Linux}/$1 deep=(--depth 1)
    if [[ $name == memo ]]; then from=${MEMO_GIT:-https://github.com/BugraAkdemir/memo.git}; deep=(); fi  # am --3way looks into its history
    git init -q "$folder/$name"
    git -C "$folder/$name" fetch -q "${deep[@]}" "$from" "$commit"
    git -C "$folder/$name" -c advice.detachedHead=false checkout -q FETCH_HEAD
}
while read -r name _ commit; do
    if [[ -z $name || $name == \#* ]]; then continue; fi
    [[ $name =~ ^[a-z-]+$ && $commit =~ ^[0-9a-f]{40}$ ]] || { echo "fetch.sh: cannot read the line of '$name'" >&2; exit 1; }
    one "$name" "$commit"
done < "$versions"
if [[ -d $folder/memo ]]; then
    patches=("$(realpath "$folder")"/memo-package/patches/*.patch)
    if ! git -C "$folder/memo" -c user.name=Hale -c user.email=build@localhost -c commit.gpgsign=false am -q --3way "${patches[@]}" >&2; then
        echo "does not fit: $(git -C "$folder/memo" am --show-current-patch=raw | sed -n 's/^Subject: //p' | head -1)"
        exit 3
    fi
fi
