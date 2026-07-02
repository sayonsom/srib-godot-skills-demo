#!/usr/bin/env bash
# Render a real frame of scenes/home_view.tscn to docs/home_view_preview.png.
# Needs a GPU renderer (not the headless dummy). Picks a driver per-OS and, on a
# Linux box with no display, wraps the run in xvfb-run so it works over SSH / CI.
#
#   ./tools/screenshot.sh                       # auto driver
#   GODOT_RENDER_DRIVER=opengl3 ./tools/screenshot.sh   # force a driver
set -euo pipefail
source "$(dirname "$0")/godot_env.sh"

OS="$(uname -s)"
DRIVER="${GODOT_RENDER_DRIVER:-}"
if [ -z "$DRIVER" ]; then
	case "$OS" in
		Darwin) DRIVER="metal" ;;   # macOS
		*)      DRIVER="vulkan" ;;  # Linux desktop (Forward+). Use opengl3 if Vulkan is unavailable.
	esac
fi

echo "Using Godot: $GODOT_BIN  |  driver: $DRIVER  |  OS: $OS"
RUN=($GODOT_BIN --path "$PROJECT_ROOT" --rendering-driver "$DRIVER" res://tests/capture.tscn)

# Linux headless (no X/Wayland): need a virtual framebuffer to get a GPU context.
if [ "$OS" != "Darwin" ] && [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
	if command -v xvfb-run >/dev/null 2>&1; then
		echo "No display detected; running under xvfb-run."
		xvfb-run -a "${RUN[@]}"
	else
		echo "WARNING: no display and no xvfb-run installed."
		echo "  Install it (Debian/Ubuntu: sudo apt install xvfb) or run on a desktop."
		echo "  Trying anyway with opengl3 (software rasteriser may still work)..."
		$GODOT_BIN --path "$PROJECT_ROOT" --rendering-driver opengl3 res://tests/capture.tscn
	fi
else
	"${RUN[@]}"
fi

echo "Saved: docs/home_view_preview.png"
