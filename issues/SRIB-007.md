# SRIB-007 — Water Leak Alert Highlight (alert curve)

**Concern:** model
**Skill:** `srib-model`
**Status:** Open
**Parent:** Feature: Water Leak Alert Highlight
**Sub-tickets:** SRIB-006 (view), SRIB-007 (model), SRIB-008 (integration), SRIB-009 (design)

---

## Goal

Compute an urgent `alert_phase` (0..1) that flashes faster and sharper than the calm breathing
pulse while a leak is active, and relaxes to 0 when the leak clears. Timing is entirely in the
model; the shader (SRIB-006) only renders it.

## Context

Extends `scripts/model/device_visual_model.gd` with an alert state alongside power and active.
The alert must clearly out-urgency the breathing pulse (SRIB-004): higher frequency and a
sharper waveform. Integration (SRIB-008) maps leak-sensor state onto `set_alert(...)`.

## Scope

- Add `set_alert(on: bool)` to `device_visual_model.gd`.
- Drive `alert_phase` in `_process(delta)` while alerting, using a sharpened, faster waveform.
- Extend the signal contract: params gains `alert_phase` (float 0..1).
- `@export var alert_rate_hz: float = 2.5` (vs breathing 0.4 — clearly faster).

**Out of scope:** the shader (SRIB-006), leak wiring (SRIB-008), TalkBack (SRIB-009).

## Technical Approach

1. Base oscillation `s = 0.5 + 0.5*sin(_alert_t*TAU*alert_rate_hz)`.
2. Sharpen it so it reads as urgent, not gentle: `alert_phase = pow(s, 0.4)` (spends more time
   near full brightness → strobe-like) — or a triangle wave; pick the sharper feel.
3. Ensure `_process` runs when *any* of active/alert is on; alert takes visual priority.
4. On `set_alert(false)`: emit a final `alert_phase = 0.0`, and stop `_process` if nothing else
   needs it.
5. Frame-rate independent (delta accumulation), no wall-clock.

## Acceptance Criteria

- [ ] Fixture alert value flashes while a leak is active.
- [ ] The alert flash is faster and more urgent than the breathing pulse (rate ≫ pulse rate).
- [ ] Alert clears (value → 0) and normal appearance resumes when the leak state clears.
- [ ] Signals emit with documented keys/types (`alert_phase`, float 0..1).
- [ ] No references to visual nodes.
- [ ] Frame-rate independent; `_process` disabled when neither active nor alerting.
- [ ] Tested in editor (Output shows a fast oscillation during alert, flat after clear).

## Skill Execution

```
srib-model SRIB-007
```

Parallel with SRIB-006. Sequence after the SRIB-002/004 model foundation is merged.
