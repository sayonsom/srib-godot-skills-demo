extends Node3D
## DeviceShaderController — SRIB integration (SRIB-003, extended by SRIB-008).
##
## Binds ONE device's data pipeline together for a single mesh in the 3D home:
##
##   DeviceState.device_updated(id, state)
##        -> DeviceVisualModel.set_power/set_active/set_alert   (model computes)
##        -> model.visual_params_changed(params)
##        -> ShaderMaterial.set_shader_parameter(...)           (view renders)
##
## This is the only layer allowed to touch BOTH the model and the shader. The
## model never sees the material; the shader never sees DeviceState.

@export var device_id: StringName = &""

@onready var _mesh: MeshInstance3D = %Mesh

var _material: ShaderMaterial
var _model: DeviceVisualModel

func _ready() -> void:
	_setup_per_instance_material()
	_setup_model()
	_connect_state()

## Duplicate the shared material so each device animates independently
## (toggling one lamp must not change another — SRIB-003 AC).
func _setup_per_instance_material() -> void:
	var base := _mesh.material_override
	if base is ShaderMaterial:
		_material = (base as ShaderMaterial).duplicate() as ShaderMaterial
		_mesh.material_override = _material

func _setup_model() -> void:
	_model = DeviceVisualModel.new()
	_model.name = "VisualModel"
	add_child(_model)
	_model.visual_params_changed.connect(_on_params_changed)

func _connect_state() -> void:
	DeviceState.device_updated.connect(_on_device_updated)
	var d := DeviceState.get_device(device_id)
	if not d.is_empty():
		# Integration feeds a *view* uniform from *data*: each device glows in its
		# own accent colour, matching its swatch in the control dock.
		if _material != null and d.has("accent"):
			_material.set_shader_parameter(&"on_color", d["accent"])
		_apply_state(d)

func _apply_state(state: Dictionary) -> void:
	_model.set_power(bool(state.get("power", false)))
	_model.set_active(bool(state.get("active", false)))
	_model.set_alert(String(state.get("water", "dry")) == "detected")

func _on_device_updated(id: StringName, state: Dictionary) -> void:
	if id != device_id:
		return
	_apply_state(state)

## View sink: push the model's computed params onto the shader. Uniform names
## must match generated_shaders/tier2_device_state.gdshader exactly.
func _on_params_changed(params: Dictionary) -> void:
	if _material == null:
		return
	_material.set_shader_parameter(&"emissive_value", params.get("emissive_value", 0.0))
	_material.set_shader_parameter(&"pulse_phase", params.get("pulse_phase", 0.0))
	_material.set_shader_parameter(&"alert_phase", params.get("alert_phase", 0.0))
