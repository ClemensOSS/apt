# ClemensOSS APT repository

[Installation guide](https://clemensoss.github.io/apt/) · [Report a problem](https://github.com/ClemensOSS/apt/issues)

This archive distributes Debian packages from ClemensOSS projects. Each
package has its own licence and copyright notices in its source archive
and under `/usr/share/doc/<package>/copyright` after installation.

## Available packages

<!-- packages -->
<table>
<thead><tr><th>Suite</th><th>Package</th><th>Version</th><th>Arch</th><th>Description</th></tr></thead>
<tbody>
<tr><td>Trixie</td><td>opentvviewer</td><td>0.5.3</td><td>amd64</td><td>cross-platform digital television viewer</td></tr>
<tr><td>Sid</td><td>opentvviewer</td><td>0.5.3+sid1</td><td>amd64</td><td>cross-platform digital television viewer</td></tr>
</tbody>
</table>
<!-- /packages -->

The list shows the latest published version of each package per suite.

## Add the repository on Debian

Choose **one** suite on amd64. Keep `suite=trixie` for Debian 13 or set
`suite=sid` for Debian unstable. Existing Trixie installations need no changes.
Each suite has its own signed indexes and matching source packages.

| Debian | APT source | Packages | Sources |
| --- | --- | --- | --- |
| 13 (Trixie) | [clemensoss.sources](https://clemensoss.github.io/apt/clemensoss.sources) | [Trixie binaries](https://clemensoss.github.io/apt/dists/trixie/main/binary-amd64/Packages) | [Trixie source index](https://clemensoss.github.io/apt/dists/trixie/main/source/Sources) |
| Unstable (Sid) | [clemensoss-sid.sources](https://clemensoss.github.io/apt/clemensoss-sid.sources) | [Sid binaries](https://clemensoss.github.io/apt/dists/sid/main/binary-amd64/Packages) | [Sid source index](https://clemensoss.github.io/apt/dists/sid/main/source/Sources) |

The source file includes its signing key. The `sha256sum` line checks the
download against the expected checksum. If it differs, the commands stop
before installing the file. Verify the key fingerprint independently.

The [APT preference](https://clemensoss.github.io/apt/clemensoss.pref) below
gives ClemensOSS **priority 200**, below Debian’s usual **500**. When both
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
  # Choose one suite. Change trixie to sid for Debian unstable.
  suite=trixie
  case "$suite" in
    trixie) file=clemensoss.sources
            checksum=997730d72223e823389e9322ef133eefd9433a7c0a5edc5b10ff033264cc8654 ;;
    sid)    file=clemensoss-sid.sources
            checksum=3ada532e3403da5abab06c8208563b79c6820553cbb7092acbbf8eae1e395325 ;;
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

1. Build and test on the target Debian suite. Use a unique, increasing Debian
   version. Include a matching source package and check redistribution
   rights before uploading. Everything in the pool is public.
2. Place the binary files (`amd64` or `all`), the `.dsc` and **all** source
   files referenced by it in `pool/main/<initial>/<source-name>/` for Trixie
   or `pool/sid/main/<initial>/<source-name>/` for Sid. Use the
   first four letters for source names beginning with `lib`. For example,
   a native package named `example` uses `pool/main/e/example/`.
3. Commit the new files together on `main`. Keep earlier releases intact.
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
