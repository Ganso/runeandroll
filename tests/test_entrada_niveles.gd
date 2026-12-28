extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.title_overlay.hide()
	game.intro_active = false
	game.sfx.set_muted(true)
	for n in [1, 55, 70, 71, 80]:
		game.level_progress.unlocked_until = n
		game._open_levels(true)
		var index: int = (n - 1) % CombatLevels.EPISODE
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = Vector2(150 + index % 2 * 336, 300 + index / 2 * 172)
		tap.pressed = true
		game._input(tap)
		tap.pressed = false
		game._input(tap)
		for frame in 6:
			await process_frame
		print(n, " current=", game.current_level_num, " map=", game.levels_overlay.visible)
		if game.current_level_num != n or not game.level_mode or game.levels_overlay.visible or game.loading_layer.visible or game._alive_target() == null:
			quit(1)
			return
		var pair = game._find_valid_move()
		var before = game.moves_left
		await game._try_swap(pair[0],pair[1])
		print("moves ",before," -> ",game.moves_left)
		if game.moves_left != before - 1:
			quit(2)
			return
	game.queue_free()
	await process_frame
	quit(0)
