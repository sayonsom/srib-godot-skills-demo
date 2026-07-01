extends Node
## SmartThingsSim — SRIB-003 / SRIB-008 desktop stand-in for the SmartThings bridge.
##
## On Android the real device state arrives from an Android plugin
## ("SmartThingsPlugin"). That singleton does not exist on desktop, so for the
## editor/desktop demo we synthesise a small, repeating scenario that drives the
## same DeviceState writers the real bridge would. This lets the whole pipeline
## be reviewed with Play Scene, no phone required.

@export var enabled: bool = true
@export var step_interval: float = 3.0

var _step: int = 0

func _ready() -> void:
	# Prefer the real Android bridge when present (null-check per integration pitfalls).
	if Engine.has_singleton("SmartThingsPlugin"):
		var plugin := Engine.get_singleton("SmartThingsPlugin")
		if plugin != null:
			# Real device: forward its signal into DeviceState and stop simulating.
			# plugin.connect("device_state_changed", _on_real_device_state)
			# plugin.request_all_device_status()
			return

	if not enabled:
		return

	var timer := Timer.new()
	timer.wait_time = step_interval
	timer.autostart = true
	add_child(timer)
	timer.timeout.connect(_advance)
	_advance()  # kick the scenario off immediately

## Scripted demo scenario — each tick exercises a different shader path so a
## reviewer sees on/off glow, the breathing pulse, and the red leak alert.
func _advance() -> void:
	match _step % 6:
		0:
			DeviceState.set_power(&"living_lamp", true)          # warm glow fades in
		1:
			DeviceState.set_power(&"bedroom_ac", true)
			DeviceState.set_active(&"bedroom_ac", true)          # breathing pulse
		2:
			DeviceState.set_power(&"hallway_light", true)        # second lamp on
		3:
			DeviceState.set_water(&"kitchen_sink", true)         # LEAK -> red flash + TalkBack
		4:
			DeviceState.set_water(&"kitchen_sink", false)        # leak cleared
		5:
			DeviceState.set_power(&"living_lamp", false)
			DeviceState.set_power(&"hallway_light", false)
			DeviceState.set_active(&"bedroom_ac", false)         # pulse stops
			DeviceState.set_power(&"bedroom_ac", false)
	_step += 1
