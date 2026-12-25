#!/usr/bin/env bash
# Builds the release APKs (one per ABI, plus the universal one the Gradle config adds). Run with:  bash tools/build_apk.sh
# A download failure (Maven 429 and the like) is retried after a pause.
set -uo pipefail
cd "$(dirname "$0")/.."
for wait in 90 180 0; do
  if flutter build apk --release --target lib/main_prod.dart --split-per-abi \
       --target-platform android-arm,android-arm64,android-x64 2>&1 | tee build.log; then
    [ "${PIPESTATUS[0]}" = 0 ] && exit 0
  fi
  if [ "$wait" = 0 ] || ! grep -qE 'status code 429|Could not (GET|resolve)|while downloading artifacts' build.log; then exit 1; fi
  echo "::warning::a download failed; building again in ${wait}s"; sleep "$wait"
done
