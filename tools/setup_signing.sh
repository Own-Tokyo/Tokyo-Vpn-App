#!/usr/bin/env bash
# Builds the release keystore and android/key.properties from secrets. Run it with:  bash tools/setup_signing.sh
# Needs the environment variables KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD.
# The key never goes into the repository: the .jks goes to a temp folder, key.properties is git-ignored.
set -euo pipefail
cd "$(dirname "$0")/.."
for v in KEYSTORE_BASE64 KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  if [ -z "${!v:-}" ]; then echo "Secret/variable $v is empty or missing." >&2; exit 1; fi
done
dir="${RUNNER_TEMP:-$(mktemp -d)}"
jks="$dir/tokyo-release.jks"

# the secret may hold spaces, tabs or line breaks: strip them all, then decode
clean="$(printf '%s' "$KEYSTORE_BASE64" | tr -d ' \t\r\n')"
if ! printf '%s' "$clean" | base64 --decode > "$jks" 2>/dev/null || [ ! -s "$jks" ]; then
  py=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && { py="$c"; break; }; done
  [ -n "$py" ] || { echo "base64 failed and python is missing" >&2; exit 1; }
  CLEAN="$clean" OUT="$jks" "$py" - <<'PY' || { echo "KEYSTORE_BASE64 is not valid base64." >&2; exit 1; }
import base64, os
s = os.environ["CLEAN"]
s += "=" * (-len(s) % 4)
open(os.environ["OUT"], "wb").write(base64.b64decode(s, validate=False))
PY
fi
[ -s "$jks" ] || { echo "The decoded keystore is empty." >&2; exit 1; }

if command -v keytool >/dev/null 2>&1; then
  if ! keytool -list -keystore "$jks" -alias "$KEY_ALIAS" -storepass:env KEYSTORE_PASSWORD >/dev/null 2>&1; then
    echo "keytool could not open the keystore with this password and alias." >&2
    echo "Check KEYSTORE_PASSWORD and KEY_ALIAS, and that KEYSTORE_BASE64 is the whole .jks file." >&2
    exit 1
  fi
fi

esc() { local s="$1"; s="${s//\\/\\\\}"; printf '%s' "$s"; }   # .properties: backslash must be doubled
{
  printf 'storeFile=%s\n' "$(esc "$jks")"
  printf 'storePassword=%s\n' "$(esc "$KEYSTORE_PASSWORD")"
  printf 'keyAlias=%s\n' "$(esc "$KEY_ALIAS")"
  printf 'keyPassword=%s\n' "$(esc "$KEY_PASSWORD")"
} > android/key.properties
chmod 600 android/key.properties "$jks" 2>/dev/null || true
echo "Signing key ready (android/key.properties written, keystore outside the repo)."
