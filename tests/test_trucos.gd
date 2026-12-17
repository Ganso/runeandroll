extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _tap(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		root.push_input(event, true)
		await process_frame


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.title_overlay.hide()
	if game.intro_active:
		await _tap(Vector2(5, 5))
	game.sfx.set_muted(true)
	game.level_progress = CombatLevels.default_progress()
	game._open_cheats(true)
	game._cheat_jump(1)
	game._cheat_jump(10)
	game._cheat_jump(1)
	_check(game.current_level_num == 12, "Repeated jumps should accumulate.")
	_check(game.cheats_panel.visible and "12" in game.cheat_message.text, "Jumps leave the menu and update the notice.")
	for frame in 5:
		await process_frame
	for level in range(2, 9):
		await _tap(game.cheat_level_button.get_global_rect().get_center())
		_check(game.levelup_panel.visible and not game.cheats_panel.visible, "The cheat opens the regular level dialog.")
		_check(game.pending_levelup == level and game.hero_level == level - 1, "The choice is pending.")
		await process_frame
		await _tap(Vector2(150, 550 if level == 3 else 410))
		_check(game.level_mode and not game.map_overlay.visible, "Choosing an upgrade must not activate a chapter underneath.")
		if game.map_overlay.visible:
			break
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
	game.exp_state = Expedition.new_run()
	Expedition.mark_dialogue_seen(game.exp_state, "intro_historia")
	game._open_cheats(true)
	await process_frame
	var chapter_button = game.cheat_level_button.get_parent().get_child(4)
	await _tap(chapter_button.get_global_rect().get_center())
	_check(not game.cheats_panel.visible and not game.cheats_dim.visible, "Opening a chapter closes cheats.")
	_check(game.map_overlay.visible and game.exp_state.chapter == 3 and not game.level_mode, "Chapter three opens in story mode.")
	var available := Expedition.available_node_indices(game.exp_state)
	await _tap(game.map_node_centers[available[0]])
	_check(game.node_preview_panel.visible, "The new map accepts a node tap.")
	game._cheat_chapter(2)
	_check(game.exp_state.chapter == 3, "A stale chapter event cannot replace the selected chapter.")
	await _tap(Vector2(160, game.BOARD_Y + 400))
	for frame in 6:
		await process_frame
	_check(game.expedition_active and not game.map_overlay.visible and game._alive_target() != null, "Confirming the route starts combat.")
	if game.tut_card_panel.visible:
		await _tap(game.tut_card_btn_ok.get_global_rect().get_center())
	await _tap(Vector2(game.W - 50, 42))
	for i in 5:
		await _tap(Vector2(350, 250))
	_check(game.cheats_panel.visible and not game.pause_panel.visible, "The pause shortcut opens cheats in story combat.")
	await process_frame
	await _tap(game.cheat_level_button.get_global_rect().get_center())
	await _tap(Vector2(150, 410))
	_check(game.expedition_active and game.exp_state.level == 2 and game.exp_state.chapter == 3, "Story upgrade stays in the same encounter.")
	_check(not game.map_overlay.visible and game.cheats_panel.visible and not game.cheat_level_pending, "Only the cheat menu remains after the upgrade.")
	game._open_cheats(false)
	_check(not game.busy and not game.levelup_panel.visible and not game.cheats_dim.visible and game._alive_target() != null, "Closing cheats returns control to combat.")
	await _tap(Vector2(game.W - 50, 42))
	_check(game.pause_panel.visible, "The combat pause button responds after closing cheats.")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("ALL CHEAT TESTS PASSED")
	quit(0 if failures == 0 else 1)
