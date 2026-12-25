#!/usr/bin/env bash
set -euo pipefail

fingerprint=0348DCD513A8EB1A068294A60D937BE8B3331CFD
export GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill gpg-agent || true; rm -rf "$GNUPGHOME"' EXIT
printf '%s\n' "${APT_SIGNING_SUBKEY:?}" | gpg --batch --import
unset APT_SIGNING_SUBKEY
gpg --batch --with-colons --list-secret-keys "$fingerprint" |
	awk -F: '$1=="sec" && $15=="#" {stub=1} $1=="ssb" && $15=="+" {signer=1} END {exit !(stub && signer)}'
for suite in site/dists/{trixie,sid,resolute}
do
	gpg --batch --local-user "$fingerprint" --clearsign --output "$suite/InRelease" "$suite/Release"
	gpg --batch --local-user "$fingerprint" --armor --detach-sign --output "$suite/Release.gpg" "$suite/Release"
done
