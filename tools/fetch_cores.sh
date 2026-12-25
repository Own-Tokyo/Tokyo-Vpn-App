#!/usr/bin/env bash
# Downloads the pinned prebuilt core (tools/cores.txt), checks its SHA-256 and puts the AAR in android/app/libs.
# Run it with:  bash tools/fetch_cores.sh
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tools/extract.sh
source tools/extract.sh

line="$(grep -v '^[[:space:]]*#' tools/cores.txt | grep -v '^[[:space:]]*$' | head -n 1)"
read -r name version want_sha <<<"$line"
[ -n "${version:-}" ] && [ -n "${want_sha:-}" ] || { echo "tools/cores.txt is empty or malformed" >&2; exit 1; }
url="https://github.com/hiddify/hiddify-core/releases/download/v${version}/hiddify-lib-android.tar.gz"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
archive="$tmp/core.tar.gz"

download() {
  if _have curl && curl -fL --retry 5 --retry-delay 5 --retry-all-errors -o "$archive" "$url"; then return 0; fi
  if _have wget && wget -q --tries=5 -O "$archive" "$url"; then return 0; fi
  if [ -n "$(_py)" ] && "$(_py)" - "$url" "$archive" <<'PY'
import sys, urllib.request
urllib.request.urlretrieve(sys.argv[1], sys.argv[2])
PY
  then return 0; fi
  return 1
}
sha256_of() {
  if _have sha256sum; then sha256sum "$1" | cut -d' ' -f1
  elif _have shasum; then shasum -a 256 "$1" | cut -d' ' -f1
  else "$(_py)" - "$1" <<'PY'
import hashlib, sys
print(hashlib.sha256(open(sys.argv[1], 'rb').read()).hexdigest())
PY
  fi
}

echo "Downloading $name $version"
download || { echo "download failed: $url" >&2; exit 1; }
got="$(sha256_of "$archive")"
if [ "$got" != "$want_sha" ]; then
  echo "SHA-256 mismatch for $name $version" >&2
  echo "  expected: $want_sha" >&2
  echo "  got:      $got" >&2
  exit 1
fi
extract_archive "$archive" "$tmp/out"
aar="$(find "$tmp/out" -name '*.aar' | head -n 1)"
[ -n "$aar" ] || { echo "no .aar inside the archive" >&2; exit 1; }
mkdir -p android/app/libs
find android/app/libs -maxdepth 1 -name '*.aar' -delete
cp "$aar" android/app/libs/
echo "core $version installed: $(ls -lh android/app/libs/*.aar | awk '{print $5, $9}')"
