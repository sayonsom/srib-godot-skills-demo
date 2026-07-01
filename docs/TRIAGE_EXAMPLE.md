# srib-triage — worked example

`srib-triage` is the lightweight router for **ad-hoc** feature ideas (a pasted
list, a "which skill should I use for X?"). For formal intake from a spreadsheet,
use `srib-identify` instead (see [`../issues/`](../issues/)).

This file is the real output of running `srib-triage` on four loose ideas, to show
the classification + routing behaviour on inputs that never touched the Excel.

## Input

```
1) Add a soft depth-of-field blur behind the control dock
2) Make the AC orb rotate slowly while cooling
3) Pipe the SmartThings thermostat setpoint into the scene
4) Larger tap targets and a high-contrast mode toggle
```

## Routing table

| # | Feature                               | Concern     | Confidence | Next skill        | Notes |
|---|---------------------------------------|-------------|------------|-------------------|-------|
| 1 | Depth-of-field blur behind the dock   | view        | high       | `srib-view`       | Tier-3 post-FX / global effect |
| 2a| AC orb slow-rotation animation        | model       | high       | `srib-model`      | rotation curve, runs while active |
| 2b| Gate rotation on "cooling" state      | integration | medium     | `srib-integration`| reuses the existing active-state pipeline (SRIB-003/004) — likely no new wiring |
| 3 | Pipe thermostat setpoint into scene   | integration | high       | `srib-integration`| SmartThings bridge → `DeviceState`; add a `setpoint` field |
| 4a| Larger tap targets                    | design      | high       | `srib-design`     | extend the ≥48 dp rule established in SRIB-010 |
| 4b| High-contrast mode toggle             | design      | high       | `srib-design`     | alternate theme variant; integration only to persist/apply globally |

## Execution plan

```
Parallel (independent):
  srib-view   (#1  DoF blur, Tier 3)
  srib-model  (#2a AC rotation)
  srib-design (#4a tap targets, #4b high-contrast theme)

After #2a:
  srib-integration (#2b gate rotation on cooling — trivial, rides the active pipeline)

Independent integration:
  srib-integration (#3 thermostat setpoint bridge)
```

## Why this matters

Idea #2 ("rotate while cooling") *looks* like one task but is really two concerns:
the **motion** (model) and the **trigger** (integration). Idea #4 bundles a pure
layout tweak with a theming feature. `srib-triage` splits these so each lands in
the skill that owns that concern — the same discipline `srib-identify` applied to
the spreadsheet, just without writing formal ticket files.
