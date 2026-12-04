extends SceneTree


func _init() -> void:
	# 1) Determinism check across representative levels.
	for n in [9, 13, 15, 18, 28, 38, 68]:
		var a := CombatLevels.generate(n)
		var b := CombatLevels.generate(n)
		if JSON.stringify(a) != JSON.stringify(b):
			push_error("Non-deterministic level %d" % n)
			quit(1)
			return

	# 2) Consecutive shape check + boss Rasca check on every 10th level (18, 28, 38, 48, 58, 68).
	var prev_shape := ""
	for n in range(9, 69):
		var lvl := CombatLevels.generate(n)
		if str(lvl["shape"]) == prev_shape:
			push_error("Consecutive repeated shape at level %d: %s" % [n, prev_shape])
			quit(1)
			return
		prev_shape = str(lvl["shape"])
		if (n - 9) % 10 == 9:
			if str(lvl["tag"]) != "jefe" or str(lvl["enemies"][0]["id"]) != "rasca":
				push_error("Missing Rasca boss at level %d" % n)
				quit(1)
				return

	# 3) Star calculation & progression state checks.
	if CombatLevels.calc_stars(8, 20, 16, 20) != 3:
		push_error("Expected 3 stars")
		quit(1)
		return
	if CombatLevels.calc_stars(4, 20, 10, 20) != 2:
		push_error("Expected 2 stars")
		quit(1)
		return
	if CombatLevels.calc_stars(1, 20, 3, 20) != 1:
		push_error("Expected 1 star")
		quit(1)
		return

	var st := CombatLevels.default_progress()
	CombatLevels.record_victory(st, 9, 2)
	CombatLevels.record_victory(st, 9, 1)
	if int(st["stars"]["9"]) != 2 or int(st["unlocked_until"]) != 10 or CombatLevels.total_stars(st) != 2:
		push_error("Progress tracking mismatch: " + str(st))
		quit(1)
		return

	print("ALL COMBAT LEVELS TESTS PASSED (levels 9..68, 6 episodes)")
	quit(0)
