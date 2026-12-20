extends Node

enum Mode { OFF, SOFT, NORMAL }

# Priority, amplitude and pulse durations in milliseconds. Duration also
# distinguishes effects on motors without amplitude control.
const PATTERNS := {
	"tap": [0, 0.18, 12],
	"swap": [0, 0.30, 20],
	"coin": [0, 0.34, 24],
	"dice": [1, 0.42, 26, 22],
	"match": [1, 0.48, 36],
	"miss": [1, 0.38, 32],
	"invalid": [1, 0.58, 42],
	"heal": [1, 0.48, 48],
	"shield": [2, 0.70, 56],
	"cast": [2, 0.65, 65],
	"chain": [2, 0.70, 66],
	"break": [2, 0.76, 62],
	"hit": [3, 0.85, 85],
	"hurt": [3, 0.92, 105],
	"power": [3, 0.90, 95],
	"cascade": [3, 0.94, 110],
	"critical": [4, 1.0, 145, 65],
	"bomb": [4, 1.0, 185, 90],
	"combo": [4, 1.0, 65, 165],
	"failure": [5, 0.95, 85, 105],
	"defeat": [5, 0.90, 165, 75],
	"victory": [5, 1.0, 60, 95, 160],
}
const SOFT := {
	"invalid": 16, "heal": 18, "shield": 22, "cast": 24, "hit": 32,
	"hurt": 42, "power": 35, "cascade": 40, "critical": 62, "bomb": 75,
	"combo": 58, "failure": 48, "defeat": 55, "victory": 55,
}
const GAP_MS := 65

var supported := OS.has_feature("android")
var mode := Mode.NORMAL
var _pending: Array = []
var _priority := -1
var _amplitude := 0.0
var _next_ms := 0
var _focused := true


func _ready() -> void:
	set_process(false)


func configure(value: int) -> void:
	mode = clampi(value, Mode.OFF, Mode.NORMAL) as Mode
	_cancel()


func _cancel() -> void:
	_pending.clear()
	_priority = -1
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
	if mode == Mode.SOFT and not SOFT.has(event):
		return
	var pattern: Array = PATTERNS[event]
	var now := Time.get_ticks_msec()
	# Keep at most one pattern. A bomb may replace a tap, never the reverse.
	if (now < _next_ms or not _pending.is_empty()) and pattern[0] <= _priority:
		return
	_priority = pattern[0]
	_amplitude = pattern[1]
	_pending = pattern.slice(2)
	if mode == Mode.SOFT:
		_amplitude *= 0.38
		_pending = [SOFT[event]]
	set_process(true)
	_step(now)


func _process(_delta: float) -> void:
	_step(Time.get_ticks_msec())


func _step(now: int) -> void:
	if now < _next_ms or _pending.is_empty():
		return
	var duration := int(_pending.pop_front())
	_pulse(duration, _amplitude)
	var gap := 135 if mode == Mode.SOFT else (35 if _priority < 2 else GAP_MS)
	_next_ms = now + duration + gap
	set_process(not _pending.is_empty())


func _pulse(duration: int, amplitude: float) -> void:
	Input.vibrate_handheld(duration, amplitude)
