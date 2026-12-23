#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

mkdir site
cp clemensoss.asc clemensoss.sources clemensoss-sid.sources clemensoss.pref index.html site/
if [[ -d pool ]]
then
	if [[ -n $(find pool -type l -print -quit) ]]
	then
		echo "Package pool must not contain symlinks" >&2
		exit 1
	fi
	cp -R pool site/
fi
python3 scripts/catalog.py site/index.html
cd site
mkdir -p pool
for name in trixie sid
do
	suite="dists/$name"
	packagePool=pool/main
	if [[ "$name" == sid ]]
	then
		packagePool=pool/sid/main
	fi
	mkdir -p "$packagePool"
	binary="$suite/main/binary-amd64"
	source="$suite/main/source"
	mkdir -p "$binary" "$source"

	# Generate both indexes from this suite’s pool so packages from earlier
	# uploads and their corresponding sources remain available.
	apt-ftparchive packages "$packagePool" > "$binary/Packages"
	apt-ftparchive sources "$packagePool" > "$source/Sources"
	awk '/^Architecture: / && $2 != "amd64" && $2 != "all" {print; exit 1}' "$binary/Packages"
	gzip -n -9 -c "$binary/Packages" > "$binary/Packages.gz"
	gzip -n -9 -c "$source/Sources" > "$source/Sources.gz"

	# Refresh weekly. Allow time to recover from a missed deployment.
	apt-ftparchive \
		-o APT::FTPArchive::Release::Origin=ClemensOSS \
		-o APT::FTPArchive::Release::Label=ClemensOSS \
		-o APT::FTPArchive::Release::Suite="$name" \
		-o APT::FTPArchive::Release::Codename="$name" \
		-o APT::FTPArchive::Release::Architectures=amd64 \
		-o APT::FTPArchive::Release::Components=main \
		release "$suite" > Release
	sed "/^Date:/a Valid-Until: $(date -u -d '+30 days' '+%a, %d %b %Y %H:%M:%S UTC')" Release > "$suite/Release"
	grep -q '^Valid-Until:' "$suite/Release"
	rm Release
done
