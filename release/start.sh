#!/bin/bash
# Does the image start, and does it arrive as an update? The last check before every installed computer gets it: a disk file is
# installed and started in a virtual machine. Needs root, KVM, podman, qemu and OVMF, as on the machines of GitHub.
#
# usage: start.sh OCI-LAYOUT WORK-FOLDER [OLDER]
#   Without OLDER the image itself is installed. It has to start, and to be able to look for its own next version.
#   OLDER   an image in a registry: that one is installed, takes OCI-LAYOUT as an update and starts again
set -euo pipefail
(($# == 2 || $# == 3)) || { sed -n '5,7s/^# \{0,1\}//p' "$0" >&2; exit 64; }
layout=$(realpath "$1") work=$(realpath "$2") older=${3:-}
name=${older:+update}; name=$work/${name:-start}
log=$name.log said=$name.said.log disk=$name.raw machine_options=()
rm -f "$log" "$said"
want=$(skopeo inspect "oci:$layout:hale" | jq -r '.Labels["org.opencontainers.image.version"]')
if [[ $older ]]; then
    podman pull -q "docker://$older" > "$name.id"
    # The new version lies on a second disk; where a computer fetches it from makes no difference for what is tested here.
    mkfs.ext4 -q -d "$layout" "$name.new.raw" "$(($(du -sm "$layout" | cut -f1) * 11 / 10 + 64))M"
    machine_options+=(-drive "file=$name.new.raw,format=raw,if=none,id=new,readonly=on" -device virtio-blk-pci,drive=new,serial=new)
else
    podman pull -q "oci:$layout:hale" > "$name.id"
fi
truncate -s 20G "$disk"
podman run --rm --privileged --pid=host --security-opt label=disable -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "$work:/work" \
    "$(tail -1 "$name.id")" bootc install to-disk --generic-image --via-loopback --skip-fetch-check --filesystem btrfs --wipe \
    --target-imgref ghcr.io/hale-linux/hale:45 --karg console=ttyS0 --karg systemd.journald.forward_to_console=0 "/work/${disk##*/}"
podman rmi -f "$(tail -1 "$name.id")" > /dev/null

# What the machine does after every start. Lines that begin with HALE are the answer.
check=$(base64 -w0 <<'C'
{
echo    # systemd asks the terminal for its name first; the answers have to begin a line
new=/dev/disk/by-id/virtio-new
if [[ -e $new && ! -e /var/lib/hale-took-it ]]; then
    echo "HALE before $(. /usr/lib/os-release; echo "$VERSION")"
    if mkdir -p /run/new && mount -o ro $new /run/new && bootc switch --transport oci /run/new:hale; then touch /var/lib/hale-took-it; systemctl reboot; exit; fi
    echo "HALE failed: the update cannot be installed"; echo "HALE end"; exit
fi
for i in $(seq 100); do journalctl -b -o cat --no-pager | grep -q "the login screen is shown" && shown=1 && break; sleep 2; done
[[ $shown ]] || echo "HALE failed: no login screen"
sleep 5
for unit in haled.socket greetd.service NetworkManager.service firewalld.service; do echo "HALE $unit $(systemctl is-active $unit)"; done
echo "HALE failed: $(systemctl --failed --plain --no-legend | cut -d' ' -f1 | tr '\n' ' ')"
# A version that cannot fetch the next one would cut every computer off from its own repair. After an update from the second disk
# the computer would look for the next one there, so only the freshly installed system is asked.
if [[ ! -e $new ]]; then
    for i in 1 2 3 4 5; do bootc upgrade --check && looks=1 && break; sleep 20; done
    [[ $looks ]] || echo "HALE failed: cannot look for updates"
    systemctl start hale-update.service || echo "HALE failed: hale-update.service"  # what the computer does every hour
fi
echo "HALE version $(. /usr/lib/os-release; echo "$VERSION")"
echo "HALE end"
exit
}
C
)
# systemd takes this service from the machine's description; nothing of it is in the image. It has a serial line of its
# own: on the first one the login prompt hangs up whoever writes there.
unit=$(base64 -w0 <<U
[Unit]
Description=Tell the build machine how the start went
[Service]
Type=oneshot
StandardInput=data
StandardInputData=$check
StandardOutput=tty
TTYPath=/dev/ttyS1
ExecStart=/usr/bin/bash
U
)
start=$(base64 -w0 <<< $'[Unit]\nWants=hale-start-check.service')
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$name.vars.fd"
timeout 960 qemu-system-x86_64 -accel kvm -cpu host -smp 4 -m 4096 -display none -device virtio-vga -serial "file:$log" -serial "file:$said" -monitor none \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file="$name.vars.fd" \
    -drive "file=$disk,format=raw,if=virtio" "${machine_options[@]}" -nic user,model=virtio \
    -smbios "type=11,value=io.systemd.credential.binary:systemd.extra-unit.hale-start-check.service=$unit" \
    -smbios "type=11,value=io.systemd.credential.binary:systemd.unit-dropin.multi-user.target=$start" & machine=$!
while ! grep -aq 'HALE end' "$said" 2> /dev/null && kill -0 "$machine" 2> /dev/null; do sleep 1; done
kill "$machine" 2> /dev/null || true
wait "$machine" || true
rm -f "$disk" "$name.new.raw"
grep -a '^HALE' "$said" || { tail -c 4000 "$log"; echo "start.sh: the system did not start" >&2; exit 1; }
if ! grep -aq '^HALE end' "$said"; then tail -c 4000 "$log"; echo "start.sh: the system did not come to an end" >&2; exit 1; fi
if grep -aqE '^HALE [a-zA-Z]+\.(service|socket) (inactive|failed|activating)|^HALE failed: .*[a-z]' "$said"; then
    tail -c 3000 "$said"; echo "start.sh: something does not run as it should" >&2; exit 1
fi
grep -aq "^HALE version $want" "$said" || { echo "start.sh: it does not run $want" >&2; exit 1; }
