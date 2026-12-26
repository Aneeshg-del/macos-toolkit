#!/bin/bash
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
script="$root/bin/mac-check"
bash -n "$script"
bash "$script" --help | grep -q 'Usage: mac-check'
if bash "$script" --not-a-real-option >/dev/null 2>&1; then
  printf '%s\n' 'Expected invalid option to fail' >&2
  exit 1
else
  status=$?
  [ "$status" -eq 2 ]
fi
if [ "$(uname -s)" = Darwin ]; then
  report="$(bash "$script")"
  printf '%s\n' "$report" | grep -q 'Report complete'
  printf '%s\n' "$report" | grep -q '=== Storage ==='
fi
printf '%s\n' 'Smoke checks passed.'
