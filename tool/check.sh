#!/usr/bin/env bash
# The CI gate, runnable locally: format, analyze, test, 80% line coverage.
# Prints one line per step, and a step's output only when it fails.
set -euo pipefail
cd "$(dirname "$0")/.."

imports=test/coverage_imports_test.dart
log=$(mktemp)
trap 'rm -f "$log" "$imports"' EXIT
rm -f "$imports" coverage/lcov.info

run() {
  local name=$1
  shift
  if "$@" >"$log" 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name"
    cat "$log"
    exit 1
  fi
}

run 'pub get' flutter pub get --enforce-lockfile
run format dart format --output=none --set-exit-if-changed lib test test_integration tool
run analyze flutter analyze
run imports dart run tool/coverage_gate.dart --imports
run test flutter test --coverage --reporter=failures-only
dart run tool/coverage_gate.dart
