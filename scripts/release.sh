#!/usr/bin/env bash
# Stage a reviewed GitHub release locally. No archive credentials are needed.
set -euo pipefail
project=${1:?Pass a project name}
tag=${2:?Pass a release tag}
[[ $tag =~ ^v[0-9]+([.][0-9]+)+$ ]] || exit 1
version=${tag#v}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$(dirname "$0")/.."
case "$project" in
	mok-watch)
		gh release download "$tag" -R "ClemensOSS/$project" -D "$work"
		(cd "$work" && sha256sum --strict -c SHA256SUMS)
		python3 scripts/import.py trixie "$work" "$work/mok-watch_${version}_amd64.deb"
		python3 scripts/import.py sid "$work" "$work/mok-watch_${version}_sid_amd64.deb"
		;;
	tbs6985-dkms|pb16250-camera|pb16250-fingerprint)
		gh release download "$tag" -R "ClemensOSS/$project" -D "$work" -p apt.tar
		(
			cd "$work"
			tar -xf apt.tar
			sha256sum --strict -c SHA256SUMS
		)
		if [[ $project == tbs6985-dkms ]]
		then
			for suite in trixie sid
			do
				python3 scripts/import.py "$suite" "$work" "$work/tbs6985-dkms_${version}_all.deb"
			done
		else
			test -f "$work/${project}_${version}_amd64.deb"
			python3 scripts/import.py trixie "$work/source" "$work"/*.deb
		fi
		;;
	*)
		echo "Unknown project: $project" >&2
		exit 1
		;;
esac
