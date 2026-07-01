# SRIB-010 — Home Control Dock (layout, theme, accessibility)

**Concern:** design
**Skill:** `srib-design`
**Status:** Open
**Parent:** Feature: Home Control Dock
**Sub-tickets:** SRIB-010 (design), SRIB-011 (integration)

---

## Goal

Build the bottom control dock UI: one row per device with an icon, a readable name, and an on/off
toggle, laid out with the app theme (palette + typography), meeting touch-target and screen-reader
accessibility requirements. This ticket owns the *look and structure*; wiring the toggles to real
device state is SRIB-011.

## Context

First real UI in the project. Introduces the shared theme `ui/srib_theme.tres` and the dock scene
`ui/control_dock.tscn`, layered over the 3D `home_view` as a `CanvasLayer`. Establishes the design
tokens (colors, fonts, spacing, minimum touch size) the rest of the app will reuse.

## Scope

- Create `ui/srib_theme.tres`: color palette (dark home-automation theme matching `icon.svg`),
  base font sizes, button styles, minimum control sizes.
- Create `ui/control_dock.tscn`: a `PanelContainer` docked to the bottom, a `VBoxContainer` of
  device rows; each row = icon + `Label` (name) + `CheckButton`/toggle.
- Create `ui/device_row.tscn` (reusable row) with exported `device_name`, `device_id`, `icon`.
- Accessibility: every interactive control sets an accessible name/description; min touch target
  ≥ 48dp; sufficient contrast.

**Out of scope:** connecting toggles to `DeviceState` and reflecting live state (SRIB-011);
3D scene shaders.

## Technical Approach

1. Theme tokens in `srib_theme.tres` — define `Button`, `Label`, `PanelContainer` styles so rows
   are consistent; text color, panel bg, accent from the app palette.
2. `device_row.tscn`: `HBoxContainer` with `TextureRect` (icon) + `Label` + `CheckButton`.
   `custom_minimum_size.y = 48` (dp) for touch. Expose `@export var device_id`, `device_name`.
3. Set `TooltipText` and the control's accessible name (`set_accessibility_name` / equivalent) so
   TalkBack reads "{device name}, toggle, {on|off}".
4. `control_dock.tscn` on a `CanvasLayer` so it floats over the 3D viewport; anchor bottom-wide.
5. Emit a plain `toggled(device_id, pressed)` signal from each row for SRIB-011 to consume — the
   dock does not know about `DeviceState` yet.

## Acceptance Criteria

- [ ] Dock shows one row per device with an icon, a name, and an on/off toggle.
- [ ] Dock uses the app theme palette and typography consistently (`srib_theme.tres`).
- [ ] Every control exposes a TalkBack-readable accessible name.
- [ ] Touch targets are at least 48dp.
- [ ] Rows emit a `toggled(device_id, pressed)` signal (no `DeviceState` reference yet).
- [ ] Tested in editor (dock renders correctly over the 3D scene, no layout errors).

## Skill Execution

```
srib-design SRIB-010
```

Runs in **parallel** with the 3D-scene features. SRIB-011 wires it after this is merged.
