#!/usr/bin/env bash
set -o pipefail

readonly EXIT_ALLOW=0
readonly EXIT_BLOCK=2
readonly FALLBACK_DEFAULT_BRANCH=main

repo_dir=${CLAUDE_PROJECT_DIR:-.}

read_tool_command() {
  local payload
  payload=$(cat)
  if command -v jq >/dev/null 2>&1; then
    jq -r '.tool_input.command // empty' <<<"$payload"
    return
  fi
  local command_field='"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  if [[ $payload =~ $command_field ]]; then
    local value=${BASH_REMATCH[1]}
    value=${value//\\n/$'\n'}
    value=${value//\\t/ }
    value=${value//\\\"/\"}
    value=${value//\\\\/\\}
    printf '%s\n' "$value"
  fi
}

find_default_branch() {
  local origin_head
  origin_head=$(git -C "$repo_dir" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  if [[ -n $origin_head ]]; then
    echo "${origin_head#origin/}"
  else
    echo "$FALLBACK_DEFAULT_BRANCH"
  fi
}

find_current_branch() {
  git -C "$repo_dir" symbolic-ref --quiet --short HEAD 2>/dev/null
}

block() {
  echo "BLOCKED by .claude/hooks/block-dangerous-git.sh: $1. The user has not allowed this. Find a safer way, or ask the user to run it." >&2
  exit "$EXIT_BLOCK"
}

split_into_segments() {
  local text=$1
  text=${text//&&/$'\n'}
  text=${text//||/$'\n'}
  text=${text//;/$'\n'}
  text=${text//|/$'\n'}
  text=${text//&/$'\n'}
  text=${text//(/ }
  text=${text//)/ }
  printf '%s\n' "$text"
}

strip_quotes() {
  local word=$1
  word=${word//\"/}
  word=${word//\'/}
  printf '%s' "$word"
}

branch_name_of_ref() {
  local ref=$1
  ref=${ref#refs/heads/}
  if [[ $ref == HEAD || -z $ref ]]; then
    find_current_branch
  else
    printf '%s' "$ref"
  fi
}

is_short_flag_cluster_with() {
  local word=$1 letter=$2
  [[ $word =~ ^-[a-zA-Z]+$ && $word == *"$letter"* ]]
}

check_reset() {
  local arg
  for arg in "$@"; do
    [[ $arg == --hard ]] && block "git reset --hard discards uncommitted work"
  done
}

check_clean() {
  local arg
  for arg in "$@"; do
    if [[ $arg == --force ]] || is_short_flag_cluster_with "$arg" f; then
      block "git clean with force deletes untracked files"
    fi
  done
}

check_branch() {
  local default_branch=$1
  shift
  local deletes=false arg
  local -a names=()
  for arg in "$@"; do
    if [[ $arg == --delete ]] || is_short_flag_cluster_with "$arg" d || is_short_flag_cluster_with "$arg" D; then
      deletes=true
    elif [[ $arg != -* ]]; then
      names+=("$arg")
    fi
  done
  [[ $deletes == true ]] || return 0
  local name
  for name in "${names[@]}"; do
    [[ $name == "$default_branch" ]] && block "deleting the default branch '$default_branch'"
  done
}

check_push() {
  local default_branch=$1
  shift
  local forces=false deletes=false pushes_everything=false skip_next=false arg
  local -a positionals=()
  local -a lease_refs=()
  for arg in "$@"; do
    if [[ $skip_next == true ]]; then
      skip_next=false
      continue
    fi
    case $arg in
      --force | --force-with-lease) forces=true ;;
      --force-with-lease=*)
        forces=true
        local lease=${arg#--force-with-lease=}
        lease_refs+=("${lease%%:*}")
        ;;
      --delete) deletes=true ;;
      --mirror) block "git push --mirror can overwrite and delete the default branch" ;;
      --all | --branches) pushes_everything=true ;;
      -o | --push-option | --repo | --receive-pack | --exec) skip_next=true ;;
      --*) ;;
      -*)
        is_short_flag_cluster_with "$arg" f && forces=true
        is_short_flag_cluster_with "$arg" d && deletes=true
        ;;
      *) positionals+=("$arg") ;;
    esac
  done

  local lease_ref
  for lease_ref in "${lease_refs[@]}"; do
    [[ $(branch_name_of_ref "$lease_ref") == "$default_branch" ]] && block "force push to the default branch '$default_branch'"
  done

  if [[ $pushes_everything == true && $forces == true ]]; then
    block "force push of every branch, which includes the default branch '$default_branch'"
  fi

  local -a refspecs=("${positionals[@]:1}")
  if [[ ${#refspecs[@]} -eq 0 && $pushes_everything == false ]]; then
    refspecs=("$(find_current_branch)")
  fi

  local refspec source destination refspec_forces
  for refspec in "${refspecs[@]}"; do
    refspec_forces=$forces
    if [[ $refspec == +* ]]; then
      refspec_forces=true
      refspec=${refspec#+}
    fi
    if [[ $refspec == *:* ]]; then
      source=${refspec%%:*}
      destination=$(branch_name_of_ref "${refspec#*:}")
    else
      source=$refspec
      destination=$(branch_name_of_ref "$refspec")
    fi
    [[ $destination == "$default_branch" ]] || continue
    if [[ $deletes == true || ( $refspec == *:* && -z $source ) ]]; then
      block "deleting the default branch '$default_branch' on the remote"
    fi
    [[ $refspec_forces == true ]] && block "force push to the default branch '$default_branch'"
  done
}

check_git_segment() {
  local default_branch=$1
  shift
  local -a words=()
  local word
  for word in "$@"; do
    words+=("$(strip_quotes "$word")")
  done

  local index=0 git_index=-1
  for word in "${words[@]}"; do
    if [[ $word == git || $word == */git || $word == git.exe || $word == */git.exe ]]; then
      git_index=$index
      break
    fi
    index=$((index + 1))
  done
  [[ $git_index -ge 0 ]] || return 0

  local position=$((git_index + 1))
  while [[ $position -lt ${#words[@]} ]]; do
    case ${words[$position]} in
      -C | -c | --git-dir | --work-tree | --namespace) position=$((position + 2)) ;;
      -*) position=$((position + 1)) ;;
      *) break ;;
    esac
  done
  [[ $position -lt ${#words[@]} ]] || return 0

  local subcommand=${words[$position]}
  local -a arguments=("${words[@]:position+1}")
  case $subcommand in
    reset) check_reset "${arguments[@]}" ;;
    clean) check_clean "${arguments[@]}" ;;
    branch) check_branch "$default_branch" "${arguments[@]}" ;;
    push) check_push "$default_branch" "${arguments[@]}" ;;
  esac
}

main() {
  local tool_command
  tool_command=$(read_tool_command)
  [[ $tool_command == *git* ]] || exit "$EXIT_ALLOW"

  local default_branch
  default_branch=$(find_default_branch)

  local segment
  local -a segment_words
  while IFS= read -r segment; do
    read -ra segment_words <<<"$segment"
    [[ ${#segment_words[@]} -gt 0 ]] || continue
    check_git_segment "$default_branch" "${segment_words[@]}"
  done < <(split_into_segments "$tool_command")

  exit "$EXIT_ALLOW"
}

main
