# Walkthrough — reproduce the whole chain

This is how to regenerate the project from the spreadsheet using the SRIB skills.
Each step is a Claude Code skill invocation; the skill reads its input and writes
its output into this repo.

> Prereq: the SRIB skills installed (`srib-identify`, `srib-triage`, `srib-view`,
> `srib-model`, `srib-design`, `srib-integration`) and Godot 4.6.2 for testing.

---

## 0. Start state

All you strictly need to begin is:

```
project.godot                       # minimal Godot 4.6 project
backlog/srib_feature_backlog.xlsx   # the requirement
```

Everything under `issues/`, `generated_shaders/`, `materials/`, `scripts/`, `ui/`,
`scenes/` in this repo is *output* — delete it and the steps below regenerate it.

## 1. Intake — `srib-identify`

```
srib-identify backlog/srib_feature_backlog.xlsx
```

Parses the spreadsheet, classifies each feature (view / model / integration /
design), splits mixed-concern features into per-concern sub-tickets, and writes
`issues/SRIB-001.md … SRIB-011.md` plus `issues/EXECUTION_PLAN.md`.

Read `issues/EXECUTION_PLAN.md` — it tells you the wave order below.

## 2. Wave 1 — foundation (parallel)

```
srib-view  SRIB-001      # device state shader: on/off warm glow
srib-model SRIB-002      # eased on/off transition value
```

These touch different files, so they run in parallel (separate chats in real use).

## 3. Wave 2 — extend shader + model + build the dock

```
srib-view   SRIB-005     # add pulse uniform     (AFTER 001 — same shader file)
srib-view   SRIB-006     # add alert uniform     (AFTER 005 — same shader file)
srib-model  SRIB-004     # breathing curve       (parallel with view)
srib-model  SRIB-007     # alert curve           (parallel with view)
srib-design SRIB-010     # theme + control dock  (fully independent)
```

Note the **serialization** within a track: the three view tickets edit one shader
file and must go in order; the three model tickets extend one script.

## 4. Wave 3 — integration

```
srib-integration SRIB-003    # SmartThings → DeviceState → model → shader (on/off)
srib-integration SRIB-008    # leak sensor state → red alert
srib-integration SRIB-011    # dock toggles ↔ DeviceState (two-way, loop-safe)
```

This is where the autoload, the per-device controller, the desktop simulator, and
`scenes/home_view.tscn` come together.

## 5. Wave 4 — accessibility polish

```
srib-design SRIB-009     # TalkBack leak announcement (AFTER 008 defines leak_alert)
```

## 6. Verify

Cross-platform helper scripts (Linux + macOS) do the first two for you:

```bash
./tools/verify.sh        # headless import + smoke test  → SMOKE RESULT: PASS (5 checks)
./tools/screenshot.sh    # real GPU render → docs/home_view_preview.png (uses xvfb on headless Linux)
```

Or run the raw commands:

```bash
# import + parse check (no GPU/display needed)
godot --headless --path . --editor --quit

# pipeline smoke test
godot --headless --path . res://tests/smoke.tscn

# real render (shader compiles on GPU) — driver is per-OS:
#   Linux desktop: vulkan (default) or opengl3   |   macOS: metal
godot --path . --rendering-driver vulkan res://tests/capture.tscn

# or just play it
godot --path . scenes/home_view.tscn
```

> Linux/Windows note: use `--rendering-driver vulkan` (or `opengl3` on older GPUs);
> `metal` is macOS-only. See [BUILDING_ON_LINUX.md](BUILDING_ON_LINUX.md) for headless/CI rendering.

---

## Bonus — `srib-triage`

For loose ideas that didn't come from the spreadsheet, route them first:

```
srib-triage "1) DoF blur behind the dock; 2) rotate the AC orb while cooling;
             3) pipe the thermostat setpoint in; 4) bigger tap targets + high-contrast mode"
```

See `docs/TRIAGE_EXAMPLE.md` for the resulting routing table.
