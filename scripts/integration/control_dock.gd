extends CanvasLayer
## ControlDock (integration, SRIB-011) — binds the design-owned dock shell
## (ui/control_dock.tscn, ui/device_row.tscn) to the DeviceState autoload.
##
## Two-way, loop-safe:
##   user flips a row  -> DeviceState.set_power(id, on)   -> 3D lamp glows
##   DeviceState change -> row.set_on(on) (no re-emit)     -> dock stays in sync
##
## The design layer owns how rows look + read to TalkBack; this layer owns only
## the data binding.

const DEVICE_ROW := preload("res://ui/device_row.tscn")

@onready var _list: VBoxContainer = %DeviceList

var _rows: Dictionary = {}   # StringName -> DeviceRow
var _syncing: bool = false   # guards the DeviceState -> dock echo

func _ready() -> void:
	_populate()
	DeviceState.device_updated.connect(_on_device_updated)

func _populate() -> void:
	for id in DeviceState.list_devices():
		var d := DeviceState.get_device(id)
		var row := DEVICE_ROW.instantiate() as DeviceRow
		row.device_id = id
		row.device_name = String(d.get("name", "Device"))
		row.accent = d.get("accent", Color.WHITE)
		_list.add_child(row)
		row.row_toggled.connect(_on_row_toggled)
		row.set_on(bool(d.get("power", false)))
		_rows[id] = row

func _on_row_toggled(id: StringName, pressed: bool) -> void:
	if _syncing:
		return
	DeviceState.set_power(id, pressed)

func _on_device_updated(id: StringName, state: Dictionary) -> void:
	var row: DeviceRow = _rows.get(id)
	if row == null:
		return
	# Programmatic update must not bounce back as a user toggle.
	_syncing = true
	row.set_on(bool(state.get("power", false)))
	_syncing = false
