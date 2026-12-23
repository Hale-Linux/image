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

# bootc needs a real /proc; the Colab build runs the same check in user-mode Linux instead.
if [[ ${HALE_LINT:-1} == 1 ]]; then bootc container lint; fi
