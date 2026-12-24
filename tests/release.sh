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
is "an older tag is not taken" "$("$here/newest.sh" <(sed 's/^core .*/core v0.11.0 '"$old"'/' "$work/now") 2> "$work/odd")" ""
is "and that is said" "$(cat "$work/odd")" "core v0.11.0 is published and gone; v0.10.0 is lower and is not taken"
is "otherwise nothing is odd" "$("$here/newest.sh" "$work/now" 2>&1 > /dev/null)" ""
if MEMO_GIT=$work/nowhere "$here/newest.sh" "$work/now" "$work/none" > /dev/null 2>&1; then echo "FAIL a repository that cannot be read"; exit 1; fi
is "a repository that cannot be read stops it" "$(ls "$work" | grep -c none || true)" 0

printf '# words\ncore v0.2.2 c2\nboot v0.2.1 b1\nmemo v5.3.1 m2\nguard v0.2.1 g1\n' > "$work/list"
printf 'core v0.2.1 v0.2.2 c1 c2\nmemo v5.3.0 v5.3.1 m1 m2\nguard - v0.2.1 g0 g1\n' > "$work/changed"
is "the list inside the image says what came new" "$("$here/inside.sh" "$work/list" "$work/changed" | grep -v '^#')" \
    $'core v0.2.2 c2 v0.2.1\nboot v0.2.1 b1\nmemo v5.3.1 m2 v5.3.0\nguard v0.2.1 g1 -'
: > "$work/changed"
is "the same list when nothing changed" "$("$here/inside.sh" "$work/list" "$work/changed" | tail -4)" "$(tail -4 "$work/list")"

# Stands in for GitHub: the open issues of the line, "number title", and the day of the last release. Like the real one it finds
# nothing when it is asked for the issues of an app.
mkdir "$work/bin"; cat > "$work/bin/gh" <<X
#!/bin/bash
case "\$1 \$2" in
    "issue list") if [[ " \$* " == *" --author github-actions[bot] "* ]]; then cat "$work/issues"; fi ;;
    "issue create") echo "\$((\$(wc -l < "$work/issues") + 1)) \$6" >> "$work/issues"; echo "https://github.com/t/t/issues/\$(wc -l < "$work/issues")" ;;
    "api -X") echo "\$4 \$6" >> "$work/asked"; [[ ! -e $work/nobody ]] ;;
    "issue close") sed -i "/^\$3 /d" "$work/issues" ;;
    "release view") cat "$work/release" ;;
esac
X
chmod +x "$work/bin/gh"; export PATH=$work/bin:$PATH GITHUB_REPOSITORY=t/t
issues() { : > "$work/issues"; for title in "$@"; do echo "$(($(wc -l < "$work/issues") + 1)) $title" >> "$work/issues"; done; }
last() { date -u -d "$1 days ago" +%FT%TZ > "$work/release"; }
look() { local code=0; VERSIONS=$1 "$here/look.sh" "$work/looked" > "$work/said" || code=$?; echo "$code $(tail -1 "$work/said")"; }
week="a week has passed: it is time for what Fedora has repaired" failed="these versions failed before, and the issue about it is open"
issues; last 2
is "something to release" "$(look "$work/now")" "0 core - v0.10.0 $old $was"
newest=$(cat "$work/looked/versions.txt") new="Hale 0.2.2 was not published ($(cat "$work/looked/name"))"
issues "$new"
is "not again while the issue is open" "$(look "$work/now")" "3 $failed"
last 8
is "what failed does not hold back what Fedora has repaired" "$(look "$work/now")" "0 $week"
is "then the published versions are built" "$(cat "$work/looked/versions.txt" "$work/looked/changed.txt")" "$(cat "$work/now")"
issues "$new" "Hale 0.2.3 was not published ($(cat "$work/looked/name"))"
is "not even these when they failed as well" "$(look "$work/now")" "3 a week has passed, but the last attempt failed, and the issue about it is open"
echo "$newest" > "$work/newest"; issues; last 2
is "nothing to release" "$(look "$work/newest")" "3 nothing is new"
last 8
is "after a week for what Fedora has repaired" "$(look "$work/newest")" "0 $week"

issues "Hale 0.2.2 is out, but it is not written down (x)"
is "not while the list is older than what is out" "$(look "$work/newest")" "3 a release has to be written down first"
issues; last 2; change memo five "A new Memo"; git -C "$work/git/memo" tag v5.4.0
is "a new Memo" "$(look "$work/newest" | cut -d' ' -f1-4)" "0 memo v5.3.0 v5.4.0"
issues "Memo v5.4.0 does not fit Hale's changes"
is "one that does not fit is not tried again" "$(look "$work/newest")" "3 nothing is new"
is "everything else goes on without it" "$(look "$work/now"; cat "$work/looked/changed.txt" "$work/looked/versions.txt")" \
    "0 Memo v5.4.0 waits for changes that fit"$'\n'"core - v0.10.0 $old $was"$'\n'"$newest"
is "a failed one with the rest does not count for it" "$(issues "Memo v5.3.9 does not fit Hale's changes"; look "$work/newest" | cut -d' ' -f1-4)" "0 memo v5.3.0 v5.4.0"
issues "Memo v5.4.0 does not fit Hale's changes"; git -C "$work/git/memo-package" tag v0.10.1
is "with new changes it is tried again" "$(look "$work/newest" > /dev/null; cut -d' ' -f1-3 "$work/looked/changed.txt")" $'memo-package - v0.10.1\nmemo v5.3.0 v5.4.0'
git -C "$work/git/memo-package" tag -d v0.10.1 > /dev/null; git -C "$work/git/memo" tag -d v5.4.0 > /dev/null; git -C "$work/git/memo" reset -q --hard HEAD~1

issues "Hale 0.2.2 was not published (a)" "Fedora 45 has come to its end" "Hale 0.2.3 was not published (b)"
"$here/tell.sh" "Fedora 45 has come to its end" "words" > /dev/null
is "nothing is told twice" "$("$here/tell.sh" --open | grep -c Fedora)" 1
"$here/tell.sh" --done "was not published" "It is out."
is "what is done is closed, and only that" "$("$here/tell.sh" --open)" "Fedora 45 has come to its end"
"$here/tell.sh" "Something else" "words" > /dev/null
is "a person hears of it" "$(cat "$work/asked")" "repos/t/t/issues/2/assignees assignees[]=BugraAkdemir"
touch "$work/nobody"; "$here/tell.sh" "A third thing" "words" > /dev/null
is "it is told once, even when nobody can be named" "$("$here/tell.sh" --open | tail -2)" $'Something else\nA third thing'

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
echo "Hale: something" > "$work/copy/handoff.md"; echo more >> "$work/copy/hale"; git -C "$work/copy" add -A; git -C "$work/copy" commit -qm "With words in the diary"
git -C "$work/copy" format-patch -q -1 --start-number 2 -o "$work/git/memo-package/patches"; change memo-package three "Another patch"
echo "5.3.9 is out" > "$work/git/memo/handoff.md"; change memo two "A new entry in the diary"
printf 'memo-package - %s\nmemo v5.3.9 %s\n' "$(at memo-package)" "$(at memo)" > "$work/list"
"$here/fetch.sh" "$work/list" "$work/src1"
is "the diary of Memo is left to Memo" "$(cat "$work/src1/memo/hale" "$work/src1/memo/handoff.md")" $'hale\nmore\n5.3.9 is out'
echo other > "$work/git/memo/hale"; change memo three "In the way"
printf 'memo-package - %s\nmemo v5.4.0 %s\n' "$(at memo-package)" "$(at memo)" > "$work/list"
code=0; said=$("$here/fetch.sh" "$work/list" "$work/src2" 2>/dev/null) || code=$?
is "changes that do not fit" "$code $said" "3 does not fit: [PATCH] For Hale"
