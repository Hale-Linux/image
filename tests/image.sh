#!/bin/bash
# Checks on a finished system tree. Run inside it:  tests/image.sh
set -uo pipefail
bad=0
ok()   { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; bad=$((bad + 1)); }
check() { if ( eval "$2" ); then ok "$1"; else fail "$1"; fi; }

check "one kernel with its initramfs" '[[ $(ls /usr/lib/modules | wc -l) == 1 && -s $(echo /usr/lib/modules/*/initramfs.img) ]]'
check "initramfs holds the splash and ostree" 'l=$(lsinitrd /usr/lib/modules/*/initramfs.img 2>/dev/null); grep -q plymouthd <<<"$l" && grep -q ostree-prepare-root <<<"$l"'
# About 68 MB, and Fedora's kernel grows. With the drivers and the firmware of graphics cards in it, it would be far beyond this.
check "initramfs is small" '(( $(stat -c %s /usr/lib/modules/*/initramfs.img) < 100000000 ))'
check "no server parts start" '! ls /etc/systemd/system/*.wants | grep -E "homed|countme|raid-check|lvm2|sssd|nfs"'
check "carries its own name" 'grep -q "^NAME=\"Hale\"" /etc/os-release && ! rpm -q fedora-logos >/dev/null 2>&1'
check "no Fedora pictures" '! ls /usr/share/pixmaps/fedora-* /usr/share/wallpapers/F45* >/dev/null 2>&1'
check "the firmware will list it as Hale" '[[ $(iconv -f UTF-16 -t UTF-8 /usr/lib/efi/shim/*/EFI/fedora/BOOTX64.CSV) == "shimx64.efi,Hale,"* ]]'
check "remote login is off" '[[ ! -e /etc/systemd/system/multi-user.target.wants/sshd.service ]]'
check "firewall is on" '[[ -e /etc/systemd/system/multi-user.target.wants/firewalld.service ]]'
check "the spare login screen has a picture of Hale" '[[ -s $(sed -n "s/^Image=//p" /usr/lib/plasmalogin/plasmalogin.conf.d/50-hale.conf) ]]'
check "one program asks for passwords" '[[ ! -x /usr/libexec/hale/hale-auth || ( $(readlink /usr/lib/systemd/user/plasma-polkit-agent.service) == /dev/null && -e /etc/systemd/user/graphical-session.target.wants/hale-auth.service && -x /usr/libexec/kf6/polkit-kde-authentication-agent-1 ) ]]'
check "a login screen is chosen" '[[ -e $(readlink -f /etc/systemd/system/display-manager.service) ]]'
check "starts into the desktop" '[[ $(readlink /etc/systemd/system/default.target) == *graphical.target ]]'
check "Flathub is set up" '[[ -s /etc/flatpak/remotes.d/flathub.flatpakrepo ]]'
check "fish is the shell for new people" 'grep -qx "SHELL=/usr/bin/fish" /etc/default/useradd && grep -q /usr/bin/fish /etc/shells'
check "helpers for old programs wait for one" '[[ ! -e /usr/lib64/qt6/plugins/kf6/kded/appmenu.so && -x /etc/xdg/Xwayland-session.d/50-hale ]]'
check "the library cache is ready" '[[ -s /etc/ld.so.cache && $(readlink /etc/systemd/system/ldconfig.service) == /dev/null ]]'
check "the sounds of the desktop find a driver" 'ls /usr/lib64/libcanberra-*/libcanberra-pulse.so >/dev/null 2>&1'
check "an empty terminal offers a login" '[[ -e $(readlink -f /etc/systemd/system/autovt@.service) ]]'
check "devices of all packages are known" '[[ ! -e /etc/udev/hwdb.bin ]] && systemd-hwdb query usb:v04E8p6860d0400 | grep -q ID_MEDIA_PLAYER'
check "SELinux knows Hale's rules" 'semodule -l | grep -qx hale'
check "the approval keys belong to Hale" 'grep -rqx "HandleSecureAttentionKey=ignore" /usr/lib/systemd/logind.conf.d'
check "the system itself is not shown as a drive" 'grep -q "<UDI>/org/kde/fstab/overlay/</UDI>" /etc/skel/.local/share/user-places.xbel'
check "a broken start leads back to the menu" 'grep -q "rd.shell=0.*rd.emergency=reboot" /usr/lib/bootc/kargs.d/10-hale.toml'
check "polkit knows every action in Hale's rules" '
    miss=$(grep -oE "\"(org|io)\.[A-Za-z0-9.-]+\"" /usr/share/polkit-1/rules.d/05-hale.rules | while read -r id; do
        grep -rqF "<action id=$id>" /usr/share/polkit-1/actions || echo "$id"; done); [[ -z $miss ]] || { echo "$miss"; false; }'
check "every unit that Hale switches on is there" '
    miss=$(for kind in system user; do for unit in $(sed -n "s/^enable //p" /usr/lib/systemd/$kind-preset/40-hale.preset); do
        [[ -e /usr/lib/systemd/$kind/$unit ]] || echo "$unit"; done; done)
    [[ -z $miss ]] || { echo $miss; [[ -n ${HALE_INCOMPLETE:-} ]]; }'
check "updates need a signature once there is a key" '
    [[ ! -e /usr/share/pki/containers/hale.pub ]] || jq -e ".default[0].type == \"reject\" and .transports.docker[\"ghcr.io/hale-linux\"][0].type == \"sigstoreSigned\"" /usr/share/containers/policy.json >/dev/null'
check "a fetched Memo is labelled like the one of the image" '[[ $(matchpathcon -n /var/lib/hale/memo/1/memo-backend) == "$(matchpathcon -n /usr/lib/memo/memo-backend)" ]]'
check "new instructions of KDE for the settings of people are carried out" '
    unit=/usr/lib/systemd/user/plasma-core.target.wants/hale-instructions.service
    [[ -n ${HALE_INCOMPLETE:-} && ! -e $unit ]] || { [[ -e $unit && -x /usr/libexec/kf6/kconf_update && -x /usr/bin/gdbus && -d /usr/share/kconf_update ]] || exit 1
    for u in plasma-core.target $(sed -n "s/^\(After\|Before\)=//p" $unit); do [[ -e /usr/lib/systemd/user/$u ]] || { echo "$u"; exit 1; }; done; }'
check "programs cannot write to keyboards" 'grep -q "ID_INPUT_KEYBOARD.*TAG-=\"uaccess\"" /usr/lib/udev/rules.d/71-hale-seat.rules && [[ -s /usr/lib/udev/rules.d/73-seat-late.rules ]]'
check "the programs of KDE speak Turkish" '[[ -s /usr/share/qt6/translations/qtbase_tr.qm ]]'
check "the accounts of services have their fixed numbers (packages/accounts.txt)" '
    list=/usr/lib/sysusers.d/00-hale.conf
    for file in passwd group; do
        miss=$(awk -F: "\$3 >= 900 && \$3 < 1000 {print \$1, \$3}" /etc/$file | while read -r name number; do
            awk -v n="$name" -v i="$number" "\$2 == n && \$3 == i {f=1} END {exit !f}" $list || echo "$name:$number"; done)
        [[ -z $miss ]] || { echo "$file: $miss"; exit 1; }
    done'
check "no passwords in the image" '! awk -F: "\$2 !~ /^[!*]*\$/ && \$2 != \"x\" {f=1} END {exit !f}" /etc/shadow'
check "nobody can write to system folders" '[[ -z $(find /usr /etc -xdev \( -type f -o -type d \) -perm -0002 ! -perm -1000 -print -quit) ]]'
check "programs find their libraries" '
    miss=$(for f in /usr/bin/{plasmashell,kwin_wayland,dolphin,plasma-discover,systemsettings,kwrite,gwenview,okular,spectacle,ark,kcalc,alacritty,fish,flatpak,firewall-cmd} /usr/libexec/hale/* /usr/lib/memo/memo-backend /usr/bin/hale-{design,send,center}; do
        [[ -f $f ]] || continue; ldd "$f" 2>/dev/null | grep "not found" | sed "s|^|$f: |"; done); [[ -z $miss ]] || { echo "$miss"; false; }'
check "other assistants can be confined" '
    [[ -x /usr/bin/bwrap ]] && grep -qx CONFIG_SECURITY_LANDLOCK=y /usr/lib/modules/*/config && grep -q "^CONFIG_LSM=.*landlock" /usr/lib/modules/*/config &&
    ! grep -rhqE "^user\.max_user_namespaces *= *0" /usr/lib/sysctl.d /etc/sysctl.d && ! grep -qE "^(RestrictNamespaces|AmbientCapabilities)=" /usr/lib/systemd/user/memo.service'
check "the engine of Memo finds its libraries" 'for l in libssl.so.3 libcrypto.so.3 libgomp.so.1 libvulkan.so.1 libstdc++.so.6; do [[ -e /usr/lib64/$l ]] || { echo $l; false; } || exit 1; done'
check "USB disks can be read and locked" 'for p in udisksctl ntfs-3g mkfs.exfat mkfs.fat cryptsetup; do command -v $p >/dev/null || { echo $p; false; } || exit 1; done'
check "the small apps are there by name" 'for p in send space backup first-steps; do [[ -x /usr/bin/hale-$p && ! -L /usr/bin/hale-$p ]] || { echo $p; false; } || exit 1; done'
check "designs are valid and find their fonts and icons" '
    [[ $(ls /usr/share/hale/designs/*.json | wc -l) -ge 8 ]] && for f in /usr/share/hale/designs/*.json; do jq -e . "$f" >/dev/null || exit 1; done
    fc-list | grep "JetBrains Mono" >/dev/null && [[ -s /usr/share/icons/Hale-line/index.theme && -s /usr/share/icons/Hale-line-dark/index.theme ]]'
check "there are pictures for people and wallpapers to choose" '[[ $(ls /usr/share/hale/avatars | wc -l) -ge 16 && $(ls -d /usr/share/wallpapers/*/ | wc -l) -ge 5 ]]'
check "the side panel is there" '[[ -s /usr/share/plasma/plasmoids/org.halelinux.panel/metadata.json && -d /usr/lib64/qt6/qml/Qt/labs/folderlistmodel && -d /usr/lib64/qt6/qml/QtQuick/Dialogs ]]'
for unit in /usr/lib/systemd/system/hale*.{service,socket,timer} /usr/lib/systemd/user/{hale*,memo}.service; do
    [[ -f $unit ]] || continue
    kind=; [[ $unit == */user/* ]] && kind=--user
    out=$(systemd-analyze $kind --man=no --recursive-errors=no verify "$unit" 2>&1 | grep -F "$(basename "$unit")" || true)
    check "$(basename "$unit") is valid" '[[ -z $out ]] || { echo "$out"; false; }'
done
# No medium installs a test image that lacks some of the parts. And a slip in that file would leave out all that comes after it.
[[ -n ${HALE_INCOMPLETE:-} ]] || . "$(dirname "$0")/media.sh" || fail "tests/media.sh is read to its end"
echo; if ((bad)); then echo "$bad checks failed"; exit 1; fi; echo "all checks passed"
