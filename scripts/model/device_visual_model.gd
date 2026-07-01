extends Node
class_name DeviceVisualModel
## DeviceVisualModel — SRIB model layer for a single SmartThings device's *look values*.
##
## Built by srib-model across three tickets, on one shared script:
##   SRIB-002  on/off eased transition -> emissive_value
##   SRIB-004  breathing pulse          -> pulse_phase
##   SRIB-007  water leak alert curve   -> alert_phase
##
## This is pure behaviour. It NEVER references a MeshInstance3D, ShaderMaterial,
## or CanvasItem, and never calls set_shader_parameter. It only computes numbers
## and announces them. The integration layer (device_shader_controller.gd) reads
## these and drives the shader.
##
## Signal contract (stable — srib-integration depends on it):
## params keys, every emission:
##   "emissive_value" (float 0..1) — eased on/off level          (SRIB-002)
##   "pulse_phase"    (float 0..1) — breathing sine while active (SRIB-004)
##   "alert_phase"    (float 0..1) — urgent flash while leaking   (SRIB-007)
signal visual_params_changed(params: Dictionary)

const TAU_F := TAU

# --- SRIB-002: on/off easing ------------------------------------------------
@export var transition_time: float = 0.4      # ~0.4s smooth on/off (ticket AC)

# --- SRIB-004: breathing pulse ----------------------------------------------
@export var pulse_rate_hz: float = 0.4        # calm breathing (configurable, no shader edit)

# --- SRIB-007: alert flash --------------------------------------------------
@export var alert_rate_hz: float = 2.5        # clearly faster/urgent than the pulse
@export var alert_sharpness: float = 0.4      # pow() exponent < 1 => strobe-like dwell at peak

var _emissive: float = 0.0
var _pulse_phase: float = 0.0
var _alert_phase: float = 0.0

var _active: bool = false
var _alerting: bool = false

var _pulse_t: float = 0.0
var _alert_t: float = 0.0

var _tween: Tween

func _ready() -> void:
	set_process(false)  # idle until something needs animating (mobile battery)

# --- SRIB-002: power on/off -------------------------------------------------
## Tween emissive_value toward 1.0 (on) or 0.0 (off). Interruptible: a new call
## kills the in-flight tween so rapid toggles never stack.
func set_power(on: bool) -> void:
	var target: float = 1.0 if on else 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	# tween_method publishes every interpolated value, not just the endpoints.
	_tween.tween_method(_set_emissive, _emissive, target, transition_time)

func _set_emissive(v: float) -> void:
	_emissive = v
	_emit()

# --- SRIB-004: active/idle (breathing) --------------------------------------
func set_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	if _active:
		_pulse_t = 0.0
	else:
		_pulse_phase = 0.0
		_emit()  # relax to baseline immediately
	_update_process_state()

# --- SRIB-007: leak alert on/off --------------------------------------------
func set_alert(on: bool) -> void:
	if _alerting == on:
		return
	_alerting = on
	if _alerting:
		_alert_t = 0.0
	else:
		_alert_phase = 0.0
		_emit()  # clear the flash immediately
	_update_process_state()

func _update_process_state() -> void:
	# _process only runs while there is a looping animation to compute.
	set_process(_active or _alerting)

func _process(delta: float) -> void:
	if _active:
		_pulse_t = fmod(_pulse_t + delta, 1000.0)  # keep float precision bounded
		_pulse_phase = 0.5 + 0.5 * sin(_pulse_t * TAU_F * pulse_rate_hz)
	if _alerting:
		_alert_t = fmod(_alert_t + delta, 1000.0)
		var s: float = 0.5 + 0.5 * sin(_alert_t * TAU_F * alert_rate_hz)
		_alert_phase = pow(s, alert_sharpness)  # sharpen -> urgent strobe feel
	_emit()

func _emit() -> void:
	visual_params_changed.emit({
		"emissive_value": _emissive,
		"pulse_phase": _pulse_phase,
		"alert_phase": _alert_phase,
	})

## Current params snapshot — lets integration apply an initial state on connect.
func current_params() -> Dictionary:
	return {
		"emissive_value": _emissive,
		"pulse_phase": _pulse_phase,
		"alert_phase": _alert_phase,
	}
