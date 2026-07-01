# SRIB-002 — Smart Light Warm Glow (on/off easing)

**Concern:** model
**Skill:** `srib-model`
**Status:** Open
**Parent:** Feature: Smart Light Warm Glow
**Sub-tickets:** SRIB-001 (view), SRIB-002 (model), SRIB-003 (integration)

---

## Goal

Produce the eased 0→1 value that the light shader consumes. When a device turns ON the value
tweens from its current level up to 1.0 over ~0.4s with a smooth ease; when it turns OFF it
tweens back to 0.0. The model holds no reference to any shader or mesh — it only computes the
number and announces it.

## Context

Model layer of the Smart Light Warm Glow feature. Lives in
`scripts/model/device_visual_model.gd` (extends `Node`). This same script will later grow the
breathing pulse (SRIB-004) and alert flash (SRIB-007); this ticket establishes the script, its
signal contract, and the on/off transition. The integration layer (SRIB-003) instances one of
these per device and forwards its params to the view.

## Scope

- Create `scripts/model/device_visual_model.gd` extending `Node`.
- Public API: `set_power(on: bool)` starts/kills a `Tween` on an internal `emissive_value`.
- Signal contract (documented at top of file):
  `signal visual_params_changed(params: Dictionary)` with key `emissive_value` (float 0..1).
- `@export` tunables: `transition_time` (default 0.4), ease/trans selection.

**Out of scope:** breathing (SRIB-004), alert (SRIB-007), and any shader/mesh access (SRIB-003).

## Technical Approach

1. Interruptible `Tween` pattern: kill any live tween before starting a new one.
2. `create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)` → smooth UI slide feel.
3. Tween a member `var _emissive: float` toward target (1.0 on, 0.0 off) over `transition_time`.
4. On every tween step emit `visual_params_changed({ "emissive_value": _emissive })`
   (use `tween_method` so each interpolated value is published, not just the endpoints).
5. Frame-rate independence is inherent to `Tween` (time-based, not tick-based).

## Acceptance Criteria

- [ ] Lamp value rises to 1.0 on power ON and falls to 0.0 on power OFF.
- [ ] The on/off transition takes about 0.4s and eases smoothly.
- [ ] Rapidly toggling power does not stack tweens (previous tween is killed).
- [ ] Signal emits with documented key/type (`emissive_value`, float 0..1).
- [ ] No direct references to visual nodes (MeshInstance3D, ShaderMaterial, etc.).
- [ ] Type hints on all method signatures and member vars.
- [ ] Tested in editor (Output shows expected `emissive_value` progression).

## Skill Execution

```
srib-model SRIB-002
```

Runs in **parallel** with SRIB-001 (different files). SRIB-003 waits for both.
