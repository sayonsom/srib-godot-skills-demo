#!/usr/bin/env bash
# Verify the project compiles and the pipeline behaves — no GPU/display needed.
# Runs a headless editor import (parses every script + scene) and the headless
# smoke test. Exits non-zero if either fails. Linux + macOS.
#
#   ./tools/verify.sh
#   GODOT=/opt/godot/godot ./tools/verify.sh
set -euo pipefail
source "$(dirname "$0")/godot_env.sh"

echo "Using Godot: $GODOT_BIN"
$GODOT_BIN --version 2>/dev/null | head -1 || true

echo "== 1/2 headless import (parse scripts + scenes) =="
$GODOT_BIN --headless --path "$PROJECT_ROOT" --editor --quit

echo "== 2/2 headless smoke test (state -> signals -> a11y announce) =="
# The smoke scene prints SMOKE RESULT and quits 0 (pass) / 1 (fail).
$GODOT_BIN --headless --path "$PROJECT_ROOT" res://tests/smoke.tscn

echo "== OK: import clean and smoke test passed =="
