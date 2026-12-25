#!/usr/bin/env bash
# Checks that the gRPC protos of a core version still contain everything the app's copies have.
#   bash tools/check_core_protos.sh 6.1.0
# Comments and spacing are ignored. A field or rpc that the app has but the core no longer has fails.
# New fields and rpcs in the core are fine.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tools/extract.sh
source tools/extract.sh
ver="${1:?usage: check_core_protos.sh VERSION}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
url="https://codeload.github.com/hiddify/hiddify-core/tar.gz/refs/tags/v${ver}"
if _have curl; then curl -fsSL --retry 5 --retry-all-errors -o "$tmp/src.tar.gz" "$url"
elif _have wget; then wget -q -O "$tmp/src.tar.gz" "$url"
else "$(_py)" -c 'import sys,urllib.request;urllib.request.urlretrieve(sys.argv[1],sys.argv[2])' "$url" "$tmp/src.tar.gz"; fi
extract_archive "$tmp/src.tar.gz" "$tmp/src"
root="$(find "$tmp/src" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
norm() { tr -d '\r' < "$1" | sed 's://.*$::; s/[[:space:]]\+/ /g; s/^ //; s/ $//' | grep -v '^$' | sort -u; }
fail=0; checked=0
while IFS= read -r f; do
  rel="${f#android/app/src/main/protos/}"
  case "$rel" in tombstone/*) continue ;; esac     # the app's own proto
  new="$root/$rel"
  if [ ! -f "$new" ]; then echo "MISSING in core $ver: $rel" >&2; fail=1; continue; fi
  checked=$((checked + 1))
  lost="$(comm -23 <(norm "$f") <(norm "$new") || true)"
  if [ -n "$lost" ]; then echo "INCOMPATIBLE proto $rel, lines gone or changed:" >&2; echo "$lost" | head -n 20 >&2; fail=1; fi
done < <(find android/app/src/main/protos -name '*.proto' | sort)
[ "$fail" = 0 ] || exit 1
echo "protos compatible with core $ver ($checked files checked)."
