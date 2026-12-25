#!/usr/bin/env bash
# Pulls the real error out of the build logs and writes a short digest to the job's Summary page.
# Usage: bash tools/ci_digest.sh [log files...]      (with no arguments it reads ci-logs/*.log and build.log)
# It ALWAYS writes something, even when no log exists, so the Summary is never empty after a failure.
set -uo pipefail
out="$(mktemp)"
logs=()
for f in "$@" ci-logs/*.log build.log; do
  [ -s "$f" ] || continue
  case " ${logs[*]:-} " in *" $f "*) continue ;; esac
  logs+=("$f")
done
{
  echo "## Build error digest"
  echo
  if command -v gh >/dev/null 2>&1 && [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_RUN_ID:-}" ]; then
    steps="$(gh run view "$GITHUB_RUN_ID" --json jobs --jq '.jobs[].steps[] | select(.conclusion=="failure") | .name' 2>/dev/null || true)"
    [ -n "$steps" ] && { echo "**Failed step:** $steps"; echo; }
  fi
  if [ "${#logs[@]}" = 0 ]; then
    echo "No log file was written, so the failure happened before the logs started"
    echo "(checkout, Java, Android SDK, Flutter or NDK setup). Open the red step in this run and copy its last lines."
  fi
  for log in "${logs[@]:-}"; do
    [ -n "$log" ] || continue
    echo "### $log ($(wc -l < "$log") lines)"
    echo
    if grep -q 'What went wrong' "$log"; then
      echo '**Gradle: what went wrong**'; echo '```'
      grep -n -A 12 -m 1 'What went wrong' "$log" | cut -c1-300
      echo '```'
    fi
    echo '**Error lines**'; echo '```'
    grep -n -E '^e: |: error: |Error: |error\[E[0-9]+\]|^error:|Exception|FAILED|FAILURE|Could not|not found|No such file|mismatch|ERR!|fatal:|Permission denied|Unhandled|Failed to' "$log" \
      | grep -v -E '^[0-9]+[:-][[:space:]]*(\[[ +0-9a-z]*\][[:space:]]*)*(at |\.\.\. [0-9]+ more)' | cut -c1-300 | head -n 45
    echo '```'
    echo '**Last 30 lines**'; echo '```'
    tail -n 30 "$log" | cut -c1-300
    echo '```'
    echo
  done
} > "$out"
cat "$out"
[ -n "${GITHUB_STEP_SUMMARY:-}" ] && cat "$out" >> "$GITHUB_STEP_SUMMARY"
rm -f "$out"
exit 0
