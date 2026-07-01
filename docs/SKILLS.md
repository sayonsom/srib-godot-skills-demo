# The six SRIB skills

A one-page reference for the skills this repo exercises. They enforce a strict
separation of concerns for the SRIB Godot 4.6 Android / 3D SmartThings home app.

| Skill | Kind | Reads | Writes | Boundary rule |
|---|---|---|---|---|
| **srib-identify** | intake / planning | an Excel/CSV backlog | `issues/SRIB-*.md` + an execution plan | writes specs only, never code |
| **srib-triage** | router | an ad-hoc list of ideas | a classification + routing table | routes only, never code |
| **srib-view** | implement | a `view` ticket | `.gdshader`, `.tres` materials | how it *looks*; no game logic, no wiring |
| **srib-model** | implement | a `model` ticket | `.gd` (extends `Node`) | how it *moves/computes*; **no** visual-node references |
| **srib-design** | implement | a `design` ticket | themes, `Control` scenes, a11y | how the user *reads/navigates* it |
| **srib-integration** | implement | an `integration` ticket | autoloads, wiring, scenes, Android bridge | how parts *connect*; the only layer touching both model and view |

## The concern split, concretely

```
                SmartThings / Android
                        │  (integration: bridge)
                        ▼
              DeviceState  (integration: autoload, single writer)
                        │  device_updated(id, state)
                        ▼
             DeviceVisualModel  (model: eased values, no rendering)
                        │  visual_params_changed(params)
                        ▼
           DeviceShaderController  (integration: the only model↔view bridge)
                        │  set_shader_parameter(...)
                        ▼
          tier2_device_state.gdshader  (view: renders the numbers it's given)

  ControlDock  (design: how it looks + reads to TalkBack)
       └── wired to DeviceState by control_dock.gd  (integration)
```

### Why the boundaries pay off
- The **model** has no `MeshInstance3D`/`ShaderMaterial` references, so its logic is
  testable headless (see `tests/smoke.tscn`) and portable across renderers.
- The **shader** has no knowledge of `DeviceState`, so the same material drives any
  device; the controller just duplicates it per instance.
- The **dock** never mutates state except through the one writer, so UI and 3D view
  can never disagree (guarded against signal echo).
- Each skill produces a small, reviewable diff in its own file(s) — the opposite of
  one giant undifferentiated change.

See `../DEMO_LOG.md` for exactly which files each skill produced.
