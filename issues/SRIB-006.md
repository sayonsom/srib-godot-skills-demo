# SRIB-006 — Water Leak Alert Highlight (shader)

**Concern:** view
**Skill:** `srib-view`
**Status:** Open
**Parent:** Feature: Water Leak Alert Highlight
**Sub-tickets:** SRIB-006 (view), SRIB-007 (model), SRIB-008 (integration), SRIB-009 (design)

---

## Goal

Add an alert channel to the device state shader: an `alert_phase` uniform (0..1) drives an
urgent red flash that overrides the normal warm glow, so a leaking fixture reads unmistakably as
an emergency. The shader renders the flash intensity it is given; timing lives in the model.

## Context

Third and final extension of `generated_shaders/tier2_device_state.gdshader` (SRIB-001 then
SRIB-005 then this). Same-file conflict → run **after** SRIB-001 and SRIB-005.

## Scope

- Add uniforms `alert_phase : hint_range(0,1) = 0.0` and
  `alert_color : source_color = vec4(1.0, 0.15, 0.1, 1.0)`.
- When `alert_phase > 0`, override ALBEDO/EMISSION toward `alert_color` proportional to phase.
- Update `materials/device_state_material.tres` with new defaults.

**Out of scope:** the alert timing curve (SRIB-007), leak-state wiring (SRIB-008), TalkBack
announcement (SRIB-009).

## Technical Approach

1. Compute the normal color (SRIB-001) and pulse (SRIB-005) first.
2. `ALBEDO = mix(ALBEDO, alert_color.rgb, alert_phase);`
3. `EMISSION = mix(EMISSION, alert_color.rgb * 3.0, alert_phase);` — alert glows hard even if the
   device power is OFF (a leak must be visible regardless of the fixture's power state).
4. Mobile-safe: single `mix`, no branches.
5. `.tres` defaults: `alert_phase = 0.0`, red `alert_color`.

## Acceptance Criteria

- [ ] With `alert_phase` animating high, the fixture flashes red.
- [ ] Alert is visible even when `emissive_value = 0` (device off).
- [ ] `alert_phase = 0` fully restores the SRIB-001/005 appearance (no regression).
- [ ] Shader compiles; runs on the mobile renderer.
- [ ] `.tres` updated with the new uniforms.
- [ ] No collisions with SRIB-001 / SRIB-005 uniforms.

## Skill Execution

```
srib-view SRIB-006
```

Run **after** SRIB-001 and SRIB-005 (same shader file).
