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
	var opening_hash: int = game.board.state_hash()
	game.act(Vector2i(4, 4), Vector2i(4, 3))
	check(game.board.state_hash() == opening_hash, "A different swap does not spend the guided move")
	game.open_pause()
	for tap in 4:
		game.tap_pause_title()
	check(game.pause_taps == 4 and not game.cheats_visible, "Four taps leave the pause menu open")
	game.tap_pause_title()
	check(game.cheats_visible, "Fifth tap opens the cheats panel")
	game.apply_cheat("movimientos")
	check(game.board.moves_left == 30, "Casual cheat adds ten moves")
	check(CasualSave.new(profile).restore_board().moves_left == 30, "Cheat writes to the Casual save")
	var before: int = game.board.moves_left
	game.act(Vector2i(4, 4), Vector2i(4, 5))
	while game.busy:
		await process_frame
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
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(profile)
	print("Casual scene failures: ", failures)
	quit(1 if failures else 0)
