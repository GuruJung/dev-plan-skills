#!/usr/bin/env bash

skill_names=(create-dev-plan save-dev-plan implement-dev-plan)

fail() {
  printf 'error: %s\n' "$*" >&2
  return 1
}

path_exists() {
  [[ -e "$1" || -L "$1" ]]
}

assert_plain_directory_or_absent() {
  local path=$1

  if [[ -L "$path" ]]; then
    fail "refusing to use symbolic-link directory: $path"
    return
  fi
  if [[ -e "$path" && ! -d "$path" ]]; then
    fail "path exists and is not a directory: $path"
  fi
}

copy_directory_contents() {
  local source=$1 destination=$2

  ! path_exists "$destination" || return 1
  cp -a -- "$source" "$destination"
}

directories_equal() {
  # Keep GNU-only installations usable without Perl. Compare entire records,
  # rather than sorting independent mode and path fields.
  if ! command -v perl >/dev/null 2>&1; then
    local left right
    left=$(cd "$1" && find . -printf '%P:%y:%m:%l\n' | LC_ALL=C sort) || return 2
    right=$(cd "$2" && find . -printf '%P:%y:%m:%l\n' | LC_ALL=C sort) || return 2
    [[ "$left" == "$right" ]] && diff --no-dereference -qr -- "$1" "$2" >/dev/null
    return
  fi
  perl -Mstrict -Mwarnings -MFile::Compare=compare -e '
    sub entries {
      my ($dir) = @_;
      opendir(my $handle, $dir) or die "$dir: $!";
      my @files = sort grep { $_ ne "." && $_ ne ".." } readdir($handle);
      closedir($handle) or die "$dir: $!";
      return @files;
    }
    sub check {
      my ($a, $b) = @_;
      my $mode = (lstat $a)[2] // die "$a: $!";
      my $other = (lstat $b)[2] // die "$b: $!";
      exit 1 unless $mode == $other;
      if (-l _) {
        my $x = readlink($a) // die "$a: $!";
        my $y = readlink($b) // die "$b: $!";
        exit 1 unless $x eq $y;
      } elsif (-d _) {
        my @names = entries($a);
        exit 1 unless join("\0", @names) eq join("\0", entries($b));
        check("$a/$_", "$b/$_") for @names;
      } elsif (-f _) {
        my $result = compare($a, $b);
        die "Cannot compare $a and $b" if $result < 0;
        exit 1 if $result;
      } else {
        die "Unsupported file: $a";
      }
    }
    check(@ARGV);
  ' -- "$1" "$2"
}

new_managed_path() {
  local root=$1 kind=$2
  local stamp candidate existing name existing_sequence sequence=0

  stamp=$(date -u +%Y%m%dT%H%M%SZ)
  for existing in "$root/$stamp"-??????-*; do
    if path_exists "$existing"; then
      name=${existing##*/}
      existing_sequence=${name#"$stamp-"}
      existing_sequence=${existing_sequence%%-*}
      if [[ "$existing_sequence" =~ ^[0-9]{6}$ ]] &&
        ((10#$existing_sequence >= sequence)); then
        sequence=$((10#$existing_sequence + 1))
      fi
    fi
  done

  printf -v candidate '%s/%s-%06d-%s' "$root" "$stamp" "$sequence" "$kind"
  while path_exists "$candidate"; do
    sequence=$((sequence + 1))
    printf -v candidate '%s/%s-%06d-%s' "$root" "$stamp" "$sequence" "$kind"
  done
  printf '%s\n' "$candidate"
}

create_backup_set() {
  local kind=$1
  local final_path temporary_path skill target

  mkdir -p -- "$backup_root" || return 1
  final_path=$(new_managed_path "$backup_root" "$kind")
  temporary_path="$backup_root/.${final_path##*/}.tmp-$$"
  while path_exists "$temporary_path"; do
    temporary_path="$temporary_path-x"
  done
  mkdir -- "$temporary_path" || return 1

  for skill in "${skill_names[@]}"; do
    target=$target_root/$skill
    if path_exists "$target"; then
      copy_directory_contents "$target" "$temporary_path/$skill" || return 1
      directories_equal "$target" "$temporary_path/$skill" || {
        rm -rf -- "$temporary_path"
        fail "backup verification failed for $skill"
        return
      }
    fi
  done

  {
    printf 'schema_version=1\n'
    printf 'kind=%s\n' "$kind"
    printf 'created_at=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'skills=%s\n' "${skill_names[*]}"
  } >"$temporary_path/.dev-plan-workflow-backup" || return 1

  mv -- "$temporary_path" "$final_path" || return 1
  printf '%s\n' "$final_path"
}

prune_backups() {
  local path kind marker
  local -a backups=()

  [[ -d "$backup_root" && ! -L "$backup_root" ]] || return 0
  while IFS= read -r path; do
    backups+=("$path")
  done < <(
    for path in \
      "$backup_root"/????????T??????Z-??????-install \
      "$backup_root"/????????T??????Z-??????-uninstall; do
      [[ -d "$path" && ! -L "$path" ]] || continue
      marker=$path/.dev-plan-workflow-backup
      [[ -f "$marker" && ! -L "$marker" ]] || continue
      kind=${path##*-}
      grep -Fxq 'schema_version=1' "$marker" || continue
      grep -Fxq "kind=$kind" "$marker" || continue
      printf '%s\n' "$path"
    done | sort
  )

  while ((${#backups[@]} > 5)); do
    rm -rf -- "${backups[0]}" || return 1
    backups=("${backups[@]:1}")
  done
}

make_transaction_directory() {
  local kind=$1 candidate

  candidate="$target_parent/.dev-plan-workflow-${kind}-$(date -u +%Y%m%dT%H%M%SZ)-$$"
  while path_exists "$candidate"; do
    candidate="$candidate-x"
  done
  mkdir -- "$candidate" || return 1
  printf '%s\n' "$candidate"
}

# Normalize before comparing roots. Reject links even above a missing leaf.
# /tmp and /var on macOS are system aliases for the corresponding /private paths.
plain_root() {
  local input=$1 part path=
  [[ -n "$input" && "$input" != *$'\n'* ]] || return 1
  [[ "$input" == /* ]] || input="$(pwd -P)/$input"
  case "$OSTYPE:$input/" in
    darwin*:/tmp/*|darwin*:/var/*) input=/private$input ;;
  esac
  while [[ -n "$input" ]]; do
    part=${input%%/*}
    if [[ "$input" == */* ]]; then input=${input#*/}; else input=; fi
    case $part in
      ''|.) continue ;;
      ..) path=${path%/*}; continue ;;
    esac
    path=$path/$part
    assert_plain_directory_or_absent "$path" || return 1
  done
  [[ -n "$path" ]] || return 1
  printf '%s\n' "$path"
}

validate_roots() {
  local path
  for path in "$target_root" "$backup_root"; do
    [[ $(plain_root "$path") == "$path" ]] || fail "unsafe installation path: $path"
    if [[ "$source_root/" == "$path/"* || "$path/" == "$source_root/"* || "$path" -ef "$source_root" ]]; then
      fail "installation path overlaps source: $path"
    fi
  done
  if [[ "$target_root/" == "$backup_root/"* || "$backup_root/" == "$target_root/"* ||
        "$target_root" -ef "$backup_root" ]]; then
    fail 'overlapping target and backup directories'
  fi
}

# A killed transaction can leave no installed names to discover. Retain
# recovery data and block a fresh installation until it is resolved.
check_interrupted_transaction() {
  local parent=$1 stage
  for stage in "$parent"/.dev-plan-workflow-stage-* "$parent"/.dev-plan-workflow-uninstall-*; do
    [[ -d "$stage" && ! -L "$stage" ]] || continue
    if path_exists "$stage/.target"; then
      fail "interrupted installation: inspect recovery data and original target in $stage"
      return 1
    fi
  done
}

# Probe a candidate under its lock so an upgrade cannot hide all three
# managed directories during the short interval between renames.
detect_target() {
  local candidate skill parent found= probe
  if [[ -n ${DEV_PLAN_WORKFLOW_TARGET_ROOT:-} ]]; then
    plain_root "$DEV_PLAN_WORKFLOW_TARGET_ROOT"
    return
  fi
  for candidate in "$HOME/.agents/skills" "$HOME/.codex/skills" "${CODEX_HOME:-$HOME/.codex}/skills"; do
    candidate=$(plain_root "$candidate") || return 1
    parent=$(dirname -- "$candidate") || return 1
    [[ -d "$candidate" ]] || continue
    if [[ $1 == probe ]] && path_exists "$parent/.dev-plan-workflow.lock"; then
      acquire_file_lock "$parent/.dev-plan-workflow.lock" || return 1
      check_interrupted_transaction "$parent" || return 1
    fi
    for skill in "${skill_names[@]}"; do
      if path_exists "$candidate/$skill"; then
        probe=$(cd "$candidate" && pwd -P) || return 1
        if [[ -n "$found" && ! "$found" -ef "$probe" ]]; then
          fail "multiple installations: $found, $probe; specify DEV_PLAN_WORKFLOW_TARGET_ROOT"
          return 1
        fi
        found=$probe
        break
      fi
    done
    exec 9>&-
  done
  plain_root "${found:-$HOME/.agents/skills}"
}

acquire_workflow_lock() {
  local confirmed
  mkdir -p -- "$target_parent"
  acquire_file_lock "$target_parent/.dev-plan-workflow.lock"
  check_interrupted_transaction "$target_parent"
  confirmed=$(detect_target recheck)
  [[ "$confirmed" == "$target_root" ]] || fail 'installation location changed while waiting'
  printf 'target: %s\n' "$target_root"
}

validate_sources() {
  local skill source metadata expected_implicit

  for skill in "${skill_names[@]}"; do
    source=$source_root/$skill
    metadata=$source/agents/openai.yaml
    expected_implicit=false
    if [[ "$skill" == save-dev-plan ]]; then
      expected_implicit=true
    fi

    [[ -d "$source" && ! -L "$source" ]] || fail "missing skill source: $source"
    [[ -f "$source/SKILL.md" ]] || fail "missing SKILL.md: $source/SKILL.md"
    [[ -f "$metadata" ]] || fail "missing agent metadata: $metadata"
    grep -Eq \
      "^[[:space:]]*allow_implicit_invocation:[[:space:]]*$expected_implicit[[:space:]]*$" \
      "$metadata" || fail "unexpected implicit invocation policy: $metadata"
  done

  local checker=$source_root/save-dev-plan/scripts/check-path.sh
  [[ -f "$checker" && ! -L "$checker" && -x "$checker" ]] && bash -n "$checker" ||
    fail 'missing or invalid path checker'
  [[ -x "$source_root/implement-dev-plan/scripts/integrate-feature.sh" ]] ||
    fail 'integration helper is not executable'
  [[ -x "$source_root/implement-dev-plan/scripts/promote-spec.sh" ]] ||
    fail 'spec promotion helper is not executable'
}

initialize_paths() {
  if [[ -n ${FEATURE_WORKFLOW_TARGET_ROOT+x} ||
        -n ${FEATURE_WORKFLOW_BACKUP_ROOT+x} ]]; then
    fail 'legacy FEATURE_WORKFLOW_* variables are unsupported; use DEV_PLAN_WORKFLOW_*'
    return
  fi
  script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[1]}")" && pwd -P)
  repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
  source_root=$repo_root/skills
  : "${HOME:?HOME must be set}"
  local lock_helper=$source_root/implement-dev-plan/scripts/workflow-lock.sh
  [[ -f "$lock_helper" && ! -L "$lock_helper" ]] || fail 'missing or unsafe lock helper'
  source "$lock_helper"
  target_root=$(detect_target probe)
  target_parent=$(dirname -- "$target_root")
  backup_root=$(plain_root "${DEV_PLAN_WORKFLOW_BACKUP_ROOT:-$target_parent/skill-backups/dev-plan-workflow}")
}
