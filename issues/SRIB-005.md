# SRIB-005 — Breathing Pulse for Active Devices (shader uniform)

**Concern:** view
**Skill:** `srib-view`
**Status:** Open
**Parent:** Feature: Breathing Pulse for Active Devices
**Sub-tickets:** SRIB-004 (model), SRIB-005 (view)

---

## Goal

Extend the device state shader so a `pulse_phase` uniform (0..1) modulates the glow, letting an
active device visibly breathe. The shader still receives its phase from the model (SRIB-004) —
it does not compute the sine itself.

## Context

Edits the shader created in SRIB-001 (`generated_shaders/tier2_device_state.gdshader`) and its
material `materials/device_state_material.tres`. Because it touches the same file as SRIB-001,
it must run **after** SRIB-001 (file conflict → sequence).

## Scope

- Add uniform `pulse_phase : hint_range(0,1) = 0.0` and `pulse_gain : hint_range(0,3) = 0.6`.
- Blend the pulse into the existing emissive so an ON device that is also active oscillates.
- Update `device_state_material.tres` with the new uniform defaults.

**Out of scope:** the breathing math (SRIB-004), and the alert channel (SRIB-006).

## Technical Approach

1. In `fragment()`, after computing the base emissive from SRIB-001, add a pulse term:
   `float pulse = pulse_phase * pulse_gain;`
2. `EMISSION += on_color.rgb * emissive_value * pulse;` — pulse only shows on lit devices.
3. Keep it mobile-safe (mediump, no branches on the pulse path).
4. Set `pulse_phase = 0.0`, `pulse_gain = 0.6` defaults in the `.tres`.

## Acceptance Criteria

- [ ] With `pulse_phase` animating, an ON device's glow visibly oscillates.
- [ ] `pulse_phase = 0` leaves the SRIB-001 look unchanged (no regression).
- [ ] The pulse does not brighten an OFF device (gated by `emissive_value`).
- [ ] Shader compiles without errors; runs on the mobile renderer.
- [ ] `device_state_material.tres` updated with new uniform defaults.
- [ ] No uniform name collisions with SRIB-001.

## Skill Execution

```
srib-view SRIB-005
```

Run **after** SRIB-001 (same shader file). Parallel with SRIB-004 (different files).
