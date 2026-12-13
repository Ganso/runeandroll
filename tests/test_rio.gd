extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.title_overlay.hide()
	game.sfx.set_muted(true)
	game._choose_level(55)
	_check(is_instance_valid(game.power_window), "River stages open the preparation screen.")
	_check(game.power_window.find_children("*", "OptionButton", true, false).size() == 1, "The preview offers preparation.")
	game._close_power_dialog()
	game.river_practice = true
	game.river_preparation = "rope"
	var progress_before: String = JSON.stringify(game.level_progress)
	game._start_procedural_level(55)
	_check(game.river_marks.size() == 2, "Stage 55 contains both river marks.")
	var gate: Dictionary = {}
	var basket: Dictionary = {}
	for mark in game.river_marks:
		if mark.kind == "gate":
			gate = mark
		else:
			basket = mark
	_check(gate.get("remaining") == 4, "Rope adds one move to the wheel.")
	if not gate.is_empty() and not basket.is_empty():
		var wheel_cell: Vector2i = gate.cell
		var basket_cell: Vector2i = basket.cell
		game._show_help_at(game._cell_centre(basket_cell))
		_check(is_instance_valid(game.power_window), "Holding on a basket opens its animation.")
		if is_instance_valid(game.power_window):
			for button in game.power_window.find_children("*", "Button", true, false):
				if button.text in ["Ver la jugada", "Show the move"]:
					button.pressed.emit()
					await create_timer(0.45).timeout
					_check(not button.disabled, "The animation can be replayed.")
					break
			game._close_power_dialog()
		_check(game.river_marks.size() == 2, "The animated example leaves the real board alone.")
		var owner = basket.owner
		var original_hp: int = owner.hp
		game._tick_river_marks()
		game._tick_river_marks()
		game._tick_river_marks()
		_check(gate.remaining == 1, "The wheel has one move left.")
		await game._river_contact({wheel_cell: true})
		game._tick_river_marks()
		_check(int(gate.owner.get_meta("river_guard")) == 0, "Contact on the final move stops the wheel.")
		await game._river_contact({basket_cell: true})
		_check(owner.hp == original_hp - 6, "The basket deals six damage to its owner.")
	game._gain_xp(25)
	_check(JSON.stringify(game.level_progress) == progress_before, "Practice cannot grant experience.")
	game.river_preparation = ""
	game._start_procedural_level(70)
	var boss = game.enemies[0]
	boss.hp = floori(boss.hp_max / 2.0)
	game._tick_river_marks()
	_check(bool(boss.get_meta("river_phase")), "The automaton changes phase at half health.")
	_check(game.river_marks.size() == 2, "Phase two introduces a fresh wheel and basket.")
	_check(CombatLevels.generate(71).enemies[0].id != "wheel", "The infinite route resumes after stage 70.")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("ALL RIVER TESTS PASSED")
	quit(0 if failures == 0 else 1)
