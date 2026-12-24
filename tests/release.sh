#!/bin/bash
# Tests of release/: no network, no root. Repositories of its own stand in for GitHub.
set -euo pipefail
here=$(dirname "$(dirname "$(realpath "$0")")")/release
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export HALE_GIT=$work/git MEMO_GIT=$work/git/memo GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
is() { [[ $2 == "$3" ]] || { printf 'FAIL %s\n  want: %s\n  got:  %s\n' "$1" "$3" "$2"; exit 1; }; echo "ok   $1"; }
change() { echo "$2" > "$work/git/$1/file"; git -C "$work/git/$1" add -A; git -C "$work/git/$1" commit -qm "$3"; }
at() { git -C "$work/git/$1" rev-parse "${2:-HEAD}"; }
for name in core memo memo-package; do git init -q -b main "$work/git/$name"; git -C "$work/git/$name" config uploadpack.allowAnySHA1InWant true; change $name one "The first"; done
git -C "$work/git/memo" tag v5.3.0
printf '# words\ncore - %s\nmemo-package - %s\nmemo v5.3.0 %s\n' "$(at core)" "$(at memo-package)" "$(at memo)" > "$work/now"

is "nothing new" "$("$here/newest.sh" "$work/now" "$work/next")" ""
is "the list stays as it is" "$(cat "$work/next")" "$(cat "$work/now")"
old=$(at core); change core two "The second"
is "a commit alone is no release" "$("$here/newest.sh" "$work/now")" ""
git -C "$work/git/core" tag v0.9.0; git -C "$work/git/core" tag v0.10.0-test
change core three "The third"; git -C "$work/git/core" tag -m words v0.10.0
is "the newest tag, by number, and the commit behind it" "$("$here/newest.sh" "$work/now" "$work/next")" "core - v0.10.0 $old $(at core)"
is "the next list" "$(grep ^core "$work/next")" "core v0.10.0 $(at core)"
was=$(at core); change core four "Not tagged yet"
is "the main branches, for a trial" "$("$here/newest.sh" --main <(sed "s/^memo-package .*/memo-package - $(at memo-package)/" "$work/next"))" "core v0.10.0 main $was $(at core)"
is "an older tag is not taken" "$("$here/newest.sh" <(sed 's/^core .*/core v0.11.0 '"$old"'/' "$work/now"))" ""
if MEMO_GIT=$work/nowhere "$here/newest.sh" "$work/now" "$work/none" > /dev/null 2>&1; then echo "FAIL a repository that cannot be read"; exit 1; fi
is "a repository that cannot be read stops it" "$(ls "$work" | grep -c none || true)" 0

printf '# words\ncore v0.2.2 c2\nboot v0.2.1 b1\nmemo v5.3.1 m2\nguard v0.2.1 g1\n' > "$work/list"
printf 'core v0.2.1 v0.2.2 c1 c2\nmemo v5.3.0 v5.3.1 m1 m2\nguard - v0.2.1 g0 g1\n' > "$work/changed"
is "the list inside the image says what came new" "$("$here/inside.sh" "$work/list" "$work/changed" | grep -v '^#')" \
    $'core v0.2.2 c2 v0.2.1\nboot v0.2.1 b1\nmemo v5.3.1 m2 v5.3.0\nguard v0.2.1 g1 -'
: > "$work/changed"
is "the same list when nothing changed" "$("$here/inside.sh" "$work/list" "$work/changed" | tail -4)" "$(tail -4 "$work/list")"

# Stands in for GitHub: the titles of the open issues, and the day of the last release.
mkdir "$work/bin"; printf '#!/bin/bash\ncat "%s/$1"\n' "$work" > "$work/bin/gh"; chmod +x "$work/bin/gh"; : > "$work/issue"; date -u -d '2 days ago' +%FT%TZ > "$work/release"
look() { local code=0; PATH=$work/bin:$PATH GITHUB_REPOSITORY=t/t VERSIONS=$1 "$here/look.sh" "$work/looked" > "$work/said" || code=$?; echo "$code $(tail -1 "$work/said")"; }
is "something to release" "$(look "$work/now")" "0 core - v0.10.0 $old $was"
echo "Hale 0.2.2 was not published ($(cat "$work/looked/name"))" > "$work/issue"
is "not again while the issue is open" "$(look "$work/now")" "3 these versions failed before, and the issue about it is open"
is "nothing to release" "$(look "$work/looked/versions.txt")" "3 nothing is new"
date -u -d '8 days ago' +%FT%TZ > "$work/release"
is "not the failed ones, however old the last release is" "$(look "$work/looked/versions.txt")" "3 these versions failed before, and the issue about it is open"
: > "$work/issue"
is "after a week for what Fedora has repaired" "$(look "$work/looked/versions.txt")" "0 a week has passed: it is time for what Fedora has repaired"

printf 'VERSION="0.2"\n' > "$work/os"
is "after 0.2" "$("$here/number.sh" "$work/os" 0.2)" 0.2.1
is "after 0.2.9" "$("$here/number.sh" "$work/os" 0.2.9)" 0.2.10
printf 'VERSION="0.3"\n' > "$work/os"
is "raised by hand" "$("$here/number.sh" "$work/os" 0.2.10)" 0.3

mkdir "$work/git/memo-package/patches"
git clone -q "$work/git/memo" "$work/copy"; echo hale > "$work/copy/hale"; git -C "$work/copy" add -A; git -C "$work/copy" commit -qm "For Hale"
git -C "$work/copy" format-patch -q -1 -o "$work/git/memo-package/patches"; change memo-package two "A patch"
printf 'memo-package - %s\nmemo v5.3.0 %s\n' "$(at memo-package)" "$(at memo)" > "$work/list"
"$here/fetch.sh" "$work/list" "$work/src"
is "a program can ask for its version" "$(git -C "$work/src/memo" describe --tags --exact-match HEAD~1)" v5.3.0
is "Memo with the changes" "$(cat "$work/src/memo/file" "$work/src/memo/hale")" $'one\nhale'
echo other > "$work/git/memo/hale"; change memo two "In the way"
printf 'memo-package - %s\nmemo v5.4.0 %s\n' "$(at memo-package)" "$(at memo)" > "$work/list"
code=0; said=$("$here/fetch.sh" "$work/list" "$work/src2" 2>/dev/null) || code=$?
is "changes that do not fit" "$code $said" "3 does not fit: [PATCH] For Hale"
