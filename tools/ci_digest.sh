#!/usr/bin/env bash
# Pulls the real error out of a huge build log and prints a short digest (also to the job summary).
# Usage: bash tools/ci_digest.sh build.log
set -uo pipefail
log="${1:-build.log}"
[ -s "$log" ] || { echo "No log file: $log"; exit 0; }
out="$(mktemp)"
{
  echo "## Build error digest"
  echo
  echo "Log size: $(wc -l < "$log") lines. Showing only the lines that explain the failure."
  echo
  echo '### Gradle: "What went wrong"'
  echo '```'
  grep -n -A 25 -m 2 'What went wrong' "$log" | cut -c1-300 | head -n 60
  echo '```'
  echo
  echo '### Compiler errors (Kotlin / Dart / Rust / Go / C++)'
  echo '```'
  grep -n -E '^e: |: error: |^error(\[E[0-9]+\])?:|Error: |error\[E[0-9]+\]|cannot find|undefined reference|could not compile|panicked at|FAILED|Execution failed for task' "$log" \
    | grep -v -E 'at org\.gradle|at java\.|at kotlin\.|\.java:[0-9]+\)' | cut -c1-300 | head -n 60
  echo '```'
  echo
  echo '### Last 40 lines'
  echo '```'
  tail -n 40 "$log" | cut -c1-300
  echo '```'
} > "$out"
cat "$out"
[ -n "${GITHUB_STEP_SUMMARY:-}" ] && cat "$out" >> "$GITHUB_STEP_SUMMARY"
rm -f "$out"
