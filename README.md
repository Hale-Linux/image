# Hale system image

The recipe of the operating system: Fedora's bootable base image, turned into a light Plasma desktop.
Installed computers follow this image and update as a whole, with a way back.

| path | what it is |
|---|---|
| `packages/remove.txt` | parts of the server-oriented base that a desktop does not need |
| `packages/system.txt`, `packages/desktop.txt` | what is added, with a reason per group |
| `packages/prune.txt` | pulled in by a dependency, removed again |
| `packages/accounts.txt` | the numbers of the services' accounts, which must never change |
| `rootfs/` | settings: which services run, memory, boot, new people |
| `build/` | the four steps: packages, system, initramfs, finish |
| `release/` | how a tag becomes an update, see below |
| `tests/image.sh` | checks that must pass before an image is published |

The desktop, the theme, the services and the assistant come from their own repositories; each one is
added as the result of its `make install`. `build-image.sh` in
[tooling](https://github.com/Hale-Linux/tooling) does that on a build machine, `Containerfile` shows
the same steps for podman.

## Releases

**A tag like `v1.2.3` in any repository of Hale, or in Memo, is an update.** `.github/workflows/release.yml` looks every quarter
of an hour. When a tag is new it fetches the sources, builds the image, tests it, starts it once in a virtual machine, signs it and
publishes it with the next number and its notes. Installed computers look every hour; the medium takes the newest system while
installing, however old it is.

* `release/versions.txt` says what the published Hale is made of. Commits without a tag reach nobody.
* Tags with something behind the number, such as `v1.2.3-test`, are ignored, and so is a tag that was moved.
* When a build fails, nothing is published and an issue says why.
* When Hale's changes do not fit a new Memo, the rest is published with the Memo before, and an issue names the change.
* A person starts it by hand with *Run workflow*; the tag `test` reaches nobody.
* For a larger step than the last number, raise `VERSION` in `rootfs/usr/lib/os-release`.

`tests/release.sh` tests the scripts in `release/`, without network.

## Licence

GPL-3.0-or-later, see `LICENSE`.
