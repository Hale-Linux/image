#!/bin/bash
# Turn the server base into a desktop: drop what is not needed, add Plasma and the drivers.
set -euo pipefail

ctx=$(dirname "$(dirname "$(realpath "$0")")")
list() { grep -vE '^\s*(#|$)' "$ctx/packages/$1.txt"; }
dnf() { command dnf5 -y --setopt=install_weak_deps=False --setopt=tsflags=nodocs "$@"; }

mapfile -t drop < <(list remove)
mapfile -t system < <(list system)
mapfile -t desktop < <(list desktop)
mapfile -t prune < <(list prune)

dnf remove --no-autoremove "${drop[@]}"
# Hale carries its own name and pictures; Fedora's logos may not be used on it.
dnf swap fedora-release generic-release --allowerasing || dnf install generic-release --allowerasing
dnf install --exclude=fedora-logos generic-logos "${system[@]}" "${desktop[@]}"
rpm -e --nodeps --noscripts "${prune[@]}"

rpm -qa --qf '%{NAME}\n' | sort > /usr/share/hale-packages.txt
