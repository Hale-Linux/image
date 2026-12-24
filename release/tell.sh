#!/bin/bash
# The issues that the release line writes in its own name, for the person who looks after Hale. GitHub sends a message about
# them because they are assigned to somebody; nobody would hear of them otherwise.
#
# usage: tell.sh TITLE BODY           writes one, unless one with this title is open already
#        tell.sh --open               the titles of the open ones
#        tell.sh --done PATTERN BODY [TITLE]   closes those whose title matches, but not TITLE
# Needs gh, and GITHUB_REPOSITORY.
set -euo pipefail
# Only what the line itself wrote counts: anybody may open an issue. gh finds nothing with --app github-actions.
mine() { gh issue list -R "$GITHUB_REPOSITORY" --author 'github-actions[bot]' --state open --limit 200 --json number,title --jq '.[] | "\(.number) \(.title)"'; }
case $#:${1:-} in
    1:--open) mine | cut -d' ' -f2- ;;
    [34]:--done)
        open=$(mine)
        while read -r number title; do
            if [[ $number && $title =~ $2 && $title != "${4:-}" ]]; then gh issue close "$number" -R "$GITHUB_REPOSITORY" --comment "$3"; fi
        done <<< "$open" ;;
    2:*)
        open=$(mine)
        if cut -d' ' -f2- <<< "$open" | grep -qxF -- "$1"; then echo "told already: $1"; exit 0; fi
        address=$(gh issue create -R "$GITHUB_REPOSITORY" --title "$1" --body "$2"); echo "$address"
        # Afterwards: told to do both at once, gh writes the issue and then fails when it cannot name the person.
        gh api -X POST "repos/$GITHUB_REPOSITORY/issues/${address##*/}/assignees" -f "assignees[]=${TELL:-BugraAkdemir}" --jq '"for " + (.assignees | map(.login) | join(" "))' || true ;;
    *) sed -n '5,8s/^# \{0,1\}//p' "$0" >&2; exit 64 ;;
esac
