#!/usr/bin/env bash
set -euo pipefail

# Use a private APT state directory. Never install a key or source globally.
site=$(realpath site)
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT
cd "$temporary"
mkdir -p lists/partial cache/archives/partial preferences.d
gpg --dearmor < "$site/clemensoss.asc" > archive.gpg
suite="$site/dists/trixie"
gpgv --keyring "$PWD/archive.gpg" "$suite/InRelease"
gpgv --keyring "$PWD/archive.gpg" "$suite/Release.gpg" "$suite/Release"
sed -e '1,/^Signed-By:/d' -e 's/^  //' -e 's/^\.$//' "$site/clemensoss.sources" | cmp - "$site/clemensoss.asc"
grep -Fxq 'URIs: https://clemensoss.github.io/apt/' "$site/clemensoss.sources"
sed "s|^URIs: .*|URIs: file:$site/|" "$site/clemensoss.sources" > test.sources
touch status
options=(
	-o "Dir::State::status=$PWD/status"
	-o "Dir::Etc::sourcelist=$PWD/test.sources"
	-o Dir::Etc::sourceparts=-
	-o "Dir::Etc::preferences=$site/clemensoss.pref"
	-o "Dir::Etc::preferencesparts=$PWD/preferences.d"
	-o "Dir::State::lists=$PWD/lists"
	-o "Dir::Cache=$PWD/cache"
	-o Acquire::Languages=none
	-o APT::Update::Error-Mode=any
)
apt-get "${options[@]}" update
while read -r package
do
	apt-cache "${options[@]}" policy "$package" | grep -E '^[[:space:]]+200 file:'
	apt-get "${options[@]}" download "$package"
	apt-get "${options[@]}" source --download-only "$package"
done < <(awk '/^Package: / {print $2}' "$suite/main/binary-amd64/Packages" | LC_ALL=C sort -u)
