extends Node

enum Mode { OFF, SOFT, NORMAL }

const PATTERNS := {
	"invalid": [15], "hit": [30], "critical": [80], "hurt": [45],
	"bomb": [90], "cascade": [50], "failure": [30, 30], "victory": [20, 35, 55],
}
const GAP_MS := 95
const COOLDOWN_MS := 180

var supported := OS.has_feature("android")
var mode := Mode.SOFT
var _pending: Array = []
var _next_ms := 0
var _focused := true


func _ready() -> void:
	set_process(false)


func configure(value: int) -> void:
	mode = clampi(value, Mode.OFF, Mode.NORMAL) as Mode
	_cancel()


func _cancel() -> void:
	_pending.clear()
	_next_ms = 0
	set_process(false)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_focused = false
		_cancel()
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_focused = true


func play(event: String) -> void:
	if not supported or mode == Mode.OFF or not _focused:
		return
	var now := Time.get_ticks_msec()
	var pattern: Array = PATTERNS[event]
	if now < _next_ms and pattern.size() == 1:
		return
	_pending = pattern.duplicate()
	# Leave the last blow audible and tactile before the victory sequence.
	if now < _next_ms:
		set_process(true)
	else:
		_step(now)


func _process(_delta: float) -> void:
	_step(Time.get_ticks_msec())


func _step(now: int) -> void:
	if now < _next_ms or _pending.is_empty():
		return
	var duration := int(_pending.pop_front())
	if mode == Mode.SOFT:
		duration = roundi(duration * 0.65)
	_pulse(duration, 0.35 if mode == Mode.SOFT else -1.0)
	_next_ms = now + (COOLDOWN_MS if _pending.is_empty() else duration + GAP_MS)
	set_process(not _pending.is_empty())


func _pulse(duration: int, amplitude: float) -> void:
	Input.vibrate_handheld(duration, amplitude)
