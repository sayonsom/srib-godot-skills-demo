# SRIB-001 — Smart Light Warm Glow (shader)

**Concern:** view
**Skill:** `srib-view`
**Status:** Open
**Parent:** Feature: Smart Light Warm Glow
**Sub-tickets:** SRIB-001 (view), SRIB-002 (model), SRIB-003 (integration)

---

## Goal

Give every SmartThings-backed device mesh a Tier-2 state shader whose emissive output is
driven by a single `emissive_value` uniform (0 = off/dim, 1 = full warm glow). When the value
is high the lamp mesh reads as a warm, lit bulb; when it is low it reads as dim and unlit. The
shader does not decide *when* to glow — it only renders the value handed to it.

## Context

This is the visual foundation for the whole SmartThings home view. Devices in the 3D scene
(`scenes/device.tscn`) each carry a `MeshInstance3D` whose surface material is
`materials/device_state_material.tres`, wrapping `generated_shaders/tier2_device_state.gdshader`.
The eased 0→1 transition value comes from the model layer (SRIB-002) and is pushed onto the
shader by the integration layer (SRIB-003). This ticket only owns the shader + material.

## Scope

- Create `generated_shaders/tier2_device_state.gdshader` (`shader_type spatial`).
- Uniforms this ticket introduces:
  - `on_color : source_color` (warm white default) and `off_color : source_color` (dim grey).
  - `emissive_value : hint_range(0,1)` — the eased on/off value from the model.
  - `emissive_gain : hint_range(0,5)` — how bright the glow gets at value 1.
- Create `materials/device_state_material.tres` referencing the shader with sane defaults.

**Out of scope:** the pulse uniform (SRIB-005), the alert uniform (SRIB-006), the easing math
(SRIB-002), and any `set_shader_parameter` calls (SRIB-003).

## Technical Approach

1. Tier 2 (device-state overlay) spatial shader. `render_mode` mobile-safe:
   `blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx`.
2. `ALBEDO = mix(off_color.rgb, on_color.rgb, emissive_value);`
3. `EMISSION = on_color.rgb * emissive_value * emissive_gain;`
4. Keep floats at `mediump` where safe; no `discard`; no dynamic loops (mobile GPU rules).
5. Author `device_state_material.tres` with `emissive_value = 0.0`, `emissive_gain ≈ 2.0`,
   warm `on_color` (≈ `Color(1.0, 0.86, 0.62)`), dim `off_color` (≈ `Color(0.18,0.18,0.2)`).

## Acceptance Criteria

- [ ] Lamp emits a warm glow when `emissive_value` is 1.
- [ ] Lamp appears dim and unlit when `emissive_value` is 0.
- [ ] The on/off transition takes about 0.4s and eases smoothly *(rendered here; timed by SRIB-002)*.
- [ ] Runs on the Android mobile renderer with no shader compile errors.
- [ ] Shader compiles without errors (Output panel clean).
- [ ] No new uniforms shadow existing ones.
- [ ] `device_state_material.tres` updated with the new uniform defaults.
- [ ] Tested in Godot editor (Play Scene, no errors in Output panel).

## Skill Execution

```
srib-view SRIB-001
```

Run first — SRIB-005 and SRIB-006 extend the same shader file and must run **after** this.
