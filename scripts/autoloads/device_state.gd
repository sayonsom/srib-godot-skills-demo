extends Node
## DeviceState — SRIB integration autoload (singleton "DeviceState").
##
## The single source of truth + single writer for SmartThings device state.
## Data flow (SRIB standard):
##
##   SmartThings / Android plugin  (or SmartThingsSim on desktop)
##        -> DeviceState.set_power/set_active/set_water        (writers)
##        -> signal device_updated(id, state)   ->  DeviceVisualModel (per device)
##        -> signal leak_alert(id, active)       ->  AccessibilityAnnouncer (SRIB-009)
##
## Consumers (device controllers, the dock) are read-only: they listen to signals
## and call the writer methods; they never mutate `_devices` directly.
##
## Introduced by SRIB-003; extended with `water`/`leak_alert` by SRIB-008.

signal device_updated(id: StringName, state: Dictionary)
signal leak_alert(id: StringName, active: bool)

var _devices: Dictionary = {}

func _ready() -> void:
	_seed_default_home()

## Seed a small demo home. In production this comes from the SmartThings account.
func _seed_default_home() -> void:
	_add(&"living_lamp", "Living Room Lamp", "light", Color(1.0, 0.8, 0.4), Vector3(-3.0, 0.0, 0.0))
	_add(&"bedroom_ac", "Bedroom AC", "ac", Color(0.302, 0.816, 0.882), Vector3(-1.0, 0.0, 0.0))
	_add(&"kitchen_sink", "Kitchen Sink", "leak", Color(0.4, 0.6, 1.0), Vector3(1.0, 0.0, 0.0))
	_add(&"hallway_light", "Hallway Light", "light", Color(1.0, 0.86, 0.62), Vector3(3.0, 0.0, 0.0))

func _add(id: StringName, display_name: String, kind: String, accent: Color, pos: Vector3) -> void:
	_devices[id] = {
		"id": id,
		"name": display_name,
		"kind": kind,       # "light" | "ac" | "leak"
		"accent": accent,
		"position": pos,
		"power": false,
		"active": false,    # e.g. AC actively cooling
		"water": "dry",     # "dry" | "detected"
	}

# --- read API (consumers) ---------------------------------------------------
func list_devices() -> Array:
	return _devices.keys()

func get_device(id: StringName) -> Dictionary:
	return _devices.get(id, {}).duplicate()

# --- write API (single writer per data type) --------------------------------
func set_power(id: StringName, on: bool) -> void:
	if not _devices.has(id):
		return
	if _devices[id]["power"] == on:
		return
	_devices[id]["power"] = on
	device_updated.emit(id, get_device(id))

func set_active(id: StringName, active: bool) -> void:
	if not _devices.has(id):
		return
	if _devices[id]["active"] == active:
		return
	_devices[id]["active"] = active
	device_updated.emit(id, get_device(id))

## SRIB-008 — leak sensor writer. Emits both the generic state update (drives the
## shader alert) and the dedicated leak_alert signal (drives the TalkBack announce).
func set_water(id: StringName, detected: bool) -> void:
	if not _devices.has(id):
		return
	var new_val := "detected" if detected else "dry"
	if _devices[id]["water"] == new_val:
		return
	_devices[id]["water"] = new_val
	device_updated.emit(id, get_device(id))
	leak_alert.emit(id, detected)
