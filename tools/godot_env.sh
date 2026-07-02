#!/usr/bin/env bash
# Shared helper: locate a Godot 4.6 binary and the project root.
# Sourced by verify.sh and screenshot.sh. Works on Linux and macOS.
#
# Override the binary with:  GODOT=/path/to/godot ./tools/verify.sh

# Project root = parent of this tools/ dir.
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

find_godot() {
	if [ -n "${GODOT:-}" ]; then
		echo "$GODOT"; return 0
	fi
	# Common command names across distros / installs.
	for c in godot4 godot Godot godot-4 org.godotengine.Godot; do
		if command -v "$c" >/dev/null 2>&1; then echo "$c"; return 0; fi
	done
	# Flatpak fallback.
	if command -v flatpak >/dev/null 2>&1 && flatpak info org.godotengine.Godot >/dev/null 2>&1; then
		echo "flatpak run org.godotengine.Godot"; return 0
	fi
	return 1
}

GODOT_BIN="$(find_godot || true)"
if [ -z "$GODOT_BIN" ]; then
	echo "ERROR: Godot not found on PATH." >&2
	echo "  Install Godot 4.6.x, or point to it explicitly:" >&2
	echo "    GODOT=/opt/godot/godot ./tools/verify.sh" >&2
	exit 127
fi
