#!/usr/bin/env bash
# Looks for a newer hiddify-core release and accepts it only if it is compatible with the app's code.
# On success it rewrites tools/cores.txt and dependencies.properties and sets GitHub outputs
# (changed, version, report). Run with:  bash tools/update_core.sh
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tools/extract.sh
source tools/extract.sh
out() { [ -n "${GITHUB_OUTPUT:-}" ] && echo "$1=$2" >> "$GITHUB_OUTPUT" || true; }
py="$(_py)"; [ -n "$py" ] || { echo "python is required" >&2; exit 1; }

read -r _ current _ <<<"$(grep -v '^[[:space:]]*#' tools/cores.txt | grep -v '^[[:space:]]*$' | head -n 1)"
tmpjson="$(mktemp)"; trap 'rm -f "$tmpjson"' EXIT
hdr=(); [ -n "${GITHUB_TOKEN:-}" ] && hdr=(-H "Authorization: Bearer $GITHUB_TOKEN")
api="https://api.github.com/repos/hiddify/hiddify-core/releases?per_page=30"
if [ -n "${UPDATE_CORE_RELEASES_FILE:-}" ]; then cp "$UPDATE_CORE_RELEASES_FILE" "$tmpjson"   # offline test hook
elif ! curl -fsSL --retry 5 --retry-delay 10 --retry-all-errors "${hdr[@]}" "$api" -o "$tmpjson"; then
  echo "Could not read the release list from GitHub (rate limit?). Try again later." >&2; exit 1
fi
latest="$("$py" - "$tmpjson" <<'PY'
import json, sys
for r in json.load(open(sys.argv[1])):          # newest first; skip drafts and pre-releases
    if not r.get("draft") and not r.get("prerelease"):
        print(r["tag_name"].lstrip("v")); break
PY
)"
echo "pinned: $current   latest stable: ${latest:-none}"
if [ -z "$latest" ] || [ "$latest" = "$current" ] || [ "$(printf '%s\n%s\n' "$current" "$latest" | sort -V | tail -n 1)" = "$current" ]; then
  echo "Nothing to update."; out changed false; exit 0
fi

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp" "$tmpjson"' EXIT
curl -fL --retry 5 --retry-delay 5 --retry-all-errors -o "$tmp/core.tar.gz" \
  "https://github.com/hiddify/hiddify-core/releases/download/v${latest}/hiddify-lib-android.tar.gz"
sha="$("$py" -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$tmp/core.tar.gz")"
extract_archive "$tmp/core.tar.gz" "$tmp/out"
aar="$(find "$tmp/out" -name '*.aar' | head -n 1)"

report="core-update-report.md"
{ echo "## hiddify-core $current -> $latest"; echo; } > "$report"
ok=1
if bash tools/check_core_api.sh "$aar" >"$tmp/api.log" 2>&1; then echo "- JNI/Kotlin API: compatible" >> "$report"
else ok=0; { echo "- JNI/Kotlin API: **INCOMPATIBLE**"; echo '```'; head -n 30 "$tmp/api.log"; echo '```'; } >> "$report"; fi
if bash tools/check_core_protos.sh "$latest" >"$tmp/proto.log" 2>&1; then echo "- gRPC protos: compatible" >> "$report"
else ok=0; { echo "- gRPC protos: **INCOMPATIBLE**"; echo '```'; head -n 30 "$tmp/proto.log"; echo '```'; } >> "$report"; fi
cat "$report"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && cat "$report" >> "$GITHUB_STEP_SUMMARY" || true

if [ "$ok" != 1 ]; then echo "Rejected: $latest is not compatible with this code."; out changed false; exit 0; fi
{ echo; echo "SHA-256 of the archive: \`$sha\`"; echo; echo "These checks compare the core's Kotlin API and protos only. They do not compile or run the app: build the test APK from this branch before merging."; } >> "$report"
sed -i "s|^hiddify-core .*|hiddify-core $latest $sha|" tools/cores.txt
printf 'core.version=%s' "$latest" > dependencies.properties
out changed true; out version "$latest"; out report "$report"
echo "Accepted $latest."
