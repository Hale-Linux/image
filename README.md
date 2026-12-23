# Hale system image

The recipe of the operating system: Fedora's bootable base image, turned into a light Plasma desktop.
Installed computers follow this image and update as a whole, with a way back.

| path | what it is |
|---|---|
| `packages/remove.txt` | parts of the server-oriented base that a desktop does not need |
| `packages/system.txt`, `packages/desktop.txt` | what is added, with a reason per group |
| `packages/prune.txt` | pulled in by a dependency, removed again |
| `rootfs/` | settings: which services run, memory, boot, new people |
| `build/` | the four steps: packages, system, initramfs, finish |
| `tests/image.sh` | checks that must pass before an image is published |

The desktop, the theme, the services and the assistant come from their own repositories; each one is
added as the result of its `make install`. `build-image.sh` in
[tooling](https://github.com/Hale-Linux/tooling) does that on a build machine, `Containerfile` shows
the same steps for podman.
