# SRIB-008 — Water Leak Alert Highlight (wire leak state → alert)

**Concern:** integration
**Skill:** `srib-integration`
**Status:** Open
**Parent:** Feature: Water Leak Alert Highlight
**Sub-tickets:** SRIB-006 (view), SRIB-007 (model), SRIB-008 (integration), SRIB-009 (design)

---

## Goal

Route a SmartThings leak sensor's `water: detected|dry` state through `DeviceState` into the
per-device model's `set_alert(...)`, whose `alert_phase` is pushed onto the shader's `alert_phase`
uniform. A simulated leak makes the fixture flash red end-to-end.

## Context

Reuses the SRIB-003 data-flow (SmartThings → `DeviceState` → model → view). Extends
`scripts/integration/device_shader_controller.gd` to forward the `alert_phase` param and to map a
leak `device_updated` payload onto `model.set_alert(...)`. Extends `SmartThingsSim` to raise and
clear a leak so the demo shows the alert.

## Scope

- Extend `DeviceState` to carry a `water` field and emit it via `device_updated`.
- Extend `device_shader_controller.gd`: on `device_updated`, map `water == "detected"` →
  `model.set_alert(true)`, else `set_alert(false)`; forward `alert_phase` to the shader.
- Extend `smartthings_sim.gd` to trigger a timed leak on the sink/leak fixture and clear it.
- Fire an app-level signal (e.g. `DeviceState.leak_alert(id, active)`) that the design layer
  (SRIB-009) subscribes to for the TalkBack announcement — integration owns the signal, design
  owns the announcement.

**Out of scope:** the shader (SRIB-006), the curve (SRIB-007), the TalkBack copy/announce call
(SRIB-009).

## Technical Approach

1. `DeviceState.set_water(id, detected: bool)` updates state and emits both
   `device_updated(id, {"water": ...})` and `leak_alert(id, detected)`.
2. Controller handler forwards `params["alert_phase"]` →
   `set_shader_parameter("alert_phase", v)`; verify the uniform name matches SRIB-006 exactly.
3. `SmartThingsSim`: after N seconds, `DeviceState.set_water(leak_id, true)`; a few seconds later
   clear it — reviewer sees the flash begin and end.
4. Keep the alert path independent from power/pulse so a powered-off fixture still flashes.

## Acceptance Criteria

- [ ] A simulated leak makes the fixture flash red; clearing it stops the flash (end-to-end).
- [ ] A leaking fixture flashes even if its power is OFF.
- [ ] `DeviceState.leak_alert` fires on raise and clear (for SRIB-009 to consume).
- [ ] Signals connect without errors; no orphaned connections.
- [ ] `set_shader_parameter("alert_phase", ...)` matches the shader uniform name.
- [ ] Tested in Godot editor (Play Scene) — leak flash observed.

## Skill Execution

```
srib-integration SRIB-008
```

Run **after** SRIB-006 (view) and SRIB-007 (model). Builds on SRIB-003.
