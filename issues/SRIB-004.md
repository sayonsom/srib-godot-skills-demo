# SRIB-004 — Breathing Pulse for Active Devices (curve)

**Concern:** model
**Skill:** `srib-model`
**Status:** Open
**Parent:** Feature: Breathing Pulse for Active Devices
**Sub-tickets:** SRIB-004 (model), SRIB-005 (view)

---

## Goal

Compute a smooth, looping 0→1 `pulse_phase` value while a device is in its "active" working
state (AC cooling, vacuum running), and stop cleanly when it goes idle. The value is a gentle
breathing sine — configurable rate — that the shader (SRIB-005) turns into a glow oscillation.

## Context

Extends `scripts/model/device_visual_model.gd` (created in SRIB-002). Adds an active/idle notion
on top of on/off. The pulse must be frame-rate independent and must not run its `_process` when
the device is idle (mobile battery). Integration reuses the SRIB-003 controller to forward the
new `pulse_phase` key onto the shader.

## Scope

- Add `set_active(active: bool)` to `device_visual_model.gd`.
- Drive `pulse_phase` in `_process(delta)` only while active: `phase = 0.5 + 0.5*sin(t*TAU*rate)`.
- Extend the signal contract: `visual_params_changed` params gains key
  `pulse_phase` (float 0..1). Emits every frame while active; emits a final 0.0 on going idle.
- `@export var pulse_rate_hz: float = 0.4` (configurable without touching the shader).
- Call `set_process(false)` when idle.

**Out of scope:** the shader uniform + mixing (SRIB-005); mapping device state → active (handled
by the existing SRIB-003 integration path, extended trivially).

## Technical Approach

1. Accumulate `_pulse_t += delta` in `_process`; `pulse_phase = 0.5 + 0.5*sin(_pulse_t*TAU*pulse_rate_hz)`.
2. On `set_active(true)`: `set_process(true)`; on `set_active(false)`: `set_process(false)` and
   emit one final frame with `pulse_phase = 0.0` so the view relaxes to baseline.
3. Never use `Time.get_ticks_msec()` — accumulate `delta` (frame-rate independent).
4. Keep on/off `emissive_value` and `pulse_phase` independent in the params dict so the view can
   combine them.

## Acceptance Criteria

- [ ] Active devices produce a `pulse_phase` oscillating smoothly between ~0 and ~1.
- [ ] The pulse loops continuously while active and stops (emits 0.0, halts `_process`) when idle.
- [ ] Pulse rate is configurable via `@export` without editing shader code.
- [ ] Animation is frame-rate independent (delta-driven).
- [ ] Signals emit with documented keys/types.
- [ ] No references to visual nodes.
- [ ] Tested in editor (Output shows a smooth oscillation while active, flat when idle).

## Skill Execution

```
srib-model SRIB-004
```

Runs in **parallel** with SRIB-005. Both extend the SRIB-001/002 foundation, so sequence after
that feature is merged.
