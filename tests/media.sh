# Part of tests/image.sh: what installation media rely on. A medium is used for a year and longer and cannot be repaired, but it installs
# the newest image. The trials with one see only a few kinds of computers. So when a line fails, repair the image and not the line.
# https://github.com/Hale-Linux/agents/blob/main/docs/iso.md#what-must-not-change-in-the-image
kernel=$(echo /usr/lib/modules/*)
start=$(lsinitrd "$kernel/initramfs.img" 2>/dev/null)

# Btrfs for the system, in an encrypted partition for whoever wants that; ext4 for /boot and vfat for the EFI partition.
check "the start has the drivers for the disk that a medium makes" '
    for name in btrfs dm-crypt ext4 vfat; do
        grep -q "/$name\.ko" "$kernel/modules.builtin" - <<<"$start" || { echo "not in the initramfs: $name"; exit 1; }; done'
# The medium passes rd.luks.name=, rd.vconsole.keymap= and plymouth.use-legacy-input. The last one lets the splash take the letters from
# the console, where the keyboard is known; otherwise it is an American one for everybody.
check "the start can ask for the password of an encrypted disk" '
    for name in systemd-cryptsetup{,-generator} systemd-vconsole-setup loadkeys; do
        grep -qE "/$name( |\$)" <<<"$start" || { echo "not in the initramfs: $name"; exit 1; }; done
    grep -aq "use-legacy-input" /usr/lib64/libply*.so.* || { echo "plymouth does not know use-legacy-input"; exit 1; }'
# What the pages of the installer offer (KEYBOARDS in its places.rs). Whoever has one that is gone here cannot type the password: the disk
# then asks with an American keyboard, and for the login hale-firstboot puts another one in its place, both without a word.
keyboards="al at az ba be br ca ca-multix ch ch-fr cz de de-mac de-neo de-nodeadkeys dk ee es fi fr fr-bepo fr-mac fr-oss gb hr hu ie is
    it jp kr kz-latin latam lt lv nl no pl pt ro rs-latin se si sk tm tr tr-alt tr-f tr-ku tr-ku_f us us-altgr-intl us-colemak us-dvorak
    us-intl us-mac uz-latin"
check "the start has every keyboard that the installer offers" '
    miss=$(grep -vxFf <(grep -oE "[^/]+\.map" <<<"$start" | sed "s/\.map\$//") <(printf "%s\n" $keyboards)); [[ -z $miss ]] || { echo $miss; false; }'
check "the login has every keyboard that the installer offers" '
    cd /usr/share/xkeyboard-config-2/symbols 2>/dev/null || cd /usr/share/X11/xkb/symbols || exit 1  # where hale-firstboot looks
    miss=$(grep -vxFf <(ls; grep -so "xkb_symbols \"[^\"]*" * | sed "s/:.*\"/-/") <(printf "%s\n" $keyboards)); [[ -z $miss ]] || { echo $miss; false; }'

# It makes the account of the person.
check "the first start reads what a medium leaves" '
    [[ -x /usr/libexec/hale/hale-firstboot && -n $(find /etc/systemd/system /usr/lib/systemd/system -path "*.wants/hale-firstboot.service") ]] &&
    grep -qx "ConditionPathExists=/etc/hale/firstboot.json" /usr/lib/systemd/system/hale-firstboot.service'
# It makes none when the system has an account or a group of that name already. These are the names that the installer has refused since
# the first medium (TAKEN in its check.rs). A new one that nobody would call himself can be added here. For any other leave the package
# out, or give its account another name.
taken="abrt adm audio avahi avahi-autoipd bin cdrom ceph cgred chrony clevis clock cockpit-ws colord daemon dbus dialout dip disk dnsmasq
    dockerroot empower etcd flatpak floppy ftp games gdm geoclue greetd greeter haled hale-greeter halt input kmem kube kvm libvirt lock lp
    mail man mem mysql named news nfsnobody nm-openvpn nobody openvpn operator passim pipewire plasmalogin plugdev polkitd postgres power
    printadmin proxy qemu rdma render root rpc rpcuser rtkit saned sddm sgx shutdown ssh_keys sshd sssd staff sudo sync sys tape tcpdump tss
    tty usbmux users utempter utmp uucp video voice wheel www-data"
check "no account has a name that a person may have chosen" '
    miss=$({ cut -d: -f1 /etc/passwd /etc/group /usr/lib/passwd /usr/lib/group; awk "!/^#/ { print \$2; print \$3 }" /usr/lib/sysusers.d/*.conf; } |
        sort -u | grep -xE "[a-z][a-z0-9_-]*" | grep -v "^systemd-" | grep -vxFf <(printf "%s\n" $taken))
    [[ -z $miss ]] || { echo $miss; false; }'

# bootc and ostree of the medium are as old as it is. They want the kernel and its initramfs as two files, and stop at a key in kargs.d
# that they do not know. What they write has no signatures and no fs-verity, and the answers of the person are in /etc. If bootupd has
# nothing for an old BIOS, that is left out without an error, and the computer does not start.
check "the kernel and the boot loaders are where a medium takes them" '
    for file in "$kernel"/{vmlinuz,initramfs.img} /usr/lib/bootupd/updates/{EFI,BIOS}.json /usr/lib/efi/*/*/EFI/fedora/{shimx64,grubx64}.efi; do
        [[ -s $file ]] || { echo "$file"; exit 1; }; done'
check "kargs.d has only the keys that an older bootc knows" '
    miss=$(grep -hE "^\s*[[:alpha:][]" /usr/lib/bootc/kargs.d/*.toml | grep -vE "^\s*(kargs|match-architectures)\s*=")
    [[ -z $miss ]] || { echo "$miss"; false; }'
check "composefs wants no signatures, and /etc stays" '
    rules=$(cat /etc/ostree/prepare-root.conf 2>/dev/null || cat /usr/lib/ostree/prepare-root.conf)
    etc=$(sed -n "/^\[etc]/,/^\[/p" <<<"$rules")  # under [root] the same word is no harm
    grep -qE "^enabled *= *(yes|true|1) *\$" <<<"$rules" && ! grep -qE "^transient *= *(true|1) *\$" <<<"$etc" || { echo "$rules"; false; }'
# The entries for Windows and other systems. Without this they are only gone from the menu, and nothing says so.
check "the boot menu reads custom.cfg" 'grep -rhqE "^[^#]*custom\.cfg" /usr/lib/bootupd/grub2-static'

# Older computers know only the certificate of 2011, some new ones only that of 2023. The older one ended in June 2026, so the next shim
# of Fedora may lack it. Then stay with the last one that has both: installed computers get a new shim, too, and would not start any more.
# Two lines at the end of build/10-packages.sh do it: "dnf downgrade shim-x64-16.1-7" and "bootupctl backend generate-update-metadata".
check "old and new computers accept shim with Secure Boot" '
    for file in /usr/lib/efi/shim/*/EFI/{fedora/shimx64.efi,BOOT/BOOTX64.EFI}; do
        for name in "Microsoft Corporation UEFI CA 2011" "Microsoft UEFI CA 2023"; do
            grep -aqF "$name" "$file" || { echo "$file is not signed by $name"; exit 1; }; done; done'
check "the key for updates is the one that media and computers have" '
    key=$(jq -r ".transports.docker[\"ghcr.io/hale-linux\"][0].keyPath" /usr/share/containers/policy.json)
    [[ $(sha256sum < "$key") == "7aba378ec617302b1b81f2050e943685115615d054280249062decaf897998d6  -" ]]'

# What the installer runs in the new system, in its words. Here it is only asked, or gets an empty folder. Not hale-memo-update: that may
# go, every medium does without it.
check "a medium can call bootupctl" 'bootupctl backend install --write-uuid --component EFI --filesystem /sysroot / --help >/dev/null'
check "a medium can call setfiles" 'setfiles -n -F /etc/selinux/targeted/contexts/files/file_contexts /boot'
check "a medium can call hale-boot-menu" '
    menu=$(mktemp -d); trap "rm -r $menu" EXIT; /usr/libexec/hale/hale-boot-menu prepare "$menu" tr_TR.UTF-8 && [[ -s $menu/hale.cfg ]]'
check "a medium can call the setup of Memo" '
    said=$(/usr/lib/memo/setup engine --help 2>&1); [[ $said == *-data* ]] || { echo "$said"; false; }'
