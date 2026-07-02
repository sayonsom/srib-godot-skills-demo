# DEMO_LOG — file-by-file provenance

This log maps **every artifact in the repo to the skill that produced it** and the
ticket(s) it satisfies, in the order the pipeline ran. It is the audit trail behind
the claim "these skills work."

The project was built by invoking the SRIB skills in sequence against a single
Excel backlog, on Godot **4.6.2.stable**, Forward+ (Metal on macOS; the same
project verifies on Linux with Vulkan — see `docs/BUILDING_ON_LINUX.md`).

---

## Step 0 — the input (hand-authored, not a skill)

| File | What it is |
|---|---|
| `backlog/srib_feature_backlog.xlsx` | 4-feature product backlog (cols: Feature Name, Desired Outcome, Acceptance Criteria, Priority, Requested By). Flagship item is a **shader** feature. |
| `project.godot` (initial) | Minimal Godot 4.6 project so the skills can find the project root and `issues/`. |

---

## Step 1 — `srib-identify` (intake / planning)

Ran the skill's bundled parser on the xlsx, classified each feature, split
mixed-concern features into one sub-ticket per concern, and wrote:

| Produced | Ticket(s) | Concern → skill |
|---|---|---|
| `issues/SRIB-001.md` | Smart Light Warm Glow — shader | view → `srib-view` |
| `issues/SRIB-002.md` | Smart Light Warm Glow — on/off easing | model → `srib-model` |
| `issues/SRIB-003.md` | Smart Light Warm Glow — wire state→shader | integration → `srib-integration` |
| `issues/SRIB-004.md` | Breathing Pulse — curve | model → `srib-model` |
| `issues/SRIB-005.md` | Breathing Pulse — shader uniform | view → `srib-view` |
| `issues/SRIB-006.md` | Leak Alert — shader | view → `srib-view` |
| `issues/SRIB-007.md` | Leak Alert — curve | model → `srib-model` |
| `issues/SRIB-008.md` | Leak Alert — wire leak→alert | integration → `srib-integration` |
| `issues/SRIB-009.md` | Leak Alert — TalkBack announcement | design → `srib-design` |
| `issues/SRIB-010.md` | Home Control Dock — UI/theme/a11y | design → `srib-design` |
| `issues/SRIB-011.md` | Home Control Dock — wire toggles→state | integration → `srib-integration` |
| `issues/EXECUTION_PLAN.md` | classification table + 4-wave execution sequence + conflict notes | — |

**4 features → 11 concern-separated tickets.**

---

## Step 2 — `srib-view` (rendering)  ·  tickets SRIB-001, 005, 006

One Tier-2 shader satisfies all three view tickets (they share the file and were
serialized per the plan's conflict note):

| Produced | Satisfies |
|---|---|
| `generated_shaders/tier2_device_state.gdshader` | SRIB-001 (`emissive_value`/`on_color`/`off_color`/`emissive_gain`), SRIB-005 (`pulse_phase`/`pulse_gain`), SRIB-006 (`alert_phase`/`alert_color`) |
| `materials/device_state_material.tres` | ShaderMaterial with all uniform defaults |

Mobile-GPU rules honoured (mediump scalars, no `discard`, no dynamic loops, `mix`-only blending).

---

## Step 3 — `srib-model` (behaviour)  ·  tickets SRIB-002, 004, 007

One script (extends `Node`, zero visual references) satisfies all three model tickets:

| Produced | Satisfies |
|---|---|
| `scripts/model/device_visual_model.gd` | SRIB-002 (interruptible on/off `Tween` → `emissive_value`), SRIB-004 (delta-driven breathing `pulse_phase`, `set_process(false)` when idle), SRIB-007 (faster, sharpened `alert_phase`) |

Emits a single stable signal contract: `visual_params_changed(params)` with keys
`emissive_value`, `pulse_phase`, `alert_phase`.

---

## Step 4 — `srib-design` (human-facing)  ·  tickets SRIB-010, 009

| Produced | Satisfies |
|---|---|
| `ui/srib_theme.tres` | SRIB-010 — palette + typography + button/panel styleboxes |
| `ui/device_row.tscn` + `scripts/ui/device_row.gd` | SRIB-010 — accessible row (≥48 dp touch target, `set_accessibility_name`, `row_toggled` signal) |
| `ui/control_dock.tscn` (visual shell) | SRIB-010 — bottom dock, header, empty `%DeviceList` |
| `scripts/ui/accessibility_announcer.gd` | SRIB-009 — assertive/polite live-region + TTS leak announcements, graceful degrade |

---

## Step 5 — `srib-integration` (wiring)  ·  tickets SRIB-003, 008, 011

| Produced | Satisfies |
|---|---|
| `scripts/autoloads/device_state.gd` | SRIB-003 (autoload + `device_updated`), SRIB-008 (`water` field + `leak_alert` signal) |
| `scripts/integration/device_shader_controller.gd` | SRIB-003/008 — per-device model↔shader binding; also feeds each orb's `on_color` from its device accent |
| `scripts/integration/smartthings_sim.gd` | SRIB-003/008 — desktop stand-in for the Android SmartThings plugin (null-checked); scripted scenario |
| `scripts/integration/control_dock.gd` | SRIB-011 — two-way, loop-safe dock↔`DeviceState` binding (`set_pressed_no_signal` guard) |
| `scripts/integration/home_camera.gd` | scene composition — self-framing camera |
| `scenes/device.tscn` | SRIB-003 — device mesh + controller |
| `scenes/home_view.tscn` | SRIB-003/008/011 — full scene: camera, light, environment, 4 devices, sim, dock, announcer |
| `project.godot` `[autoload]` | SRIB-003 — registers `DeviceState` |
| `ui/control_dock.tscn` (script attached) | SRIB-011 — binds `control_dock.gd` onto the design-owned shell |

---

## Sixth skill — `srib-triage` (router)

Demonstrated separately on ad-hoc ideas (it routes; it does not implement):

| Produced | What it shows |
|---|---|
| `docs/TRIAGE_EXAMPLE.md` | classification + routing of 4 loose ideas, including splitting mixed-concern items |

---

## Verification artifacts (not skill output — the proof harness)

| File | Purpose |
|---|---|
| `tests/smoke.tscn` + `tests/smoke_test.gd` | headless assertion of the pipeline (state → signal → announce). **PASS (5 checks).** |
| `tests/capture.tscn` + `tests/capture.gd` | renders `docs/home_view_preview.png` on the real GPU |
| `docs/home_view_preview.png` | a real frame proving the shader compiles and the states render |

### Results
- Headless editor import: **0 errors**.
- Smoke test: **PASS (5/5)**, both leak announcements fired via the real accessibility API.
- GPU render: shader compiles, no errors; screenshot captured (`./tools/screenshot.sh`).
