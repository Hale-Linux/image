#!/bin/bash
# Runs the tests of one repository as the people do who work on it: make check. For the machines of GitHub, as root.
# usage: check.sh VERSIONS NAME        VERSIONS as newest.sh writes it
set -euo pipefail
(($# == 2)) || { sed -n '3s/^# //p' "$0" >&2; exit 64; }
here=$(dirname "$(realpath "$0")") name=$2 all=/content/src
export HOME=/root
git config --global --add safe.directory '*'
mkdir -p /content/ram "$all"
# The others lie beside it: some tests compare with them. Memo is tested where it is built, with the changes in it.
grep -v '^memo ' "$1" > /content/versions.txt
"$here/fetch.sh" /content/versions.txt "$all"
case $name in
    # Files and scripts; the image is tested as a whole where it is built.
    image) bash "$all/image/tests/release.sh"; exit ;;
esac
bash "$all/tooling/colab/setup.sh"
bash "$all/tooling/colab/toolchains.sh" apt rust go
apt-get install -y -qq --no-install-recommends dbus-daemon bubblewrap python3-pil nodejs desktop-file-utils > /dev/null
# Qt's tools for Plasma's files are not to be had on Ubuntu; desktop and theme say what they leave out.
HALE_LINT=optional make -C "$all/$name" check
