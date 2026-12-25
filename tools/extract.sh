#!/usr/bin/env bash
# Source this file:  source tools/extract.sh ; extract_archive FILE DEST
# Tries several tools one after another. A tool that is missing, or is found but fails, is skipped.
# zip/aar/jar: unzip, 7z, python, tar      tar.gz/tgz/tar: tar, 7z, python

_have() { command -v "$1" >/dev/null 2>&1; }
_py() { if _have python3; then echo python3; elif _have python; then echo python; fi; }
_7z() { local c; for c in 7z 7zz 7za; do if _have "$c"; then echo "$c"; return; fi; done; }
_filled() { [ -d "$1" ] && [ -n "$(ls -A "$1" 2>/dev/null)" ]; }

_do_unzip() { unzip -q -o "$1" -d "$2"; }
_do_7z() {
  local z; z="$(_7z)"
  case "$1" in
    *.tar.gz|*.tgz) "$z" x -y -so "$1" | "$z" x -y -si -ttar -o"$2" >/dev/null ;;
    *) "$z" x -y -o"$2" "$1" >/dev/null ;;
  esac
}
_do_python() {
  "$(_py)" - "$1" "$2" <<'PY'
import sys, zipfile, tarfile
f, d = sys.argv[1], sys.argv[2]
if f.endswith(('.zip', '.aar', '.jar')):
    zipfile.ZipFile(f).extractall(d)
else:
    tarfile.open(f).extractall(d)
PY
}
_do_tar() {
  case "$1" in
    *.tar.gz|*.tgz) tar -xzf "$1" -C "$2" ;;
    *.tar) tar -xf "$1" -C "$2" ;;
    *) tar -xf "$1" -C "$2" ;;   # bsdtar reads zip too
  esac
}

extract_archive() {
  local file="$1" dest="$2" tools t
  case "$file" in
    *.zip|*.aar|*.jar) tools="unzip 7z python tar" ;;
    *.tar.gz|*.tgz|*.tar) tools="tar 7z python" ;;
    *) echo "extract: unknown archive type: $file" >&2; return 2 ;;
  esac
  for t in $tools; do
    case "$t" in
      7z) [ -n "$(_7z)" ] || continue ;;
      python) [ -n "$(_py)" ] || continue ;;
      *) _have "$t" || continue ;;
    esac
    rm -rf "$dest"; mkdir -p "$dest"
    echo "extract: trying $t" >&2
    if "_do_$t" "$file" "$dest" && _filled "$dest"; then return 0; fi
    echo "extract: $t did not work, trying the next tool" >&2
  done
  echo "extract: no tool could extract $file" >&2
  return 1
}
