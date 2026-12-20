extends SceneTree

class Recorder extends "res://scripts/ui/vibracion.gd":
	var pulses := []

	func _pulse(duration: int, amplitude: float) -> void:
		pulses.append([duration, amplitude])


func _initialize():
	call_deferred("_run")


func _run():
	var motor := Recorder.new()
	root.add_child(motor)
	motor.supported = false
	motor.play("victory")
	assert(motor.pulses.is_empty())
	motor.supported = true
	motor.play("hit")
	assert(motor.pulses == [[20,0.35]])
	motor.pulses.clear()
	motor.configure(motor.Mode.NORMAL)
	motor.play("bomb")
	motor.play("hurt")
	motor.play("victory")
	assert(motor.pulses == [[90,-1.0]])
	for i in 3:
		motor._step(motor._next_ms)
	assert(motor.pulses == [[90,-1.0],[20,-1.0],[35,-1.0],[55,-1.0]])
	motor.configure(motor.Mode.NORMAL)
	motor.play("failure")
	motor._step(motor._next_ms)
	assert(motor.pulses.slice(4) == [[30,-1.0],[30,-1.0]])
	motor.play("victory")
	motor.configure(motor.Mode.OFF)
	motor.play("hit")
	motor._step(99999999)
	assert(motor.pulses.size() == 6)
	motor.configure(motor.Mode.NORMAL)
	motor.play("failure")
	motor._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	motor._step(99999999)
	motor.play("critical")
	assert(motor.pulses.size() == 7)
	motor.free()
	print("Haptic patterns, cooldown, cancellation and unsupported platforms OK")
	quit()
