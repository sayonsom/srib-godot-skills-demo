# SRIB-011 — Home Control Dock (wire toggles → device state)

**Concern:** integration
**Skill:** `srib-integration`
**Status:** Open
**Parent:** Feature: Home Control Dock
**Sub-tickets:** SRIB-010 (design), SRIB-011 (integration)

---

## Goal

Make the control dock live: toggling a device row calls into `DeviceState`, which drives the 3D
lamp shader (via the SRIB-003 pipeline), and incoming `DeviceState` updates reflect back into the
dock toggles so the UI and the 3D view never disagree. Selecting a device keeps dock and scene in
sync.

## Context

Integration layer of the Home Control Dock feature. Binds the design-owned dock (SRIB-010) to the
`DeviceState` autoload (SRIB-003). Two-way: user toggle → `DeviceState.set_power`; and
`DeviceState.device_updated` → update the matching row's toggle without re-emitting (avoid signal
loops).

## Scope

- Create `scripts/integration/control_dock.gd` bound to `ui/control_dock.tscn`.
- Populate rows from the `DeviceState` device registry at `_ready()`.
- Connect each row's `toggled(device_id, pressed)` → `DeviceState.set_power(device_id, pressed)`.
- Connect `DeviceState.device_updated` → set the matching row's toggle state with a guard flag so
  the programmatic update does not re-trigger `toggled`.
- Add the dock `CanvasLayer` to `scenes/home_view.tscn`.

**Out of scope:** dock visuals/theme/accessibility (SRIB-010); shader/model internals.

## Technical Approach

1. `_ready()`: read `DeviceState.list_devices()`; instance a `device_row.tscn` per device.
2. Row `toggled(id, pressed)` → `DeviceState.set_power(id, pressed)` → existing SRIB-003 pipeline
   glows the lamp.
3. `DeviceState.device_updated(id, state)` → find row by id → set toggle with
   `set_pressed_no_signal(state.power)` (breaks the echo loop).
4. Guard against circular updates (dock → state → dock) per the integration pitfalls.
5. Compose into `home_view.tscn` so the running app shows dock + 3D view together.

## Acceptance Criteria

- [ ] Toggling a dock row turns the matching 3D lamp on/off (through `DeviceState`).
- [ ] A `DeviceState` change from the simulator updates the dock toggle (no echo/loop).
- [ ] No circular signal storms (guarded with `set_pressed_no_signal` / a re-entrancy flag).
- [ ] Signals connect without errors; no orphaned connections.
- [ ] Dock appears over the 3D scene in `home_view.tscn` at runtime.
- [ ] Tested in Godot editor (Play Scene, F5) — dock and 3D view stay in sync.

## Skill Execution

```
srib-integration SRIB-011
```

Run **after** SRIB-010 (design) and SRIB-003 (the `DeviceState` pipeline).
