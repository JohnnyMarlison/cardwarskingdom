#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/journey-save-check.XXXXXX")"
trap 'rm -rf "$SCRATCH"' EXIT
SAVE_PATH="$SCRATCH/checkpoint4.cfg"

for stage in write resume verify corrupt; do
  "$GODOT_BIN" --headless --path "$ROOT/godot" \
    --script res://journey_save_process_check.gd -- "$stage" "$SAVE_PATH"
done
