#!/usr/bin/env bash
#
# ONE_STEP_LINUX_READY.sh
# -----------------------
# Run this once, right after cloning the repo on Linux, and you'll be ready to
# use the SRIB skills. It:
#   1. installs the tooling (python3 + openpyxl for .xlsx backlogs, xvfb for
#      headless GPU rendering),
#   2. makes sure a Godot 4.6.x binary is available (auto-downloads the official
#      Linux build if you don't have one),
#   3. checks the six SRIB skills are installed for Claude Code,
#   4. proves the bundled demo project compiles + runs (headless import + smoke
#      test) and that the srib-identify parser reads the bundled backlog,
#   5. prints exactly what to run next.
#
# Safe to re-run (idempotent). Nothing here is destructive.
#
#   chmod +x ONE_STEP_LINUX_READY.sh
#   ./ONE_STEP_LINUX_READY.sh
#
# Overrides:
#   GODOT=/path/to/godot        use an existing binary instead of searching/downloading
#   GODOT_VERSION=4.6.2         which Godot to fetch if none is found (default 4.6.2)
#   GODOT_URL=https://...zip    exact download URL (skips the guessed one)
#   SKIP_GODOT_DOWNLOAD=1       never auto-download; just report if Godot is missing

set -uo pipefail

# ---------- pretty logging -------------------------------------------------
if [ -t 1 ] && command -v tput >/dev/null 2>&1 && [ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]; then
	C_B="$(tput bold)"; C_G="$(tput setaf 2)"; C_Y="$(tput setaf 3)"; C_R="$(tput setaf 1)"; C_C="$(tput setaf 6)"; C_0="$(tput sgr0)"
else
	C_B=""; C_G=""; C_Y=""; C_R=""; C_C=""; C_0=""
fi
step() { printf '\n%s==> %s%s\n' "$C_B$C_C" "$*" "$C_0"; }
ok()   { printf '  %s✔%s %s\n' "$C_G" "$C_0" "$*"; }
warn() { printf '  %s!%s %s\n' "$C_Y" "$C_0" "$*"; }
err()  { printf '  %sx%s %s\n' "$C_R" "$C_0" "$*"; }

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT" || { echo "Cannot cd to repo root $REPO_ROOT"; exit 1; }

GODOT_VERSION="${GODOT_VERSION:-4.6.2}"
FAILED=0
GODOT_BIN=""

# ---------- helpers --------------------------------------------------------
have() { command -v "$1" >/dev/null 2>&1; }

detect_pm() {
	for pm in apt-get dnf pacman zypper; do have "$pm" && { echo "$pm"; return; }; done
	echo ""
}
PM="$(detect_pm)"

# Install distro packages best-effort. Uses sudo if not root. Never aborts.
pkg_install() {
	local pkgs="$*"
	[ -z "$PM" ] && { warn "No supported package manager; please install manually: $pkgs"; return 1; }
	local SUDO=""
	[ "$(id -u)" -ne 0 ] && SUDO="sudo"
	case "$PM" in
		apt-get) $SUDO apt-get update -qq && $SUDO apt-get install -y $pkgs ;;
		dnf)     $SUDO dnf install -y $pkgs ;;
		pacman)  $SUDO pacman -Sy --noconfirm $pkgs ;;
		zypper)  $SUDO zypper install -y $pkgs ;;
	esac
}

# ---------- 0. platform ----------------------------------------------------
step "Checking platform"
OS="$(uname -s)"
ARCH="$(uname -m)"
if [ "$OS" != "Linux" ]; then
	warn "This script is tuned for Linux (you're on '$OS'). Continuing best-effort;"
	warn "package installs will be skipped and an existing Godot on PATH will be used."
else
	ok "Linux detected ($ARCH). Package manager: ${PM:-none found}"
fi

# ---------- 1. python + openpyxl (for .xlsx backlogs; CSV needs nothing) ----
step "Ensuring Python 3 + openpyxl (for .xlsx feature backlogs)"
if have python3; then
	ok "python3: $(python3 --version 2>&1)"
	if python3 -c 'import openpyxl' 2>/dev/null; then
		ok "openpyxl already installed"
	else
		warn "openpyxl missing — trying to install (only needed for .xlsx; CSV backlogs need nothing)"
		if have pip3 && pip3 install --user openpyxl >/dev/null 2>&1; then
			ok "openpyxl installed via pip (--user)"
		elif [ "$OS" = "Linux" ] && pkg_install python3-openpyxl >/dev/null 2>&1; then
			ok "openpyxl installed via $PM"
		else
			warn "Could not install openpyxl automatically. Use CSV backlogs, or: pip3 install --user openpyxl"
		fi
	fi
else
	warn "python3 not found. Needed only for .xlsx parsing; CSV backlogs work without it."
	[ "$OS" = "Linux" ] && pkg_install python3 >/dev/null 2>&1 && ok "installed python3"
fi

# ---------- 2. Godot 4.6.x --------------------------------------------------
step "Ensuring Godot ${GODOT_VERSION} (Forward+)"
find_godot() {
	if [ -n "${GODOT:-}" ]; then echo "$GODOT"; return 0; fi
	for c in godot4 godot Godot godot-4; do have "$c" && { command -v "$c"; return 0; }; done
	if have flatpak && flatpak info org.godotengine.Godot >/dev/null 2>&1; then
		echo "flatpak run org.godotengine.Godot"; return 0
	fi
	return 1
}

download_godot() {
	[ "${SKIP_GODOT_DOWNLOAD:-0}" = "1" ] && return 1
	[ "$OS" != "Linux" ] && return 1
	local garch
	case "$ARCH" in
		x86_64|amd64) garch="x86_64" ;;
		aarch64|arm64) garch="arm64" ;;
		*) warn "Unknown arch '$ARCH' — cannot auto-download Godot."; return 1 ;;
	esac
	local asset="Godot_v${GODOT_VERSION}-stable_linux.${garch}.zip"
	local url="${GODOT_URL:-https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${asset}}"
	local dest="$HOME/.local/opt/godot"
	local bindir="$HOME/.local/bin"
	mkdir -p "$dest" "$bindir"
	warn "No Godot found — downloading ${asset}"
	warn "  from: $url"
	local tmp; tmp="$(mktemp -d)"
	local dl=""
	if have curl; then dl="curl -fL# -o $tmp/godot.zip $url";
	elif have wget; then dl="wget -q --show-progress -O $tmp/godot.zip $url"; fi
	if [ -z "$dl" ]; then err "Neither curl nor wget is available to download Godot."; rm -rf "$tmp"; return 1; fi
	if ! $dl; then
		err "Download failed. Grab Godot ${GODOT_VERSION} manually from https://godotengine.org/download/linux/"
		err "then re-run with: GODOT=/path/to/godot ./ONE_STEP_LINUX_READY.sh"
		rm -rf "$tmp"; return 1
	fi
	if ! have unzip; then pkg_install unzip >/dev/null 2>&1 || { err "unzip needed to extract Godot."; rm -rf "$tmp"; return 1; }; fi
	unzip -oq "$tmp/godot.zip" -d "$dest"
	rm -rf "$tmp"
	local exe; exe="$(find "$dest" -maxdepth 1 -type f -name 'Godot_v*' | head -1)"
	[ -z "$exe" ] && { err "Extracted archive but couldn't find the Godot executable."; return 1; }
	chmod +x "$exe"
	ln -sf "$exe" "$bindir/godot"
	echo "$bindir/godot"
	case ":$PATH:" in *":$bindir:"*) : ;; *) warn "Add $bindir to your PATH: export PATH=\"$bindir:\$PATH\"";; esac
	return 0
}

GODOT_BIN="$(find_godot || true)"
if [ -n "$GODOT_BIN" ]; then
	VER="$($GODOT_BIN --version 2>/dev/null | head -1)"
	ok "Godot found: $GODOT_BIN ($VER)"
	case "$VER" in 4.6*) : ;; *) warn "This project targets Godot 4.6.x; you have $VER — it may still open." ;; esac
else
	GODOT_BIN="$(download_godot || true)"
	if [ -n "$GODOT_BIN" ]; then
		ok "Godot installed: $GODOT_BIN ($($GODOT_BIN --version 2>/dev/null | head -1))"
	else
		warn "Godot is not set up. Verification below will be skipped."
		warn "Install Godot 4.6.x, then run ./tools/verify.sh"
	fi
fi
export GODOT="${GODOT_BIN:-}"

# ---------- 3. xvfb (optional — headless GPU screenshots) ------------------
step "Ensuring a way to render on a headless box (optional)"
if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
	ok "A display is present — screenshots run directly."
elif have xvfb-run; then
	ok "xvfb-run available — headless screenshots will work (./tools/screenshot.sh)."
elif [ "$OS" = "Linux" ]; then
	warn "No display and no xvfb-run. Installing xvfb (only needed for screenshots)..."
	if pkg_install xvfb >/dev/null 2>&1; then ok "xvfb installed"; else warn "Could not install xvfb; skip screenshots or install it later."; fi
else
	warn "No display; screenshots need a desktop or xvfb (Linux)."
fi

# ---------- 4. skills present for Claude Code ------------------------------
step "Checking the six SRIB skills are installed for Claude Code"
SKILLS_DIR="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
missing=""
for s in srib-identify srib-triage srib-view srib-model srib-design srib-integration; do
	[ -d "$SKILLS_DIR/$s" ] || missing="$missing $s"
done
if [ -z "$missing" ]; then
	ok "All six SRIB skills found in $SKILLS_DIR"
else
	warn "Not found in $SKILLS_DIR:$missing"
	warn "The skills execute *inside Claude Code*, not from this script. Make sure they're"
	warn "installed in your Claude Code skills directory before running the chain."
fi

# ---------- 5a. srib-identify parser sanity check --------------------------
step "Testing the srib-identify parser on the bundled backlog"
PARSER="$SKILLS_DIR/srib-identify/scripts/parse_excel.py"
BACKLOG="backlog/srib_feature_backlog.xlsx"
if [ -f "$PARSER" ] && have python3 && [ -f "$BACKLOG" ]; then
	if python3 "$PARSER" "$BACKLOG" >/tmp/srib_parse.$$ 2>/dev/null; then
		n="$(grep -c '"feature_name"' /tmp/srib_parse.$$ 2>/dev/null || echo 0)"
		ok "Parser read the backlog: $n features detected"
	else
		warn "Parser could not read the .xlsx (openpyxl?). The skill also has a CSV fallback."
	fi
	rm -f /tmp/srib_parse.$$
else
	warn "Skipping parser check (skill parser, python3, or backlog not available)."
fi

# ---------- 5b. prove the demo project compiles + runs ---------------------
step "Verifying the demo project (headless import + smoke test)"
chmod +x tools/*.sh 2>/dev/null || true
if [ -n "$GODOT_BIN" ]; then
	if GODOT="$GODOT_BIN" bash tools/verify.sh; then
		ok "Project verified: import clean, smoke test PASS."
	else
		err "Verification failed — see the output above."
		FAILED=1
	fi
else
	warn "Skipped (no Godot). After installing Godot: ./tools/verify.sh"
fi

# ---------- done -----------------------------------------------------------
printf '\n%s────────────────────────────────────────────────────────────%s\n' "$C_B" "$C_0"
if [ "$FAILED" -eq 0 ]; then
	printf '%s%s  You are ready to use the SRIB skills on Linux.%s\n' "$C_B" "$C_G" "$C_0"
else
	printf '%s%s  Setup finished with warnings — check the ✘ lines above.%s\n' "$C_B" "$C_Y" "$C_0"
fi
printf '%s────────────────────────────────────────────────────────────%s\n\n' "$C_B" "$C_0"

cat <<EOF
Next steps (the skills run *inside Claude Code*, from this directory):

  1. Open Claude Code here:            cd "$REPO_ROOT" && claude
  2. Intake a backlog:                 srib-identify backlog/srib_feature_backlog.xlsx
  3. Read the generated plan:          issues/EXECUTION_PLAN.md
  4. Implement, ticket by ticket:      srib-view / srib-model / srib-design / srib-integration SRIB-NNN
  5. Route ad-hoc ideas:               srib-triage "your idea 1; your idea 2"

Try it live:
  • Run the demo app:      ${GODOT_BIN:-godot} --path . scenes/home_view.tscn
  • Re-verify anytime:     ./tools/verify.sh
  • Re-render the shot:    ./tools/screenshot.sh

Learn / build your own:
  • docs/BUILDING_ON_LINUX.md   full Linux guide (start your own project)
  • docs/WALKTHROUGH.md         rebuild this demo from the spreadsheet
  • DEMO_LOG.md                 which skill produced which file
EOF
exit "$FAILED"
