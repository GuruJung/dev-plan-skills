#!/usr/bin/env bash
# Read-only preflight. Pass a trusted physical root, not a path from state.json.
set -euo pipefail

fail() { printf 'check-path: %s\n' "$*" >&2; exit 1; }
[[ $# == 3 ]] || fail 'usage: check-path.sh ROOT RELATIVE file|dir|new|probe-file|probe-dir'
root=$1
relative=$2
mode=$3
case $mode in file|dir|new|probe-file|probe-dir) ;; *) fail 'invalid mode' ;; esac
[[ $root == /* && -n $relative && $relative != /* ]] || fail 'expected absolute root and relative path'

# Validate the whole spelling even when an intermediate directory is absent.
path=$root/$relative
case "$path/" in
  *//*|*/./*|*/../*|*\\*|*:*|*$'\n'*|*$'\r'*) fail 'invalid path component' ;;
esac

current=
IFS=/ read -r -a parts <<< "${path#/}"
for part in "${parts[@]}"; do
  current=$current/$part
  [[ ! -L $current ]] || fail "symbolic link: $current"
  if [[ ! -e $current ]]; then
    [[ $current == "$root/"* ]] || fail "missing root: $root"
    case $mode in
      new|probe-*) echo missing; exit 0 ;;
      *) fail "missing: $current" ;;
    esac
  fi
  if [[ $current != "$path" ]]; then
    [[ -d $current && -x $current ]] || fail "not a searchable directory: $current"
  fi
done

case $mode in
  new) fail "already exists: $path" ;;
  *file) [[ -f $path ]] || fail "not a file: $path" ;;
  *dir) [[ -d $path ]] || fail "not a directory: $path" ;;
esac
echo present
