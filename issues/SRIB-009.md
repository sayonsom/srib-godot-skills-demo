# SRIB-009 — Water Leak Alert Highlight (TalkBack announcement)

**Concern:** design
**Skill:** `srib-design`
**Status:** Open
**Parent:** Feature: Water Leak Alert Highlight
**Sub-tickets:** SRIB-006 (view), SRIB-007 (model), SRIB-008 (integration), SRIB-009 (design)

---

## Goal

When a leak is raised, announce it to the screen reader (Android TalkBack) as an assertive,
polite-but-urgent message so a non-sighted user learns about the emergency without seeing the red
flash. When it clears, announce the all-clear.

## Context

Design/accessibility concern of the leak feature. Subscribes to the app-level
`DeviceState.leak_alert(id, active)` signal defined by SRIB-008 and turns it into a spoken
announcement using Godot's accessibility API. Copy and tone are owned here; the signal plumbing
is owned by integration.

## Scope

- Add an accessibility announcer (`scripts/integration/accessibility_announcer.gd` or a small
  autoload) that connects to `DeviceState.leak_alert`.
- On raise: announce a live, assertive message, e.g. "Water leak detected at the {device name}.
  Please check immediately." On clear: "Water leak at the {device name} has cleared."
- Use `DisplayServer.accessibility_announcement(...)` / an ARIA-live-equivalent so TalkBack reads
  it as a live region (assertive for the raise, polite for the clear).
- Provide human-readable device display names (copy) for use in the announcement.

**Out of scope:** the flash shader (SRIB-006), curve (SRIB-007), signal wiring (SRIB-008). This
ticket only turns the existing signal into spoken copy.

## Technical Approach

1. Connect `DeviceState.leak_alert(id, active)` in `_ready()`.
2. Resolve `id` → friendly name via a small display-name map (design-owned copy).
3. Raise → assertive announcement; clear → polite announcement.
4. Fall back gracefully where the accessibility API is unavailable (desktop without a screen
   reader) — log the would-be announcement so the demo is still reviewable.

## Acceptance Criteria

- [ ] Raising a leak announces an assertive, human-readable message naming the device.
- [ ] Clearing the leak announces an all-clear message.
- [ ] Announcement copy is friendly and follows the app tone (no raw device ids).
- [ ] Degrades gracefully when no screen reader is present (logs instead of crashing).
- [ ] Tested in editor (Output shows the announcement text on raise and clear).

## Skill Execution

```
srib-design SRIB-009
```

Run **after** SRIB-008 (which defines the `leak_alert` signal).
