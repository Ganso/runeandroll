extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.title_overlay.hide()
	game.intro_active = false
	game.sfx.set_muted(true)
	game.level_progress = CombatLevels.default_progress()
	game._open_cheats(true)
	game._cheat_jump(1)
	game._cheat_jump(10)
	game._cheat_jump(1)
	_check(game.current_level_num == 12, "Repeated jumps should accumulate.")
	_check(game.cheats_panel.visible and "12" in game.cheat_message.text, "Jumps leave the menu and update the notice.")
	for level in range(2, 9):
		game.cheat_level_button.pressed.emit()
		_check(game.levelup_panel.visible and not game.cheats_panel.visible, "The cheat opens the regular level dialog.")
		_check(game.pending_levelup == level and game.hero_level == level - 1, "The choice is pending.")
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = Vector2(150, game.BOARD_Y + (400 if level == 3 else 220))
		tap.pressed = true
		game._input(tap)
		_check(game.hero_level == level and game.cheats_panel.visible, "One choice grants one level and returns to cheats.")
		if level == 3:
			_check(game.hero_subclass == Rules.get_subclasses(game.hero_id)[1].id, "The second subclass is selectable.")
	_check(game.cheat_level_button.disabled, "No level beyond eight.")
	var old_moves: int = game.moves_left
	game._cheat_moves()
	_check(game.moves_left == old_moves + 5, "Extra moves apply to the current encounter.")
	game.level_progress["unlocked_until"] = 93
	game._cheat_unlock_stages()
	_check(game.level_progress.unlocked_until == 93, "Unlocking stages cannot reduce a higher unlock.")
	var state := Expedition.new_run()
	Expedition.complete_node(state, 0)
	state["gold"] = 55
	var next := Expedition.open_chapter_with_cheats(state, 3)
	_check(next.chapter == 3 and next.gold == 55 and next.completed.is_empty(), "Opening a chapter keeps shared progress.")
	next = Expedition.open_chapter_with_cheats(next, 1)
	_check(next.completed == [0] and next.node_index == state.node_index, "Reopening an earlier chapter resumes its route.")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("ALL CHEAT TESTS PASSED")
	quit(0 if failures == 0 else 1)
