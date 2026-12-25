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
| `tests/media.sh` | a part of them: what installation media rely on, which nobody can repair any more |

The desktop, the theme, the services and the assistant come from their own repositories; each one is
added as the result of its `make install`. `build-image.sh` in
[tooling](https://github.com/Hale-Linux/tooling) does that on a build machine, `Containerfile` shows
the same steps for podman.

## Releases

**A tag like `v1.2.3` in any repository of Hale, or in Memo, is an update.** `clock.yml` looks every ten minutes. When a tag is new it
starts `release.yml`. That runs `make check` of every repository with a new tag and builds the image. In a virtual machine the new Hale has
to start, and the published one has to take it as an update and start again. The image is signed and stored under the next number, which no
computer follows, and `try.yml` uses it there as a person does: an old medium installs it in four ways, and an installed Hale takes it, once in
Hale Center and once by itself. **Only when all of this went well does the update reach anybody**: the name that computers follow moves to this
very image, and the notes are written. All this takes about 35 minutes. Installed computers look every hour; the medium takes the newest
system while installing, however old it is.

* `release/versions.txt` says what the published Hale is made of. Commits without a tag reach nobody. An image carries the same list as
  `/usr/share/hale/versions.txt`; Hale Center shows from it what came new.
* Since 0.2.2 every version has a name of its own in the registry, such as `hale:0.2.2`. Computers follow `hale:45`. A version that did not
  pass has such a name too, until the next attempt takes its number.
* Tags with something behind the number, such as `v1.2.3-test`, are ignored, and so is a tag that was moved. A published tag cannot be taken
  back: repair the fault and set a higher one. Whoever deletes a tag that was a mistake writes the right line into `versions.txt` as well.
* What fails is tried once more, the use as a person at once and on other machines, everything else from the beginning. When it fails again
  nothing is published, and an issue says what did not work; as long as it is open, the same versions are not tried again. The next version
  that comes out closes it.
* Stopping a run by hand leaves such an issue too. That holds back the tag only until the next one comes in any repository, and then both go
  out. A tag that was a mistake has to be taken away: `git push --delete origin v1.2.3`, then stop the run.
* After a week without a release Hale is built all the same, because every build brings what Fedora has repaired. What an issue holds back
  stays held back.
* When a new Memo and Hale's changes to it (`memo-package`) do not fit each other, one of them waits, or both. Everything else goes on, and an
  issue names the change. A newer tag of either is tried again.
* A person starts it by hand with *Run workflow*. The tag `test` goes the whole way and reaches nobody; with it, `main` takes the main
  branches instead of the tags, to see before tagging whether they go together.
* The clock winds itself up. Should it stand still: `gh workflow run clock.yml -R Hale-Linux/image`. To hold everything back, disable
  that workflow; to go on, enable it and run it.
* For a larger step than the last number, raise `VERSION` in `rootfs/usr/lib/os-release`.

`tests/release.sh` tests the scripts in `release/`, without network. `try.yml` uses a finished medium as a person does, in virtual
machines. It installs without internet and takes the update in Hale Center; it lets the published version take it by itself, with the button
of the message; and it installs with internet: on an empty disk, through the pages, next to another system and on an encrypted disk. The
release line calls it with an old medium; by hand it takes the address of any other, and then it also installs in English. It needs ten to
fifteen minutes. The pictures are among the artifacts of the run.

## Licence

GPL-3.0-or-later, see `LICENSE`.
