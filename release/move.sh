#!/bin/bash
# Lets the computers that follow a tag have an image that lies in the registry already: signed, and tried under the name it has there.
# usage: move.sh NAME DIGEST [TAG]
#   NAME, DIGEST   what was signed: a number such as 0.2.3, or test-new
#   TAG            what moves to it, 45 or test. Without it only the first question is asked, whether that number may still be used
# A person can repeat a run days later. By then this Hale or a newer one may be out, or another attempt may have the name.
set -euo pipefail
(($# == 2 || $# == 3)) || { sed -n '3,5s/^# \{0,1\}//p' "$0" >&2; exit 64; }
name=$1 digest=$2 tag=${3:-} hale=docker://ghcr.io/hale-linux/hale
fail() { echo "::error::$*"; exit 1; }
look() { skopeo inspect --no-tags --retry-times 3 "$hale:$1" | jq -r '.Digest + " " + (.Labels["org.opencontainers.image.version"] // "")'; }

if [[ $name =~ ^[0-9.]+$ ]]; then
    out=$(look 45); live=${out#* }
    if [[ ${out%% *} != "$digest" && $(printf '%s\n' "$live" "$name" | sort -V | tail -1) == "$live" ]]; then fail "Hale $live is out already"; fi
fi
if [[ ! $tag ]]; then exit 0; fi
there=$(look "$name"); [[ ${there%% *} == "$digest" ]] || fail "hale:$name is another image by now, and that one was not tried here"
# Nothing is asked after this. The computers have it then, and a question without an answer would say that nothing reached them.
skopeo copy -q --retry-times 5 --preserve-digests "$hale@$digest" "$hale:$tag"
echo "hale:$tag is hale:$name now, $digest"
