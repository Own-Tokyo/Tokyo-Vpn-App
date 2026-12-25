#!/usr/bin/env bash
# Compares the public Kotlin/JNI API of a core AAR with tools/core_api_baseline.txt.
#   bash tools/check_core_api.sh --write FILE.aar     writes the baseline
#   bash tools/check_core_api.sh FILE.aar             passes only if everything in the baseline still exists
# New classes and methods are fine. A removed or changed one fails (the app's Kotlin code would break).
# Needs a JDK (javap).
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tools/extract.sh
source tools/extract.sh
mode=check; [ "${1:-}" = "--write" ] && { mode=write; shift; }
aar="${1:?usage: check_core_api.sh [--write] FILE.aar}"
base=tools/core_api_baseline.txt
command -v javap >/dev/null 2>&1 || { echo "javap (a JDK) is required" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# classes.jar and the native library names: Python reads just those; else the whole AAR is extracted
if [ -n "$(_py)" ] && "$(_py)" - "$aar" "$tmp" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
open(sys.argv[2] + "/classes.jar", "wb").write(z.read("classes.jar"))
open(sys.argv[2] + "/so.txt", "w").write("\n".join(sorted("SO " + n for n in z.namelist() if n.endswith(".so"))) + "\n")
PY
then :; else
  extract_archive "$aar" "$tmp/aar"
  cp "$tmp/aar/classes.jar" "$tmp/classes.jar"
  (cd "$tmp/aar" && find . -name '*.so' | sed 's#^\./#SO #' | sort) > "$tmp/so.txt"
fi

classes="$(
  if [ -n "$(_py)" ]; then
    "$(_py)" - "$tmp/classes.jar" <<'PY'
import sys, zipfile
for n in sorted(zipfile.ZipFile(sys.argv[1]).namelist()):
    if n.startswith("com/hiddify/core/") and n.endswith(".class"):
        print(n[:-6].replace("/", "."))
PY
  else
    jar tf "$tmp/classes.jar" | grep '^com/hiddify/core/.*\.class$' | sed 's/\.class$//; s#/#.#g'
  fi
)"
[ -n "$classes" ] || { echo "no com.hiddify.core classes in the AAR: this is not a sing-ffi core" >&2; exit 1; }
# shellcheck disable=SC2086
{ javap -public -cp "$tmp/classes.jar" $classes | grep -v '^Compiled from'; cat "$tmp/so.txt"; } | sed 's/[[:space:]]*$//' | sort -u > "$tmp/api.txt"

if [ "$mode" = write ]; then
  cp "$tmp/api.txt" "$base"; echo "baseline written: $(wc -l < "$base") lines"; exit 0
fi
missing="$(comm -23 "$base" "$tmp/api.txt" || true)"
if [ -n "$missing" ]; then
  echo "INCOMPATIBLE: these lines of the baseline are gone or changed in $aar:" >&2
  echo "$missing" | head -n 40 >&2
  exit 1
fi
echo "core API compatible: $(wc -l < "$base") baseline lines present, $(comm -13 "$base" "$tmp/api.txt" | wc -l) new."
