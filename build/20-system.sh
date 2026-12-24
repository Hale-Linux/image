#!/bin/bash
# Put Hale's own files over the packages and decide what runs.
set -euo pipefail

ctx=$(dirname "$(dirname "$(realpath "$0")")")
cp -a --no-preserve=ownership "$ctx/rootfs/." /
ln -sfn ../usr/lib/os-release /etc/os-release
# With the number of the Fedora it is made from, like VERSION_ID; the one of Hale is only in os-release.
echo "Hale release 45" | tee /usr/lib/system-release > /etc/hale-release
ln -sfn hale-release /etc/system-release

# The name in the firmware's list of systems, for the day the firmware forgets it: the boot loader reads it from here.
for names in /usr/lib/efi/shim/*/EFI/fedora/BOOT*.CSV; do
    text=$(iconv -f UTF-16 -t UTF-8 "$names")
    { printf '\377\376'; iconv -f UTF-8 -t UTF-16LE <<< "${text//Fedora/Hale}"; } > "$names.new"
    mv "$names.new" "$names"
done

# Server leftovers in the base image.
rm -f /usr/lib/dracut/dracut.conf.d/50-bootc-clevis.conf
rm -f /etc/systemd/system/cryptsetup.target.wants/clevis-luks-askpass.path
rm -f /usr/share/applications/{htop,nvim,vim}.desktop
rm -rf /usr/share/sgml/docbook  # style sheets for writing manuals

# The service of the global menu, which Hale does not have. The window manager loads it by itself,
# and it wakes the display server for old programs in every session.
rm -f /usr/lib64/qt6/plugins/kf6/kded/appmenu.so

# One database of devices, made here from all packages. Otherwise every computer makes its own after each update.
if systemd-hwdb update --usr; then rm -f /etc/udev/hwdb.bin; fi

# Apply our presets to everything that is installed.
systemctl preset-all --preset-mode=full >/dev/null 2>&1 || systemctl preset-all
systemctl --global preset-all >/dev/null 2>&1 || true
# The image already holds the library cache; without this it is made again after every update.
systemctl mask ldconfig.service >/dev/null

# New versions of the system must carry Hale's signature. The rule comes with the public key: hale.pub from
# "skopeo generate-sigstore-key --output-prefix hale". Whoever loses hale.private can never publish an update again.
if [[ -s $ctx/signing/hale.pub ]]; then
    install -Dm644 "$ctx/signing/hale.pub" /usr/share/pki/containers/hale.pub
    install -Dm644 "$ctx/signing/hale.yaml" /usr/share/containers/registries.d/hale.yaml
    rules=/usr/share/containers/policy.json
    jq -f "$ctx/signing/policy.jq" "$rules" > "$rules.new"
    mv "$rules.new" "$rules"
fi

# What Hale's services need beyond Fedora's policy. SELinux itself does not run while building.
semodule -n -i "$ctx/selinux/hale.cil"

# Links that presets cannot decide: they take the alias of whichever unit comes last.
login=plasmalogin
if [[ -x /usr/libexec/hale/hale-greeter ]]; then
    login=greetd
    rm -rf /usr/share/wallpapers/{Next,Fedora}  # 38 MiB that only the other login screen shows
fi
ln -sfn "/usr/lib/systemd/system/$login.service" /etc/systemd/system/display-manager.service

# polkit accepts one agent for a session. KDE's stays as the spare of Hale's password window (hale-auth-spare).
if [[ -x /usr/libexec/hale/hale-auth ]]; then
    ln -sfn /dev/null /usr/lib/systemd/user/plasma-polkit-agent.service
fi
ln -sfn /usr/lib/systemd/system/graphical.target /etc/systemd/system/default.target

# A text login for emergencies, started when somebody switches to an empty terminal (Ctrl+Alt+F3). Fedora's
# would come from kmscon, which is not here.
ln -sfn /usr/lib/systemd/system/getty@.service /etc/systemd/system/autovt@.service

# The splash draws on the picture the firmware set up. That keeps every graphics driver and its
# firmware out of the initramfs, which is less than half the size without them.
# It ignores 1024x768, which is all a BIOS offers, until DeviceTimeout is over: black, also while it asks for a password.
splash=text
if [[ -f /usr/share/plymouth/themes/hale/hale.plymouth ]]; then splash=hale; fi
printf '[Daemon]\nTheme=%s\nShowDelay=0\nDeviceTimeout=1\nDeviceScale=1\nUseSimpledrm=1\n' "$splash" > /usr/share/plymouth/plymouthd.defaults
rm -f /etc/plymouth/plymouthd.conf

gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor 2>/dev/null || true
update-desktop-database -q /usr/share/applications 2>/dev/null || true
# The lists of fonts name the date of each folder, and all folders of an image have the same one in the end.
find /usr/share/fonts /usr/share/X11/fonts -type d -exec touch -d @0 {} + 2>/dev/null || true
fc-cache -s -r >/dev/null 2>&1 || true
glib-compile-schemas /usr/share/glib-2.0/schemas 2>/dev/null || true
