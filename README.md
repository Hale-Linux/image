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

**A tag like `v1.2.3` in any repository of Hale, or in Memo, is an update.** `clock.yml` looks every ten minutes. When a tag is new it
starts `release.yml`, which fetches the sources, builds the image, tests it, starts it once in a virtual machine, signs it and
publishes it with the next number and its notes, in about half an hour. Installed computers look every hour; the medium takes the
newest system while installing, however old it is.

* `release/versions.txt` says what the published Hale is made of. Commits without a tag reach nobody. An image carries the same list as
  `/usr/share/hale/versions.txt`; Hale Center shows from it what came new.
* Every published version also keeps a name of its own in the registry, such as `hale:0.2.2`. Computers follow `hale:45`.
* Tags with something behind the number, such as `v1.2.3-test`, are ignored, and so is a tag that was moved.
* When a build fails, nothing is published and an issue says why.
* When Hale's changes do not fit a new Memo, the rest is published with the Memo before, and an issue names the change.
* A person starts it by hand with *Run workflow*. The tag `test` reaches nobody; with it, `main` takes the main branches instead of the
  tags, to see before tagging whether they go together.
* The clock winds itself up. Should it stand still: `gh workflow run clock.yml -R Hale-Linux/image`. To hold everything back, disable
  that workflow; to go on, enable it and run it.
* For a larger step than the last number, raise `VERSION` in `rootfs/usr/lib/os-release`.

`tests/release.sh` tests the scripts in `release/`, without network. `try.yml` uses a finished Hale as a person does, in virtual
machines: it installs from an old medium without internet and takes the update in Hale Center, installs from the same medium with
internet, and installs the newest one in English. By hand, about 25 minutes; the pictures are among the artifacts of the run.

## Licence

GPL-3.0-or-later, see `LICENSE`.
