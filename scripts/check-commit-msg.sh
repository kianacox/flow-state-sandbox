#!/usr/bin/env bash
set -o pipefail

readonly ALLOWED_TYPES="feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert"
readonly ALLOWED_SCOPES=""
readonly MAX_SUBJECT_LENGTH=100

if [[ $# -ne 1 || ! -f $1 ]]; then
  echo "usage: check-commit-msg.sh <commit-message-file>" >&2
  exit 3
fi

subject=$(grep -v '^#' "$1" | grep -m 1 -v '^[[:space:]]*$')

if [[ $subject =~ ^(Merge|Revert|fixup!|squash!|amend!)\  ]]; then
  exit 0
fi

if [[ -n $ALLOWED_SCOPES ]]; then
  scope_pattern="(\\(($ALLOWED_SCOPES)\\))?"
else
  scope_pattern="(\\([a-z0-9._/-]+\\))?"
fi
readonly header_pattern="^($ALLOWED_TYPES)$scope_pattern!?: [^ ].*$"

if [[ ! $subject =~ $header_pattern ]]; then
  echo "Commit message is not a Conventional Commit: '$subject'" >&2
  echo "Use '<type>(<optional scope>): <subject>'. Types: ${ALLOWED_TYPES//|/, }." >&2
  [[ -n $ALLOWED_SCOPES ]] && echo "Scopes: ${ALLOWED_SCOPES//|/, }." >&2
  exit 1
fi

if [[ ${#subject} -gt $MAX_SUBJECT_LENGTH ]]; then
  echo "Commit subject is longer than $MAX_SUBJECT_LENGTH characters." >&2
  exit 1
fi
