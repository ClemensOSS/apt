# ClemensOSS APT repository

[Installation guide](https://clemensoss.github.io/apt/) · [Report a problem](https://github.com/ClemensOSS/apt/issues)

This archive distributes Debian and Ubuntu packages from ClemensOSS projects. Each
package has its own licence and copyright notices in its source archive
and under `/usr/share/doc/<package>/copyright` after installation.

## Choose a package

| Install with `sudo apt install` | Suite | Requirements |
| --- | --- | --- |
| `opentvviewer` | Trixie, Sid, Resolute | Digital TV viewer |
| `mok-watch` | Trixie, Sid | Optional Secure Boot certificate monitor. [Setup](https://github.com/ClemensOSS/mok-watch#setup-on-debian) |
| `tbs6985-dkms` | Trixie, Sid | TBS 6985 PCIe card. Use the backports kernel on Trixie. Sid is build-tested only. |
| `pb16250-fingerprint` | Trixie | Dell Pro 16 Plus, USB `0a5c:5865`. Stock kernel works. The installer fetches Broadcom's proprietary driver and firmware from Dell. |
| `pb16250-camera` | Trixie | Dell Pro 16 Plus, OV05C10. Requires backports kernel and headers ≥ 7.3.4, Intel firmware and proprietary IPU6 libraries. |

## Add the repository on Debian and Ubuntu

Choose **one** suite on amd64. Keep `suite=trixie` for Debian 13 or set
`suite=sid` for Debian unstable.
The setup selects `resolute` on Ubuntu 26.04 LTS. Only OpenTVViewer targets Ubuntu.
Each suite has its own signed indexes and matching source packages.

**Already using Trixie?** Your existing `main` source still covers OpenTVViewer,
MOK Watch and TBS. For fingerprint support add `contrib`. For the camera add
both `contrib` and `non-free`. Edit the `Components` line in
`/etc/apt/sources.list.d/clemensoss.sources` and run `sudo apt update`,
or rerun the setup below to enable all three components. Sid and Resolute use only `main`.
The original [main-only source](https://clemensoss.github.io/apt/clemensoss.sources)
remains available for Trixie. Install just one source file per system.

| Distribution | APT source | Main binaries | Main sources |
| --- | --- | --- | --- |
| 13 (Trixie) | [clemensoss-trixie.sources](https://clemensoss.github.io/apt/clemensoss-trixie.sources) | [Trixie binaries](https://clemensoss.github.io/apt/dists/trixie/main/binary-amd64/Packages) | [Trixie source index](https://clemensoss.github.io/apt/dists/trixie/main/source/Sources) |
| Unstable (Sid) | [clemensoss-sid.sources](https://clemensoss.github.io/apt/clemensoss-sid.sources) | [Sid binaries](https://clemensoss.github.io/apt/dists/sid/main/binary-amd64/Packages) | [Sid source index](https://clemensoss.github.io/apt/dists/sid/main/source/Sources) |
| Ubuntu 26.04 LTS (Resolute) | [clemensoss-resolute.sources](https://clemensoss.github.io/apt/clemensoss-resolute.sources) | [Resolute binaries](https://clemensoss.github.io/apt/dists/resolute/main/binary-amd64/Packages) | [Resolute source index](https://clemensoss.github.io/apt/dists/resolute/main/source/Sources) |

The source file includes its signing key. The `sha256sum` line checks the
download against the expected checksum. If it differs, the commands stop
before installing the file. Verify the key fingerprint independently.

The [APT preference](https://clemensoss.github.io/apt/clemensoss.pref) below
gives ClemensOSS **priority 200**, below the distribution’s usual **500**. When both
archives offer a package, APT normally prefers the distribution. See [Debian’s pinning rules](https://manpages.debian.org/trixie/apt/apt_preferences.5.en.html)
for custom priorities and target releases.

```sh
(
  set -e
  sudo apt update
  sudo apt install ca-certificates curl
  work=$(mktemp -d)
  cd "$work"
  # Set suite=sid for Debian unstable.
  suite=trixie
  . /etc/os-release
  if [ "$ID" = ubuntu ]; then
    suite=$VERSION_CODENAME
    if [ "$suite" != resolute ]; then
      echo "Only Ubuntu 26.04 LTS is supported."
      exit 1
    fi
  fi
  case "$suite" in
    trixie) file=clemensoss-trixie.sources
            checksum=31606a18155bda5d8dd6306ba9284835f1d474dee4c63da1653e77eee63a2ded ;;
    sid)    file=clemensoss-sid.sources
            checksum=3ada532e3403da5abab06c8208563b79c6820553cbb7092acbbf8eae1e395325 ;;
    resolute) file=clemensoss-resolute.sources
              checksum=59d8b994ac291b90d24429cc906e419e7ce852ffadd64f4779e9c97a04ab2f73 ;;
    *) exit 1 ;;
  esac
  curl -fsSLO "https://clemensoss.github.io/apt/$file"
  echo "$checksum  $file" | sha256sum -c -
  sudo install -m 0644 "$file" /etc/apt/sources.list.d/clemensoss.sources
  printf '%s\n' 'Package: *' 'Pin: release o=ClemensOSS' 'Pin-Priority: 200' | sudo tee /etc/apt/preferences.d/clemensoss.pref >/dev/null
  sudo apt update
)
```

## Install a package

For the TBS card or camera on Trixie, enable Debian's
[trixie-backports](https://backports.debian.org/Instructions/) first.
Install the kernel and headers, then reboot into that kernel. The camera
also needs `non-free-firmware` in Debian backports.

```sh
sudo apt install -t trixie-backports linux-image-amd64 linux-headers-amd64
# Camera only
sudo apt install -t trixie-backports firmware-intel-graphics
```

On Sid, install headers matching the running kernel before installing TBS.
Choose one of the [packages above](#choose-a-package). APT pulls in its dependencies.

```sh
package=opentvviewer
apt-cache policy "$package"
sudo apt install "$package"
```

- **TBS or camera** — Check `dkms status` for the running kernel.
  With Secure Boot enabled, enroll the DKMS signing certificate if needed.
  For TBS, load the driver with `sudo modprobe saa716x_budget`.
- **Camera** — Shut down fully and power on again. Select **Dell IPU6 Camera**
  in a PipeWire application. Use the physical privacy shutter because the LED
  may be unreliable.
- **Fingerprint** — Run `fprintd-enroll` and `fprintd-verify` as your desktop
  user. Allow any firmware update to finish before enabling fingerprint login
  with `sudo pam-auth-update`.

All installed packages receive updates through the usual APT commands.

```sh
sudo apt update
sudo apt upgrade
```

To download and unpack the selected package’s source in the current directory, run

```sh
apt source "$package"
```

To uninstall only the selected package, run

```sh
sudo apt remove "$package"
```

## Verify or remove the repository

The [ClemensOSS archive key](https://clemensoss.github.io/apt/clemensoss.asc)
has primary fingerprint `0348 DCD5 13A8 EB1A 0682 94A6 0D93 7BE8 B333 1CFD`.
Compare it against a trusted copy using GnuPG.

```sh
curl -fsSL https://clemensoss.github.io/apt/clemensoss.asc | gpg --show-keys --fingerprint
```

Removing the source stops updates for **all** ClemensOSS packages.
Installed packages remain on your system.

```sh
sudo rm /etc/apt/sources.list.d/clemensoss.sources /etc/apt/preferences.d/clemensoss.pref
sudo apt update
```

## Available packages

<!-- packages -->
<table>
<thead><tr><th>Suite</th><th>Package</th><th>Version</th><th>Arch</th><th>Component</th><th>Description</th></tr></thead>
<tbody>
<tr><td>Trixie</td><td>gstreamer1.0-pb16250-icamerasrc</td><td>0~git20260818.7517af7-1</td><td>amd64</td><td>contrib</td><td>Intel camera GStreamer source for the PB16250</td></tr>
<tr><td>Trixie</td><td>libpb16250-camhal-dev</td><td>0~git20260925.7ccab62-1</td><td>amd64</td><td>contrib</td><td>development files for the PB16250 camera HAL</td></tr>
<tr><td>Trixie</td><td>libpb16250-camhal0</td><td>0~git20260925.7ccab62-1</td><td>amd64</td><td>contrib</td><td>Intel camera HAL and configuration for the PB16250</td></tr>
<tr><td>Trixie</td><td>libpb16250-ipu6-bins</td><td>0~git20250627.30e8766-1</td><td>amd64</td><td>non-free</td><td>Intel IPU6 binary libraries for the PB16250 camera</td></tr>
<tr><td>Trixie</td><td>libpb16250-ipu6-bins-dev</td><td>0~git20250627.30e8766-1</td><td>amd64</td><td>non-free</td><td>development files for the PB16250 Intel IPU6 libraries</td></tr>
<tr><td>Trixie</td><td>mok-watch</td><td>0.1.5</td><td>amd64</td><td>main</td><td>monitor Secure Boot Machine Owner Keys and request re-enrollment</td></tr>
<tr><td>Trixie</td><td>opentvviewer</td><td>0.5.4</td><td>amd64</td><td>main</td><td>cross-platform digital television viewer</td></tr>
<tr><td>Trixie</td><td>pb16250-camera</td><td>0.2.0</td><td>amd64</td><td>contrib</td><td>complete camera stack for the Dell Pro 16 Plus PB16250</td></tr>
<tr><td>Trixie</td><td>pb16250-camera-pipewire</td><td>0.2.0</td><td>amd64</td><td>contrib</td><td>on-demand PB16250 camera provider for PipeWire</td></tr>
<tr><td>Trixie</td><td>pb16250-fingerprint</td><td>0.2.0</td><td>amd64</td><td>contrib</td><td>fprintd integration for the Dell PB16250 ControlVault 3 Plus</td></tr>
<tr><td>Trixie</td><td>pb16250-fingerprint-broadcom-installer</td><td>0.2.0</td><td>amd64</td><td>contrib</td><td>downloader for the Broadcom ControlVault 3 Plus driver (PB16250)</td></tr>
<tr><td>Trixie</td><td>pb16250-fingerprint-runtime</td><td>1.94.7+tod1-1</td><td>amd64</td><td>main</td><td>private TOD-enabled libfprint runtime for PB16250 fingerprint support</td></tr>
<tr><td>Trixie</td><td>pb16250-intel-cvs-led-dkms</td><td>7.3.4-1</td><td>amd64</td><td>main</td><td>PB16250 CVS ownership and firmware LED DKMS sources</td></tr>
<tr><td>Trixie</td><td>pb16250-ipu-bridge-dkms</td><td>7.3.4-1</td><td>amd64</td><td>main</td><td>PB16250 IPU bridge DKMS sources</td></tr>
<tr><td>Trixie</td><td>pb16250-ipu6-drivers-dkms</td><td>0~git20261104.e52f5e8f1-1</td><td>amd64</td><td>main</td><td>Intel IPU6 PSYS and supporting sensor DKMS sources</td></tr>
<tr><td>Trixie</td><td>pb16250-ov05c10-cvs-dkms</td><td>0~git20261104.e52f5e8f1-1</td><td>amd64</td><td>main</td><td>PB16250 OV05C10 runtime power-management DKMS sources</td></tr>
<tr><td>Trixie</td><td>tbs6985-dkms</td><td>0.1.6</td><td>all</td><td>main</td><td>DKMS driver for the TBS 6985 quad DVB-S/S2 PCIe card</td></tr>
<tr><td>Sid</td><td>mok-watch</td><td>0.1.5</td><td>amd64</td><td>main</td><td>monitor Secure Boot Machine Owner Keys and request re-enrollment</td></tr>
<tr><td>Sid</td><td>opentvviewer</td><td>0.5.4+sid1</td><td>amd64</td><td>main</td><td>cross-platform digital television viewer</td></tr>
<tr><td>Sid</td><td>tbs6985-dkms</td><td>0.1.6</td><td>all</td><td>main</td><td>DKMS driver for the TBS 6985 quad DVB-S/S2 PCIe card</td></tr>
<tr><td>Resolute</td><td>opentvviewer</td><td>0.5.4+resolute1</td><td>amd64</td><td>main</td><td>cross-platform digital television viewer</td></tr>
</tbody>
</table>
<!-- /packages -->

The list shows the latest published version of each package per suite.

## Publish another package

1. Build and test on the target suite. Use a unique, increasing Debian
   version. Include a matching source package and check redistribution
   rights before uploading. Everything in the pool is public.
2. For a reviewed release, run `bash scripts/release.sh PROJECT vX.Y.Z`
   from this checkout with an authenticated GitHub CLI. It accepts `mok-watch`
   releases with SHA256SUMS and `tbs6985-dkms`, `pb16250-camera` or `pb16250-fingerprint` releases containing `apt.tar`.
   Inspect the new files before committing. For individual builds use
   `python3 scripts/import.py trixie SOURCE_DIRECTORY BINARY.deb ...`.
   The importer checks source checksums and rejects changes to published files.
   For manual imports, place the binary files (`amd64` or `all`), the `.dsc` and **all** source
   files referenced by it in `pool/<component>/<initial>/<source-name>/` for Trixie
   or `pool/<suite>/main/<initial>/<source-name>/` for Sid and Resolute. Use the
   first four letters for source names beginning with `lib`. For example,
   a native package named `example` uses `pool/main/e/example/`.
3. Review the complete pool diff and merge the release into `main`. Keep earlier releases intact.
   Never overwrite a published file or commit private credentials.
4. Check [the deployment](https://github.com/ClemensOSS/apt/actions/workflows/archive.yml).
   It indexes and signs each suite separately, verifies the signatures,
   runs isolated APT downloads and publishes the generated site. The
   signed metadata expires after 30 days and is refreshed weekly.
5. Check `apt-cache policy example` and `apt source example` on a clean
   machine running the target suite. To correct a broken version, publish a higher one.

Only the archive workflow needs the signing subkey, held in the
`apt-signing` environment for `main`. Keep the primary key offline.
Treat every writer to this repository as a trusted archive maintainer.
When changing the key, update the embedded key, checksum and installation
instructions together and migrate existing clients before switching signers.
