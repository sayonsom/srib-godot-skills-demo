# Building a Godot project on Linux with the SRIB skills

A complete, copy-paste guide for a developer on Linux who wants to use the six
SRIB Claude Code skills to take a Godot project from a **requirements
spreadsheet** to **working, runnable code** — with clean separation of concerns.

This repo is the worked example. This document teaches you to do the same for your
own project.

- New here? Read [SKILLS.md](SKILLS.md) for what each skill does.
- Want to see the example rebuilt? Read [WALKTHROUGH.md](WALKTHROUGH.md).

---

## 0. TL;DR

**Just want this repo working now?** One command sets up everything and verifies it:

```bash
./ONE_STEP_LINUX_READY.sh
```

It installs Godot (if missing) + `openpyxl` + `xvfb`, checks the skills are present,
and runs the import + smoke test. The rest of this guide is for building your *own*
project from scratch:

```bash
# 1. Tools (Debian/Ubuntu example)
sudo apt update && sudo apt install -y python3-pip xvfb
pip3 install --user openpyxl            # only needed for .xlsx backlogs (CSV needs nothing)
#   install Godot 4.6.x (see §2) so `godot` (or `godot4`) is on PATH

# 2. New project
mkdir my-godot-app && cd my-godot-app && git init
mkdir -p issues backlog scripts scenes
#   create project.godot (template in §3) and backlog/features.csv (template in §4)

# 3. Run the skill chain (in Claude Code, inside the project dir)
#   srib-identify backlog/features.csv        -> writes issues/*.md + EXECUTION_PLAN.md
#   then run srib-view / srib-model / srib-design / srib-integration per the plan

# 4. Verify (no GPU/display needed)
godot --headless --path . --editor --quit    # import + parse check
godot --headless --path . res://tests/smoke.tscn   # if you wrote a smoke test
```

---

## 1. How the skills work (30-second model)

```
requirements spreadsheet
        │
   srib-identify   ── parses it, classifies each feature, writes one self-contained
        │             ticket per concern into issues/, plus an execution plan
        ▼
  issues/SRIB-*.md
        │
  ┌─────┴──────┬──────────────┬───────────────────┐
srib-view   srib-model    srib-design      srib-integration
(shaders)   (math/anim)   (UI/theme/a11y)  (wiring, autoloads, scenes, build)
```

- **srib-identify** — intake. Spreadsheet → tickets + plan. *Writes specs, not code.*
- **srib-triage** — same classification for an ad-hoc list of ideas (no ticket files).
- **srib-view / srib-model / srib-design / srib-integration** — the implementers.
  Each reads one ticket and edits only the files in its concern.

The whole point is **separation of concerns**: the shader never knows where its
data came from; the math layer never touches a visual node; the UI never mutates
state except through one wiring layer. That discipline is what keeps diffs small
and the project mergeable.

> The skills are branded "SRIB" and their examples assume a Godot **Android / 3D
> SmartThings** app. The *workflow* is general — §8 shows how to point them at any
> Godot project.

---

## 2. Install Godot 4.6.x on Linux

Pick one. Confirm you end up with **4.6.x** (`config/features` in this repo pins 4.6).

**A. Official binary (recommended — exact version control)**
```bash
cd ~/Downloads
# Grab the Linux x86_64 build for 4.6.x from https://godotengine.org/download/linux/
unzip Godot_v4.6.2-stable_linux.x86_64.zip
sudo install -m 0755 Godot_v4.6.2-stable_linux.x86_64 /usr/local/bin/godot
godot --version          # -> 4.6.2.stable...
```

**B. Flatpak**
```bash
flatpak install -y flathub org.godotengine.Godot
flatpak run org.godotengine.Godot --version
# the helper scripts in tools/ detect this automatically
```

**C. Distro package** (may lag the current version — check it's 4.6.x)
```bash
# Arch:   sudo pacman -S godot
# Fedora: sudo dnf install godot
```

**GPU drivers.** Forward+ needs Vulkan. On a desktop with Mesa this usually just
works. Verify with `vulkaninfo | head` (from `vulkan-tools`). Older GPU or a VM
without Vulkan? Use `--rendering-driver opengl3` (the Compatibility renderer).

---

## 3. Create the project skeleton

```bash
mkdir my-godot-app && cd my-godot-app
git init
mkdir -p issues backlog generated_shaders materials \
         scripts/model scripts/autoloads scripts/integration scripts/ui \
         scenes ui tests docs tools
```

Minimal `project.godot` so the skills can find the project root (they look for this
file, then fall back to `git rev-parse --show-toplevel`):

```ini
config_version=5

[application]
config/name="My Godot App"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.6", "Forward Plus")

[rendering]
renderer/rendering_method="forward_plus"
renderer/rendering_method.mobile="mobile"
```

You don't need `scenes/main.tscn` to exist yet — `srib-integration` will create it.

Copy the helper scripts from this repo so verification is one command:
```bash
cp /path/to/srib-godot-skills-demo/tools/*.sh tools/ && chmod +x tools/*.sh
```

---

## 4. Write your requirement backlog

The intake parser reads three columns (case-insensitive; extra columns are ignored):

| Column | Aliases it accepts |
|---|---|
| **Feature Name** | Feature, Title, Name |
| **Desired Outcome** | Outcome, Goal, Expected Result |
| **Acceptance Criteria** | AC, Criteria, Done When |

Acceptance criteria can be one cell with items separated by newlines, `;`, or
numbered/bulleted lines — the parser splits them.

**CSV is the easiest on Linux** (no Excel, no Python dependency). `backlog/features.csv`:

```csv
Feature Name,Desired Outcome,Acceptance Criteria
Player Dash,"A quick dash on button press with a short cooldown and a motion-blur streak.","Dash moves the player ~4 units in the facing direction; Cooldown of 0.8s; A trailing streak shader plays during the dash; Works on the mobile renderer"
Health Bar,"An on-screen health bar that drains smoothly and flashes red when low.","Bar reflects current/max HP; Drain is animated, not instant; Flashes when HP < 20%; Screen-reader announces low health"
```

Prefer `.xlsx`? Install `openpyxl` (`pip3 install --user openpyxl`) and author the
same columns in a spreadsheet. If `openpyxl` is missing, the skill falls back to
reading the file directly, but CSV is the friction-free path.

---

## 5. Run the skill chain

Open Claude Code in the project directory, then:

**5.1 Intake**
```
srib-identify backlog/features.csv
```
Produces `issues/SRIB-001.md …` and `issues/EXECUTION_PLAN.md`. Open the plan — it
lists the waves and flags files that two tickets share (those serialize).

**5.2 Implement, wave by wave.** Run the skill named in each ticket, e.g.:
```
srib-view        SRIB-001     # a shader ticket
srib-model       SRIB-002     # an animation/logic ticket
srib-design      SRIB-004     # a UI/theme/accessibility ticket
srib-integration SRIB-003     # wiring, autoloads, scene composition (usually last)
```
Independent tickets can run in **separate** Claude Code chats in parallel;
tickets that edit the same file (e.g. several shader tickets on one `.gdshader`)
must run **in order** — the plan tells you which.

**5.3 Ad-hoc ideas** that didn't come from the spreadsheet:
```
srib-triage "1) add a screen-shake on damage; 2) neon outline on selected units; 3) save settings to disk"
```
It prints a routing table telling you which skill owns each — then you run those.

---

## 6. Verify on Linux

### 6.1 Compile + logic checks (no GPU, no display — works over SSH/CI)
```bash
./tools/verify.sh
# or manually:
godot --headless --path . --editor --quit          # parses every script + scene
godot --headless --path . res://tests/smoke.tscn    # your headless assertions
```
`--headless` uses a dummy renderer: perfect for catching script/scene/wiring
errors, but it does **not** compile shaders on a GPU (see 6.3).

A smoke test is just a scene whose script drives your autoloads/signals and calls
`get_tree().quit(0)` on success / `quit(1)` on failure — see this repo's
[`tests/smoke_test.gd`](../tests/smoke_test.gd) for a template.

### 6.2 Run the app on a Linux desktop
```bash
godot --path . scenes/main.tscn                       # Vulkan / Forward+ (default)
godot --path . --rendering-driver opengl3 scenes/main.tscn   # fallback for old GPUs / VMs
```

### 6.3 Render a shader / take a screenshot on a *headless* Linux box
Real GPU rendering needs a display. On a server, wrap it in a virtual framebuffer:
```bash
sudo apt install -y xvfb
./tools/screenshot.sh                    # auto-detects: uses xvfb-run when no DISPLAY
# or manually:
xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/capture.tscn
```
`opengl3` under Xvfb (Mesa/llvmpipe software raster) is the most reliable in CI;
`vulkan` works on real desktops. This is how the shader gets *actually compiled* —
headless-dummy runs will not surface GLSL errors.

---

## 7. Rules that keep the chain clean

Follow these and the skills' diffs stay small and independent:

- **Model produces values; view consumes them.** A `srib-model` script extends
  `Node`, holds no `MeshInstance3D` / `ShaderMaterial` / `Control`, and emits a
  documented signal (e.g. `visual_params_changed(params: Dictionary)`).
- **The shader renders what it's given.** Every animated `uniform` is set from
  outside via `set_shader_parameter`; the shader computes no timing itself.
- **One writer per piece of state.** Put shared state in an autoload
  (`scripts/autoloads/…`); consumers listen to its signals and never mutate it
  except through its methods. Guard two-way UI bindings against signal echo with
  `set_pressed_no_signal(...)` / a re-entrancy flag.
- **Integration is the only layer that touches both model and view.** It also owns
  scene composition, autoload registration, the Android/GDExtension bridge, and the
  export/build pipeline.
- **Mixed features get split, not collapsed.** If one request spans concerns,
  `srib-identify` writes one ticket per concern and sequences them.

---

## 8. Pointing the skills at *your* (non-SmartThings) project

The skills are usable beyond the SmartThings/Android example — the concern model
is universal. Adapt like this:

- **Naming.** Tickets are `SRIB-NNN`; treat that as a neutral ticket prefix or ask
  the skill to use your own. File-path conventions (`generated_shaders/`,
  `scripts/model/`, `scripts/autoloads/`, `scripts/integration/`) are good defaults
  you can keep for any project.
- **The "3-tier shader system"** (`srib-view`) is a helpful convention, not a
  requirement: Tier 1 = per-object base look, Tier 2 = state-driven overlay, Tier 3
  = scene-wide post-FX. Map your shaders onto whichever tiers fit; ignore the rest.
- **SmartThings / Android specifics** (`srib-integration`) only apply if your app
  targets them. For a desktop game, the same skill still owns autoloads, signal
  routing, and scene composition — just skip the JNI/AAR parts. A desktop project
  needs no Android export at all.
- **Accessibility** (`srib-design`) uses Godot 4.6's built-in API
  (`Control.set_accessibility_name`, `accessibility_live`, `DisplayServer.tts_*`).
  These work on Linux with Orca and on Android with TalkBack — keep them.

When in doubt, run `srib-triage` on your feature and let it tell you which skill
owns it.

---

## 9. Linux troubleshooting

| Symptom | Fix |
|---|---|
| `srib-identify` can't parse `.xlsx` | `pip3 install --user openpyxl`, or convert to `.csv` (no dependency). |
| `godot: command not found` in the helper scripts | Set it explicitly: `GODOT=/opt/godot/godot ./tools/verify.sh`. The scripts also try `godot4`, `Godot`, and Flatpak. |
| Editor/headless import hangs on first run | It's importing assets; let it finish once. It writes a `.godot/` cache (git-ignored). |
| `Vulkan: no suitable device` / black window in a VM | `--rendering-driver opengl3`. In CI, prefix with `xvfb-run -a`. |
| Screenshot script prints "no display" | Install `xvfb` (`sudo apt install xvfb`); the script then uses `xvfb-run` automatically. |
| Shader looked fine headless but errors on device | Headless never GPU-compiles shaders. Always do a real render (6.3) before shipping. |
| `set_accessibility_name` etc. "not found" | You're not on Godot 4.6.x. Check `godot --version`; these APIs are 4.5+/4.6. |
| Skill can't find `issues/` | Run it from inside the project (where `project.godot` lives), or ensure the dir is a git repo. |

---

## 10. Use this repo as your reference

Everything described here is demonstrated in this repository:

- `backlog/srib_feature_backlog.xlsx` — a real backlog (its CSV-equivalent works too).
- `issues/` — the tickets `srib-identify` produced, plus `EXECUTION_PLAN.md`.
- `generated_shaders/`, `scripts/`, `ui/`, `scenes/` — the implementers' output.
- `tests/` — a headless smoke test and a GPU screenshot scene you can copy.
- `tools/verify.sh`, `tools/screenshot.sh` — the cross-platform helpers used above.
- `DEMO_LOG.md` — exactly which skill produced which file.

Clone it, run `./tools/verify.sh`, then read `DEMO_LOG.md` alongside the files — it's
the fastest way to internalise the pattern before starting your own project.
