#!/usr/bin/env bash
# Sourced by both the installed integration helper and the repository installer.
# The caller keeps fd 9 open throughout the transaction. Never unlink the lock.
acquire_file_lock() {
  local path=$1
  if [[ -L "$path" || -e "$path" && ! -f "$path" ]]; then
    printf 'Invalid lock path: %s\n' "$path" >&2
    return 1
  fi
  exec 9>>"$path" || return 1
  if command -v flock >/dev/null 2>&1; then
    flock -x 9
  elif command -v perl >/dev/null 2>&1; then
    perl -MFcntl=:flock -e '
      open(my $lock, ">&=9") or die "Cannot access lock descriptor: $!";
      flock($lock, LOCK_EX) or die "Cannot acquire lock: $!";
    '
  else
    printf 'Exclusive locking requires flock or Perl.\n' >&2
    return 1
  fi
}
