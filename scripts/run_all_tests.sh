#!/usr/bin/env bash
# Full Musamimuk test matrix: unit + widget (+ optional integration on a device).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> flutter pub get"
flutter pub get

echo "==> Unit + widget suite (flutter test)"
flutter test --reporter expanded

if [[ "${RUN_INTEGRATION:-0}" == "1" ]]; then
  echo "==> Integration suite (requires device/emulator)"
  flutter test integration_test --reporter expanded
else
  echo "==> Skipping integration_test (set RUN_INTEGRATION=1 to enable)"
fi

echo "==> All requested suites finished"
