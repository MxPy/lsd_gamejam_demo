#!/usr/bin/env bash
# Run every res://tests/test_*.gd suite headless, in a fresh Godot process.
# Exit code 0 only when all tests passed. Binary resolution: see scripts/godot.sh.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
exec bash scripts/godot.sh --headless --path . --script res://tests/run_headless.gd
