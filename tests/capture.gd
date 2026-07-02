extends Node
## Renders a representative still of the home view (some lamps glowing, the AC
## breathing, the kitchen sink leaking) and saves it to docs/ for the README.
## Run it with the cross-platform helper (picks the driver per-OS, uses xvfb on
## a headless Linux box):
##   ./tools/screenshot.sh
## Or directly:  godot --path . --rendering-driver <vulkan|opengl3|metal> res://tests/capture.tscn

func _ready() -> void:
	await get_tree().process_frame
	DeviceState.set_power(&"living_lamp", true)
	DeviceState.set_power(&"hallway_light", true)
	DeviceState.set_power(&"bedroom_ac", true)
	DeviceState.set_active(&"bedroom_ac", true)
	DeviceState.set_water(&"kitchen_sink", true)   # red alert flashing

	# Let the on/off tweens finish (~0.4s) and the pulse/alert reach a bright phase.
	for i in 55:
		await get_tree().process_frame

	var img := get_viewport().get_texture().get_image()
	var err := img.save_png("res://docs/home_view_preview.png")
	print("CAPTURE save_png err=", err)
	get_tree().quit(0 if err == OK else 1)
