#!/bin/bash
# Does the image start? Installs it into a disk file and starts that in a virtual machine: the last check before every
# installed computer gets it. Needs root, KVM, podman, qemu and OVMF, as on the machines of GitHub.
# usage: start.sh OCI-LAYOUT WORK-FOLDER
set -euo pipefail
(($# == 2)) || { sed -n '4s/^# //p' "$0" >&2; exit 64; }
layout=$(realpath "$1") work=$(realpath "$2")
log=$work/start.log said=$work/said.log disk=$work/disk.raw
podman pull -q "oci:$layout:hale" > "$work/id"
truncate -s 20G "$disk"
podman run --rm --privileged --pid=host --security-opt label=disable -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "$work:/work" \
    "$(tail -1 "$work/id")" bootc install to-disk --generic-image --via-loopback --skip-fetch-check --filesystem btrfs --wipe \
    --karg console=ttyS0 --karg systemd.journald.forward_to_console=0 /work/disk.raw
podman rmi -f "$(tail -1 "$work/id")" > /dev/null

# systemd takes this service from the machine's description; nothing of it is in the image. It has a serial line of its
# own: on the first one the login prompt hangs up whoever writes there.
unit=$(base64 -w0 <<'U'
[Unit]
Description=Tell the build machine how the start went
[Service]
Type=oneshot
StandardOutput=tty
TTYPath=/dev/ttyS1
ExecStart=/usr/bin/bash -c 'for i in $(seq 100); do systemctl -q is-active haled.socket && systemctl -q is-active greetd.service && break; sleep 2; done; sleep 10; echo; \
  for u in greetd.service NetworkManager.service firewalld.service; do echo "HALE $u $(systemctl is-active $u)"; done; \
  echo "HALE failed: $(systemctl --failed --plain --no-legend | cut -d" " -f1 | tr "\\n" " ")"; echo "HALE version $(. /usr/lib/os-release; echo $VERSION)"; echo HALE end'
U
)
want=$(base64 -w0 <<< $'[Unit]\nWants=hale-start-check.service')
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$work/vars.fd"
timeout 420 qemu-system-x86_64 -accel kvm -cpu host -smp 4 -m 4096 -display none -device virtio-vga -serial "file:$log" -serial "file:$said" -monitor none \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file="$work/vars.fd" \
    -drive "file=$disk,format=raw,if=virtio" -nic user,model=virtio \
    -smbios "type=11,value=io.systemd.credential.binary:systemd.extra-unit.hale-start-check.service=$unit" \
    -smbios "type=11,value=io.systemd.credential.binary:systemd.unit-dropin.multi-user.target=$want" & machine=$!
for _ in $(seq 400); do
    if grep -aq 'HALE end' "$said" 2> /dev/null || ! kill -0 "$machine" 2> /dev/null; then break; fi
    sleep 1
done
kill "$machine" 2> /dev/null || true
wait "$machine" || true
rm -f "$disk"
grep -a '^HALE' "$said" || { tail -c 4000 "$log"; echo "start.sh: the system did not start" >&2; exit 1; }
if grep -aqE '^HALE [a-zA-Z]+\.service (inactive|failed|activating)|^HALE failed: .*[a-z]' "$said"; then echo "start.sh: something does not run as it should" >&2; exit 1; fi
