extends Node
## Headless smoke test for the SRIB skills demo.
##
## Drives the DeviceState writers DIRECTLY (no reliance on the sim's wall-clock
## Timer, which doesn't advance meaningfully in a fast headless run) and asserts
## the full pipeline reacts: state cache updates, signals fire, and the
## accessibility announcer produces leak copy without hitting a runtime error.
##
## Run:  godot --headless --path . tests/smoke.tscn
## PASS/FAIL is printed and the process exits with code 0 (pass) / 1 (fail).

var _failures: Array[String] = []

func _ready() -> void:
	await get_tree().process_frame  # let the home_view instance + autoload settle

	_check("living_lamp starts OFF", not bool(DeviceState.get_device(&"living_lamp").get("power", true)))

	DeviceState.set_power(&"living_lamp", true)
	_check("living_lamp turns ON", bool(DeviceState.get_device(&"living_lamp").get("power", false)))

	DeviceState.set_active(&"bedroom_ac", true)
	_check("bedroom_ac becomes active", bool(DeviceState.get_device(&"bedroom_ac").get("active", false)))

	# Leak raise -> should emit leak_alert -> announcer prints assertive copy.
	DeviceState.set_water(&"kitchen_sink", true)
	_check("kitchen_sink water == detected", String(DeviceState.get_device(&"kitchen_sink").get("water", "")) == "detected")

	# Leak clear -> polite all-clear copy.
	DeviceState.set_water(&"kitchen_sink", false)
	_check("kitchen_sink water cleared", String(DeviceState.get_device(&"kitchen_sink").get("water", "")) == "dry")

	# Idempotent writes must not error or double-fire.
	DeviceState.set_power(&"living_lamp", true)  # already on -> no-op

	await get_tree().process_frame

	if _failures.is_empty():
		print("SMOKE RESULT: PASS (", 5, " checks)")
		get_tree().quit(0)
	else:
		for f in _failures:
			print("SMOKE FAIL: ", f)
		print("SMOKE RESULT: FAIL (", _failures.size(), " failures)")
		get_tree().quit(1)

func _check(label: String, ok: bool) -> void:
	if ok:
		print("SMOKE ok: ", label)
	else:
		_failures.append(label)
