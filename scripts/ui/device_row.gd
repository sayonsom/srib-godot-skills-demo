extends MarginContainer
class_name DeviceRow
## DeviceRow — SRIB-010 (design). One accessible row in the Home Control Dock:
## a colour swatch (icon), the device name, and an on/off switch.
##
## Design owns the *look and accessibility* of the row. It emits a plain
## `row_toggled(device_id, pressed)` signal and knows nothing about DeviceState —
## the integration layer (SRIB-011, control_dock.gd) wires that up.

signal row_toggled(device_id: StringName, pressed: bool)

# accessibility_live enum (hint order Off,Polite,Assertive on this Godot build)
const A11Y_MIN_TOUCH := 48.0

@export var device_id: StringName = &"":
	set(v):
		device_id = v
@export var device_name: String = "Device":
	set(v):
		device_name = v
		if is_node_ready():
			_refresh()
@export var accent: Color = Color(0.302, 0.816, 0.882):
	set(v):
		accent = v
		if is_node_ready():
			_refresh()

@onready var _swatch: ColorRect = %Swatch
@onready var _name_label: Label = %NameLabel
@onready var _toggle: CheckButton = %Toggle

func _ready() -> void:
	custom_minimum_size.y = A11Y_MIN_TOUCH          # >= 48dp touch target
	_toggle.custom_minimum_size = Vector2(A11Y_MIN_TOUCH, A11Y_MIN_TOUCH)
	_toggle.toggled.connect(_on_toggle)
	_refresh()

func _refresh() -> void:
	_swatch.color = accent
	_name_label.text = device_name
	_apply_accessibility()

func _apply_accessibility() -> void:
	# TalkBack should announce "<name>, switch, on/off". tooltip_text is the
	# universal fallback; set_accessibility_name is the AccessKit-backed path.
	var a_name := "%s power" % device_name
	_toggle.tooltip_text = a_name
	if _toggle.has_method(&"set_accessibility_name"):
		_toggle.set_accessibility_name(a_name)
	if _name_label.has_method(&"set_accessibility_name"):
		_name_label.set_accessibility_name(device_name)

func _on_toggle(pressed: bool) -> void:
	row_toggled.emit(device_id, pressed)

## Reflect an external state change without re-emitting row_toggled (no echo loop).
func set_on(on: bool) -> void:
	if not is_node_ready():
		await ready
	_toggle.set_pressed_no_signal(on)
