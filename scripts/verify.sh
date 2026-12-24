#!/usr/bin/env bash
set -euo pipefail

# Use a private APT state directory. Never install a key or source globally.
site=$(realpath site)
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT
gpg --dearmor < "$site/clemensoss.asc" > "$temporary/archive.gpg"
# Older OpenTVViewer installation instructions pin the main-only file.
sed 's/^Components: main contrib non-free$/Components: main/' "$site/clemensoss-trixie.sources" | cmp - "$site/clemensoss.sources"
for name in trixie sid
do
	mkdir "$temporary/$name"
	cd "$temporary/$name"
	config="$site/clemensoss-trixie.sources"
	pool=pool
	if [[ "$name" == sid ]]
	then
		config="$site/clemensoss-sid.sources"
		pool=pool/sid
	fi
	grep -Fxq "Suites: $name" "$config"
	mkdir -p lists/partial cache/archives/partial preferences.d
	suite="$site/dists/$name"
	gpgv --keyring "$temporary/archive.gpg" "$suite/InRelease"
	gpgv --keyring "$temporary/archive.gpg" "$suite/Release.gpg" "$suite/Release"
	sed -e '1,/^Signed-By:/d' -e 's/^  //' -e 's/^\.$//' "$config" | cmp - "$site/clemensoss.asc"
	grep -Fxq 'URIs: https://clemensoss.github.io/apt/' "$config"
	sed "s|^URIs: .*|URIs: file:$site/|" "$config" > test.sources
	grep -Fxq "Codename: $name" "$suite/Release"
	components=$(sed -n 's/^Components: //p' "$config")
	grep -Fxq "Components: $components" "$suite/Release"
	for component in $components
	do
		awk -v prefix="$pool/$component/" '/^(Filename|Directory): / && index($2,prefix)!=1 {exit 1}' \
			"$suite/$component/binary-amd64/Packages" "$suite/$component/source/Sources"
	done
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
		apt-cache "${options[@]}" policy "$package" | grep -E "^[[:space:]]+200 file:.* $name/[^ ]+ "
		apt-get "${options[@]}" download "$package"
		apt-get "${options[@]}" source --download-only "$package"
	done < <(awk '/^Package: / {print $2}' "$suite"/*/binary-amd64/Packages | LC_ALL=C sort -u)
done
