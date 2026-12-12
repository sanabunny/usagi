# usagi &nbsp; [![bluebuild build badge](https://github.com/sanabunny/usagi/actions/workflows/build.yml/badge.svg)](https://github.com/sanabunny/usagi/actions/workflows/build.yml)

a fedora atomic image with pantheon and batteries included.

made with [BlueBuild](https://blue-build.org/). big thanks to [garaevdi's pantheon packages](https://github.com/garaevdi/prosto/) — most of the desktop wouldn't exist without them.

## bugs i know about
- ~~screen recording portal doesn't work~~ fixed 10 july 2026
- ~~some icons (symbolics?) are missing and idk why~~ fixed 10 july 2026
- ~~super+left/right switches ttys instead of desktops~~ can't reproduce anymore, seems fixed as of december 2026
- ~~wingpanel and the dock take a few seconds to show up~~ can't reproduce anymore, seems fixed as of december 2026
- taking a window screenshot crashes gala and logs you out. it's fixed upstream (elementary/gala#3002) but the copr hasn't rebuilt yet, so use screen or area screenshots for now

## recent changes
### december 2026
- geist is the system font now, with inter as fallback, plus fluent color emoji
- the default accent is pink and the theme is bubblegum
- on macbooks, Command acts as Ctrl by default, and "restore defaults" brings it back
- maximized windows move to a new workspace by default
- the keyring doesn't ask for a password at login anymore (stale keyring with the wrong password, plus the systemd socket daemon was winning the bus)
- broadcom bcm4331 wifi should reconnect after resume
- mona sans is downloaded at build time so github looks less ugly

### july 2026
- added `io.elementary.initial-setup` (the new user setup wizard), it's packaged and merged into garaevdi's pantheon-rpm copr now

## installation

> [!WARNING]
> this is still kind of experimental, so try it at your own discretion (see [fedora's docs](https://www.fedoraproject.org/wiki/Changes/OstreeNativeContainerStable)).

if you're on an existing atomic fedora install you can rebase to usagi:

- first rebase to the unsigned image, to get the signing keys and policies installed:
  ```
  rpm-ostree rebase ostree-unverified-registry:ghcr.io/sanabunny/usagi:latest
  ```
- reboot to finish the rebase:
  ```
  systemctl reboot
  ```
- then rebase to the signed image:
  ```
  rpm-ostree rebase ostree-image-signed:docker://ghcr.io/sanabunny/usagi:latest
  ```
- and reboot one more time:
  ```
  systemctl reboot
  ```

the `latest` tag always points at the newest build, but builds always use the fedora version pinned in `recipe.yml`, so you won't accidentally jump to the next fedora release.

## iso

if you build on fedora atomic you can generate an offline iso (instructions [here](https://blue-build.org/how-to/generate-iso/#_top)). sadly they can't be distributed on github for free because they're huge, so public projects have to host them somewhere else.

`sudo bluebuild generate-iso --iso-name usagi.iso image ghcr.io/sanabunny/usagi:latest`

## verification

the images are signed with [cosign](https://github.com/sigstore/cosign) (part of [sigstore](https://www.sigstore.dev/)). download `cosign.pub` from this repo and run:

```bash
cosign verify --key cosign.pub ghcr.io/sanabunny/usagi
```
