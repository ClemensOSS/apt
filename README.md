# ClemensOSS APT repository

[Installation guide](https://clemensoss.github.io/apt/) · [Binary packages](https://clemensoss.github.io/apt/dists/trixie/main/binary-amd64/Packages) · [Sources](https://clemensoss.github.io/apt/dists/trixie/main/source/Sources) · [Report a problem](https://github.com/ClemensOSS/apt/issues)

This archive distributes Debian packages from ClemensOSS projects. Each
package has its own licence and copyright notices in its source archive
and under `/usr/share/doc/<package>/copyright` after installation.

## Available packages

<!-- packages -->
<table>
<thead><tr><th>Package</th><th>Version</th><th>Arch</th><th>Description</th></tr></thead>
<tbody>
<tr><td>opentvviewer</td><td>0.5.2</td><td>amd64</td><td>cross-platform digital television viewer</td></tr>
</tbody>
</table>
<!-- /packages -->

The list shows the latest published version of each package. Click the
binary index above to see all available versions.

## Add the repository on Debian 13

For Debian 13 (Trixie) on **amd64**, add the ClemensOSS repository once.
The source file includes its signing key. The `sha256sum` line checks the
download against the expected checksum. If it differs, the commands stop
before installing the file. Verify the key fingerprint independently.

The [APT preference](https://clemensoss.github.io/apt/clemensoss.pref) below
gives ClemensOSS **priority 100**, below Debian’s usual **500**. When both
archives offer a package, APT normally prefers Debian. If the repository
is already installed, start at the `printf` line and run `sudo apt update`.
See [Debian’s pinning rules](https://manpages.debian.org/trixie/apt/apt_preferences.5.en.html)
for custom priorities and target releases.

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
  printf '%s\n' 'Package: *' 'Pin: release o=ClemensOSS' 'Pin-Priority: 100' | sudo tee /etc/apt/preferences.d/clemensoss.pref >/dev/null
  sudo apt update
)
```

## Install a package

Choose a name from [Available packages](#available-packages). The commands
below use **OpenTVViewer as an example**. Substitute the package you want.

```sh
package=opentvviewer
apt-cache policy "$package"
sudo apt install "$package"
```

All installed packages receive updates through the usual Debian commands.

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
