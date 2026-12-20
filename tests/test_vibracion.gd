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
	assert(motor.mode == motor.Mode.NORMAL)
	for effect in motor.PATTERNS:
		motor.configure(motor.Mode.NORMAL)
		motor.pulses.clear()
		motor.play(effect)
		var normal: Array = motor.pulses.front()
		assert(normal[1] > 0 and normal[1] <= 1)
		motor.configure(motor.Mode.SOFT)
		motor.pulses.clear()
		motor.play(effect)
		if effect in motor.SOFT:
			assert(motor.pulses.size() == 1)
			assert(motor.pulses[0][0] < normal[0])
			assert(motor.pulses[0][1] < normal[1])
		else:
			assert(motor.pulses.is_empty())
	motor.configure(motor.Mode.NORMAL)
	motor.pulses.clear()
	motor.play("tap")
	motor.play("match")
	motor.play("bomb")
	motor.play("hurt")
	assert(motor.pulses.size() == 1)
	for i in 2:
		motor._step(motor._next_ms)
	assert(motor.pulses.slice(1) == [[185,1.0],[90,1.0]])
	motor.play("victory")
	for i in 3:
		motor._step(motor._next_ms)
	assert(motor.pulses.slice(3) == [[60,1.0],[95,1.0],[160,1.0]])
	motor.configure(motor.Mode.NORMAL)
	motor.play("failure")
	motor.configure(motor.Mode.OFF)
	motor.play("hit")
	motor._step(99999999)
	assert(motor.pulses.size() == 7)
	motor.configure(motor.Mode.NORMAL)
	motor.play("failure")
	motor._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	motor._step(99999999)
	motor.play("critical")
	assert(motor.pulses.size() == 8)
	motor.free()
	print("Haptic strength, priority, cancellation and unsupported platforms OK")
	quit()
