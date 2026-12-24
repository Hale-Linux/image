#!/bin/bash
# Leave only what belongs in an image: no caches, no logs, no machine identity.
set -euo pipefail

rm -rf /var/cache/* /var/log/* /var/tmp/* /tmp/* /run/* /var/lib/dnf /var/lib/rpm-state /var/spool/plymouth 2>/dev/null || true
rm -f /etc/machine-id /etc/hostname /etc/resolv.conf.bak /etc/.pwd.lock /etc/passwd- /etc/group- /etc/shadow- /etc/gshadow- /etc/subuid- /etc/subgid-
: > /etc/machine-id
rm -rf /usr/share/doc/* /usr/share/gtk-doc /usr/share/info/*
find /usr -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
find /boot -mindepth 1 -delete 2>/dev/null || true
rm -rf /sysroot/ostree

# The history of the package tool describes the build, not the computer, and differs every time.
rm -f /usr/lib/sysimage/libdnf5/transaction_history.sqlite*

# The tool that writes these lists puts their lines in another order every time.
for list in /etc/sgml/catalog /etc/sgml/*.cat; do sort -o "$list" "$list"; done

# An installed system forgets these dates anyway, but in an image a new date makes a new layer that
# everyone has to download. So folders, and files made while building, all get the same one.
built=$(rpm -qa --qf '%{BUILDTIME}\n' | sort -n | tail -1)
for top in /usr /etc /var /sysroot; do
    # /var/cache is empty by now, but the build machine may have a mount in it.
    find "$top" -xdev -path /var/cache -prune -o \( -type d -o -newermt "@$built" \) -exec touch -h -d @0 {} +
done
touch -d @0 /var/cache

# bootc needs a real /proc; the Colab build runs the same check in user-mode Linux instead.
if [[ ${HALE_LINT:-1} == 1 ]]; then bootc container lint; fi
