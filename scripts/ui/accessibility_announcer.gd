extends CanvasLayer
## AccessibilityAnnouncer — SRIB-009 (design / accessibility).
##
## Turns the integration-owned DeviceState.leak_alert(id, active) signal into a
## spoken, screen-reader announcement. Two mechanisms, both graceful:
##   1. An assertive ARIA-live-equivalent Label (AccessKit -> Android TalkBack).
##   2. Platform text-to-speech as a spoken fallback where a voice exists.
## When neither is available (plain desktop, no screen reader) it logs the copy
## so the behaviour is still reviewable and never crashes.
##
## Design owns the *copy and tone* here; the signal plumbing is SRIB-008.

const LIVE_POLITE := 1
const LIVE_ASSERTIVE := 2

var _live_label: Label

func _ready() -> void:
	layer = 100
	_build_live_region()
	DeviceState.leak_alert.connect(_on_leak_alert)

## A visually-hidden Label that stays in the accessibility tree. Changing its
## text while marked as a live region makes TalkBack read the new value.
func _build_live_region() -> void:
	_live_label = Label.new()
	_live_label.name = "LeakLiveRegion"
	_live_label.modulate = Color(1, 1, 1, 0)          # invisible, still announced
	_live_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _live_label.has_method(&"set_accessibility_live"):
		_live_label.set_accessibility_live(LIVE_ASSERTIVE)
	add_child(_live_label)

func _on_leak_alert(id: StringName, active: bool) -> void:
	var device_name := _display_name(id)
	var message := ""
	if active:
		message = "Water leak detected at the %s. Please check immediately." % device_name
		_set_live(LIVE_ASSERTIVE)
	else:
		message = "Water leak at the %s has cleared." % device_name
		_set_live(LIVE_POLITE)
	_announce(message)

func _announce(message: String) -> void:
	# 1) live region (TalkBack)
	if _live_label != null:
		_live_label.text = message
		if _live_label.has_method(&"queue_accessibility_update"):
			_live_label.queue_accessibility_update()
	# 2) spoken fallback
	_speak(message)
	# 3) always log so the demo is reviewable without a screen reader
	print("[A11y announce] ", message)

func _set_live(mode: int) -> void:
	if _live_label != null and _live_label.has_method(&"set_accessibility_live"):
		_live_label.set_accessibility_live(mode)

func _speak(message: String) -> void:
	if not DisplayServer.has_method(&"tts_get_voices"):
		return
	var voices := DisplayServer.tts_get_voices()
	if voices.is_empty():
		return
	var voice_id := String(voices[0].get("id", ""))
	if voice_id.is_empty():
		return
	DisplayServer.tts_speak(message, voice_id)

## Friendly copy: reuse DeviceState's display name; never expose the raw id.
func _display_name(id: StringName) -> String:
	var d := DeviceState.get_device(id)
	return String(d.get("name", String(id)))
