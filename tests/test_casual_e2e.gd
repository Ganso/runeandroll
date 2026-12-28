extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error(detail)


func run_test() -> void:
	var profile := "user://test_casual_e2e_%d.json" % OS.get_process_id()
	var game := preload("res://scenes/casual.tscn").instantiate()
	game.save = CasualSave.new(profile)
	game.sfx.muted = true
	root.add_child(game)
	await process_frame
	check(is_instance_valid(game.modal), "First visit offers Casual's introduction")
	game.modal.confirmed.emit()
	await process_frame
	check(game.board != null and game.guide_marks.size() == 2, "Starting Casual opens the guided puzzle")
	if game.board == null:
		quit(1)
		return
	for kind in ["recoger","romper","gatitos","encender","puntos"]:
		var goal := {"tipo":kind,"color":0,"n":500,"hecho":0}
		check(game.tr_key("how_"+kind) in game.goal_help(goal),"Goal shows next step")
		goal.hecho = 500
		if kind != "puntos":
			check(game.tr_key("done") in game.goal_help(goal),"Finished goal says so")
	var opening_hash: int = game.board.state_hash()
	game.act(Vector2i(4, 4), Vector2i(4, 3))
	check(game.board.state_hash() == opening_hash, "A different swap does not spend the guided move")
	game.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await process_frame
	check(is_instance_valid(game.menu_overlay) and game.menu_overlay.is_inside_tree(), "Backgrounding attaches the pause menu")
	check(game.board.state_hash() == opening_hash, "Pause preserves the board")
	for tap in 4:
		game.tap_pause_title()
	check(game.pause_taps == 4 and not game.cheats_visible, "Four taps leave the pause menu open")
	game.tap_pause_title()
	check(game.cheats_visible, "Fifth tap opens the cheats panel")
	game.apply_cheat("movimientos")
	check(game.board.moves_left == 30, "Casual cheat adds ten moves")
	check(CasualSave.new(profile).restore_board().moves_left == 30, "Cheat writes to the Casual save")
	await process_frame
	var board_rect: Rect2 = game.surface.get_global_rect()
	var before: int = game.board.moves_left
	var emulation := "input_devices/pointing/emulate_mouse_from_touch"
	var previous_setting: bool = ProjectSettings.get_setting(emulation)
	ProjectSettings.set_setting(emulation, false)
	var touch := InputEventScreenTouch.new()
	touch.position = game.cell_screen(Vector2i(4, 4))
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.relative = Vector2(1, 26)
	drag.position = touch.position + drag.relative
	root.push_input(drag, true)
	check(game.board.moves_left == before - 1, "A short swipe acts before lifting the finger")
	while game.busy:
		await process_frame
	touch.pressed = false
	touch.position = drag.position
	root.push_input(touch, true)
	ProjectSettings.set_setting(emulation, previous_setting)
	await process_frame
	check(game.selected == game.OUTSIDE, "Lifting the finger after a swap does not select another piece")
	check(game.surface.get_global_rect() == board_rect, "The board does not move or resize when the guide ends")
	check(game.board.moves_left == before - 1, "Guided move consumes one move")
	var saved := CasualSave.new(profile)
	check(saved.restore_board().state_hash() == game.board.state_hash(), "Scene writes settled puzzle")
	game.show_map()
	check(not saved.progress.data.en_curso.is_empty(), "Map can resume the active puzzle")
	game.show_board()
	game.board.goals = [{"tipo": "puntos", "n": 1, "hecho": 0}]
	var rng := RandomNumberGenerator.new()
	var next := CasualBot.choose(game.board, rng)
	if next.has("tap"):
		game.act(next.tap)
	elif next.has("swap"):
		game.act(next.swap[0], next.swap[1])
	game.fast_finish = true
	while game.busy:
		game.fast_finish = true
		await process_frame
	saved = CasualSave.new(profile)
	check(saved.progress.data.nivel == 2 and not saved.progress.data.en_curso.resultado.is_empty(),
		"Winning through the scene unlocks the next level and stores the result")
	if OS.get_environment("CASUAL_CAPTURE") != "":
		game.modal.queue_free()
		game.show_map()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("CASUAL_CAPTURE"))
	if is_instance_valid(game.modal):
		game.modal.queue_free()
		await process_frame
	saved.close_attempt()
	saved.commit(func(progress: CasualProgress): progress.data.nivel = 3)
	game.save = saved
	game.start(3)
	check(game.guide_marks.size() == 2, "Level 3 teaches how to create a Blade")
	var targets: Array = game.guide_marks.duplicate()
	if targets.size() == 2:
		game.quick_animations = true
		game.act(targets[0], targets[1])
		while game.busy:
			await process_frame
		var second: Array = game.guide_marks.duplicate()
		game.save = CasualSave.new(profile)
		game.start(3)
		check(second.size() == 1 and game.guide_marks == second, "The second step follows the Blade through save and resume")
		if second.size() == 1:
			game.act(second[0])
			while game.busy:
				await process_frame
			check("guia_3" in game.save.progress.data.tutoriales, "Activation finishes the saved lesson")
	for level in [5, 7, 8, 9]:
		if is_instance_valid(game.modal):
			game.modal.queue_free()
			await process_frame
		game.save.close_attempt()
		game.save.commit(func(progress: CasualProgress): progress.data.nivel = level)
		game.start(level)
		if is_instance_valid(game.modal):
			game.modal.confirmed.emit()
			await process_frame
		var lesson: Array = game.save.progress.data.en_curso.definicion.guia
		var index := 0
		while not game.guide_marks.is_empty():
			var marks: Array = game.guide_marks.duplicate()
			var tool: String = game.guide_step.get("potenciador", "")
			game.act(marks[0], marks[1] if marks.size() == 2 else game.OUTSIDE, tool)
			index += 1
			if index > lesson.size():
				break
			while game.busy:
				await process_frame
		check(index == lesson.size() and ("guia_%d" % level) in game.save.progress.data.tutoriales,
			"Every prescribed step plays through at level %d" % level)
	var settled_hashes: Array[int] = []
	for mode in ["normal", "rápido", "sin destellos"]:
		if is_instance_valid(game.modal):
			game.modal.queue_free()
			await process_frame
		check(game.save.reset() == OK, "Reset the test fixture between animation modes")
		game.quick_animations = mode == "rápido"
		game.show_flashes = mode != "sin destellos"
		game.start(1)
		game.act(Vector2i(4, 4), Vector2i(4, 5))
		while game.busy:
			await process_frame
		settled_hashes.append(game.board.state_hash())
	check(settled_hashes[0] == settled_hashes[1] and settled_hashes[0] == settled_hashes[2],
		"Animation settings produce the same settled board")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(profile)
	print("Casual scene failures: ", failures)
	quit(1 if failures else 0)
