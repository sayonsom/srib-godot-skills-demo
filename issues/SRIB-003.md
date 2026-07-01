# SRIB-003 — Smart Light Warm Glow (wire SmartThings state → shader)

**Concern:** integration
**Skill:** `srib-integration`
**Status:** Open
**Parent:** Feature: Smart Light Warm Glow
**Sub-tickets:** SRIB-001 (view), SRIB-002 (model), SRIB-003 (integration)

---

## Goal

Close the loop: a SmartThings light's on/off state flows through a `DeviceState` autoload into
the per-device model (SRIB-002), whose eased `emissive_value` is pushed onto the device shader
(SRIB-001). Toggling the device's power in the app changes what the 3D lamp looks like.

## Context

Integration layer of the Smart Light Warm Glow feature. Establishes the canonical SRIB data
flow (SmartThings → autoload → model → view) that every later feature reuses. Because the real
SmartThings REST bridge is an Android plugin unavailable on desktop, this ticket also adds a
desktop-safe `SmartThingsSim` source so the demo runs and reviews without a device.

## Scope

- Create autoload `scripts/autoloads/device_state.gd` (singleton `DeviceState`), registered in
  `project.godot` `[autoload]`. Holds a device dictionary; emits `device_updated(id, state)`.
- Create `scripts/integration/smartthings_sim.gd` — desktop stand-in that periodically flips
  device states and calls into `DeviceState` (null-checks the real Android plugin first).
- Create `scripts/integration/device_shader_controller.gd` attached to each device
  `MeshInstance3D`: instances a `DeviceVisualModel`, connects its `visual_params_changed` to a
  handler that calls `set_shader_parameter("emissive_value", v)` on the device material.
- Compose `scenes/device.tscn` (MeshInstance3D + controller) and `scenes/home_view.tscn`.

**Out of scope:** breathing wiring (implied by SRIB-004/005), leak wiring (SRIB-008), dock
wiring (SRIB-011). This ticket only proves the on/off path end to end.

## Technical Approach

1. `DeviceState` (autoload): `var _devices := {}`; `set_power(id, on)` updates state and emits
   `device_updated(id, {"power": on})`.
2. `DeviceShaderController._ready()`: grab the surface material override (or duplicate the shared
   `.tres` so per-device params are independent), create a `DeviceVisualModel` child, connect
   `DeviceState.device_updated` → filter by this device's id → `model.set_power(...)`.
3. Model `visual_params_changed(params)` → `material.set_shader_parameter("emissive_value",
   params["emissive_value"])`. Verify the uniform name matches the shader exactly.
4. `SmartThingsSim` toggles a couple of devices on a `Timer` so the reviewer sees glow fade in/out.
5. Guard the real bridge: `Engine.get_singleton("SmartThingsPlugin")` is null on desktop — fall
   back to `SmartThingsSim`.

## Acceptance Criteria

- [ ] Setting a device ON makes its lamp glow warm; OFF makes it dim (end-to-end).
- [ ] Signals connect without errors in `_ready()`.
- [ ] Per-device shader params are independent (toggling one device does not change another).
- [ ] `project.godot` `[autoload]` has a single clean `DeviceState` entry.
- [ ] Plugin path is null-checked; desktop falls back to `SmartThingsSim` without crashing.
- [ ] Tested in Godot editor (Play Scene, F5) — glow reacts to simulated state.

## Skill Execution

```
srib-integration SRIB-003
```

Run **after** SRIB-001 (view) and SRIB-002 (model) are merged.
