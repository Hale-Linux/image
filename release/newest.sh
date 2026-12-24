#!/bin/bash
# Which repositories have a newer tag than the published Hale?
#
# usage: newest.sh [--main] VERSIONS [NEXT]
#   VERSIONS   lines "repository tag commit", see versions.txt
#   NEXT       gets the same list with the newest tags
#   --main     the branch main of every repository of Hale instead of its tags, for a trial before there is a tag
# Prints one line "repository old-tag new-tag old-commit new-commit" for each that changed. Only tags like v1.2.3
# count; v1.2.3-test and the like never reach anybody. A tag that is moved is ignored: a change needs a new one. When a tag was
# published by mistake and taken away again, all later ones are lower: that is said on the error output.
set -euo pipefail
shopt -s inherit_errexit

main=; if [[ ${1:-} == --main ]]; then main=1; shift; fi
(($# == 1 || $# == 2)) || { sed -n '2,11s/^# \{0,1\}//p' "$0" >&2; exit 64; }
address() {
    if [[ $1 == memo ]]; then echo "${MEMO_GIT:-https://github.com/BugraAkdemir/memo.git}"; else echo "${HALE_GIT:-https://github.com/Hale-Linux}/$1"; fi
}
# The newest tag and its commit; ^{} is the commit behind a tag with a message.
newest() {
    if [[ $main && $1 != memo ]]; then git ls-remote "$(address "$1")" refs/heads/main | sed -nE 's#^([0-9a-f]{40})\t.*#main \1#p'; return; fi
    git ls-remote --tags "$(address "$1")" |
        sed -nE 's#^([0-9a-f]{40})\trefs/tags/(v[0-9]+\.[0-9]+\.[0-9]+)(\^\{\})?$#\2 \1#p' |
        awk '{ commit[$1] = $2 } END { for (t in commit) print t, commit[t] }' | sort -V | tail -1
}

next=
while read -r name tag commit; do
    if [[ -z $name || $name == \#* ]]; then next+="$name $tag $commit"$'\n'; continue; fi
    found=$(newest "$name")
    read -r new at <<< "$found"
    if [[ $new == main && $at != "$commit" ]] || [[ $new == v* && $new != "$tag" && $(printf '%s\n' "${tag/#-/v0.0.0}" "$new" | sort -V | tail -1) == "$new" ]]; then
        echo "$name $tag $new $commit $at"
        tag=$new commit=$at
    elif [[ $new == v* && $new != "$tag" ]]; then echo "$name $tag is published and gone; $new is lower and is not taken" >&2
    fi
    next+="$name $tag $commit"$'\n'
done < "$1"
if (($# == 2)); then printf '%s' "$next" | sed 's/ *$//' > "$2"; fi
