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

# First the accounts, or the packages choose their numbers themselves.
install -Dm644 "$ctx/packages/accounts.txt" /usr/lib/sysusers.d/00-hale.conf
systemd-sysusers 00-hale.conf

dnf remove --no-autoremove "${drop[@]}"
# Hale carries its own name and pictures; Fedora's logos may not be used on it.
dnf swap fedora-release generic-release --allowerasing || dnf install generic-release --allowerasing
dnf install --exclude=fedora-logos generic-logos "${system[@]}" "${desktop[@]}"
# rpm removes nothing at all when one of the names is not there, and what Fedora pulls in changes.
present=()
for name in "${prune[@]}"; do if rpm -q "$name" > /dev/null; then present+=("$name"); else echo "not there any more, take it out of prune.txt: $name"; fi; done
rpm -e --nodeps --noscripts "${present[@]}"

rpm -qa --qf '%{NAME}\n' | sort > /usr/share/hale-packages.txt
