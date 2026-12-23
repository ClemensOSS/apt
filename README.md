# ClemensOSS APT repository

[Installation guide](https://clemensoss.github.io/apt/) · [Binary packages](https://clemensoss.github.io/apt/dists/trixie/main/binary-amd64/Packages) · [Sources](https://clemensoss.github.io/apt/dists/trixie/main/source/Sources) · [Report a problem](https://github.com/ClemensOSS/apt/issues)

This archive distributes Debian packages from ClemensOSS projects. Each
package has its own licence and copyright notices in its source archive
and under `/usr/share/doc/<package>/copyright` after installation.

## Install on Debian 13

For Debian 13 (Trixie) on **amd64**, add the ClemensOSS repository once.
The source file includes its signing key. These commands check the file
before installing it and leave your existing Debian sources in place.

```sh
(
  set -e
  sudo apt update
  sudo apt install ca-certificates curl
  work=$(mktemp -d)
  cd "$work"
  curl -fsSLO https://clemensoss.github.io/apt/clemensoss.sources
  echo '997730d72223e823389e9322ef133eefd9433a7c0a5edc5b10ff033264cc8654  clemensoss.sources' | sha256sum -c -
  sudo install -m 0644 clemensoss.sources /etc/apt/sources.list.d/clemensoss.sources
  sudo apt update
  sudo apt install opentvviewer
)
```

Launch **OpenTVViewer** from the applications menu or run `opentv-viewer`.
The same package includes `opentv-inspector`. Updates arrive through the
normal `sudo apt update` and `sudo apt upgrade` commands.

<details>
<summary>Check the signing key, download source or remove the package</summary>

The [ClemensOSS archive key](https://clemensoss.github.io/apt/clemensoss.asc)
has primary fingerprint `0348 DCD5 13A8 EB1A 0682 94A6 0D93 7BE8 B333 1CFD`.
To inspect it with GnuPG and download the corresponding source, run

```sh
curl -fsSL https://clemensoss.github.io/apt/clemensoss.asc | gpg --show-keys --fingerprint
apt-cache policy opentvviewer
apt source opentvviewer
```

To remove OpenTVViewer, run `sudo apt remove opentvviewer`. Only remove the
shared repository if you no longer want updates for **any** ClemensOSS package.

```sh
sudo rm /etc/apt/sources.list.d/clemensoss.sources
sudo apt update
```

</details>

## Publish another package

1. Build and test on Debian stable. Use a unique, increasing Debian
   version. Include a matching source package and check redistribution
   rights before uploading. Everything in the pool is public.
2. Place the binary files (`amd64` or `all`), the `.dsc` and **all** source
   files referenced by it in `pool/main/<initial>/<source-name>/`. Use the
   first four letters for source names beginning with `lib`. For example,
   a native package named `example` uses `pool/main/e/example/`.
3. Commit the new files together on `main`. Keep earlier releases intact.
   Never overwrite a published file or commit private credentials.
4. Check [the deployment](https://github.com/ClemensOSS/apt/actions/workflows/archive.yml).
   It indexes the entire pool, signs the release, verifies the signatures,
   runs isolated APT downloads and publishes the generated site. The
   signed metadata expires after 30 days and is refreshed weekly.
5. Check `apt-cache policy example` and `apt source example` on a clean
   Debian 13 machine. To correct a broken version, publish a higher one.

Only the archive workflow needs the signing subkey, held in the
`apt-signing` environment for `main`. Keep the primary key offline.
Treat every writer to this repository as a trusted archive maintainer.
When changing the key, update the embedded key, checksum and installation
instructions together and migrate existing clients before switching signers.
