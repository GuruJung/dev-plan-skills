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
    flock -x 9 || return 1
  elif command -v perl >/dev/null 2>&1; then
    perl -MFcntl=:flock -e '
      open(my $lock, ">&=9") or die "Cannot access lock descriptor: $!";
      flock($lock, LOCK_EX) or die "Cannot acquire lock: $!";
    ' || return 1
  else
    printf 'Exclusive locking requires flock or Perl.\n' >&2
    return 1
  fi
  # A waiter can acquire a now-unlinked inode. macOS /dev/fd entries
  # are special devices, so compare fstat and lstat directly there.
  [[ ! -L "$path" && -f "$path" ]] || return 1
  if [[ "$OSTYPE" == darwin* ]]; then
    perl -e '
      open(my $lock, ">&=9") or die "Cannot inspect lock: $!";
      my @held = stat($lock);
      my @current = lstat($ARGV[0]);
      die "Lock file changed while waiting" unless @held && @current &&
        $held[0] == $current[0] && $held[1] == $current[1];
    ' -- "$path"
  else
    [[ /dev/fd/9 -ef "$path" ]]
  fi
}
