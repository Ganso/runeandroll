extends SceneTree

var directory := OS.get_environment("CASUAL_CAPTURAS") + "/"


func _initialize() -> void:
	call_deferred("run")


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(directory + name + ".png")


func run() -> void:
	if OS.get_environment("CASUAL_CAPTURAS").is_empty():
		push_error("Set CASUAL_CAPTURAS to the output directory")
		quit(1)
		return
	for path in [CasualSave.PATH, CombatLevels.SAVE_PATH, Expedition.SAVE_PATH]:
		if FileAccess.file_exists(path):
			push_error("Run visual verification with a fresh XDG_DATA_HOME")
			quit(1)
			return
	DirAccess.make_dir_recursive_absolute(directory)
	I18n.set_lang("en" if OS.get_environment("CASUAL_EN") == "1" else "es", false)
	if OS.get_environment("CASUAL_VIDEO") == "1":
		await record()
		return
	var main := preload("res://main.tscn").instantiate()
	root.add_child(main)
	main.title_overlay.show()
	await shot("portada")
	var save := CasualSave.new()
	save.commit(func(progress: CasualProgress): progress.data.nivel = 18)
	save.start(1)
	main._open_reset_confirm(true)
	await shot("reinicio-global")
	var reset_at: Vector2 = main.reset_panel.position
	pointer(reset_at + Vector2(430, 232), true)
	pointer(reset_at + Vector2(430, 232), false)
	await process_frame
	if CasualSave.new().progress.data.nivel != 18:
		push_error("Canceling the global reset removed Casual progress")
		quit(1)
		return
	main._open_reset_confirm(true)
	pointer(reset_at + Vector2(100, 232), true)
	pointer(reset_at + Vector2(100, 232), false)
	await process_frame
	if CasualSave.new().progress.data.nivel != 1 or not CasualSave.new().progress.data.en_curso.is_empty():
		push_error("Confirming the global reset did not clear Casual")
		quit(1)
		return
	for step in 5:
		main._show_casual_menu_intro(step)
		await shot("cosme-%d" % step)
	main.queue_free()
	await process_frame
	var game := preload("res://scenes/casual.tscn").instantiate()
	game.sfx.muted = true
	root.add_child(game)
	await shot("entrada")
	game.modal.confirmed.emit()
	await shot("tablero-inicial")
	var bag := tool_button(game, "pila")
	if bag != null:
		var point := bag.get_global_rect().get_center()
		pointer(point, true)
		await wait_for_hold()
		if not is_instance_valid(game.piece_tip):
			push_error("Holding the locked bag did not open its help")
			quit(1)
			return
		await shot("bolsa-bloqueada")
		pointer(point, false)
		await process_frame
	var prize: int = game.board.coin.find(1)
	if prize >= 0:
		game.board.lock[prize] = 1
		var at: Vector2 = game.cell_screen(CasualBoard.cell(prize))
		pointer(at, true)
		await wait_for_hold()
		if not is_instance_valid(game.piece_tip):
			push_error("Holding the prize rune did not open its help")
			quit(1)
			return
		await shot("pieza")
		pointer(at, false)
		await process_frame
	else:
		game.show_piece_tip(Vector2i(4, 4))
		await shot("pieza")
	game.hide_piece_tip()
	game.show_help()
	await shot("guia")
	game.modal.canceled.emit()
	await process_frame
	game.open_pause()
	await shot("pausa")
	game.confirm_restart()
	await shot("reinicio")
	game.modal.canceled.emit()
	await process_frame
	for tap in 5:
		game.tap_pause_title()
	await shot("trucos")
	game.apply_cheat("ganar")
	await shot("victoria")
	game.modal.canceled.emit()
	await process_frame
	game.save.close_attempt()
	game.start(2)
	if is_instance_valid(game.modal):
		game.modal.canceled.emit()
	await process_frame
	game.open_pause()
	for tap in 5:
		game.tap_pause_title()
	game.apply_cheat("perder")
	await shot("derrota")
	game.modal.canceled.emit()
	await process_frame
	game.show_map()
	await shot("mapa")
	game.save.close_attempt()
	game.save.commit(func(progress: CasualProgress): progress.data.nivel = 60)
	var crest := 0
	for n in range(21, 60):
		if CasualLevels.generate(n).forma == "corazon":
			crest = n
			break
	if crest > 0:
		game.start(crest)
		if is_instance_valid(game.modal):
			game.modal.canceled.emit()
		await shot("tablero-girado")
		game.save.close_attempt()
	game.start(56)
	if is_instance_valid(game.modal):
		await shot("mecanica-nueva")
		game.modal.canceled.emit()
	await shot("tablero-avanzado")
	var available := tool_button(game, "pila")
	if available == null:
		quit(1)
		return
	var at := available.get_global_rect().get_center()
	var before: int = game.board.state_hash()
	var count: int = game.save.progress.data.potenciadores.pila
	pointer(at, true)
	await wait_for_hold()
	await shot("bolsa-disponible")
	pointer(at, false)
	await process_frame
	if game.board.state_hash() != before or game.save.progress.data.potenciadores.pila != count:
		push_error("Consulting the bag changed the puzzle or stock")
		quit(1)
		return
	game.board.goals = [
		{"tipo": "recoger", "color": 0, "n": 12, "hecho": 12},
		{"tipo": "encender", "n": 9, "hecho": 2},
		{"tipo": "puntos", "n": 5500, "hecho": 0}]
	game.show_board()
	await shot("objetivos-multiples")
	I18n.set_lang("en", false)
	game.show_board()
	game.show_help()
	await shot("guia-en")
	game.queue_free()
	await process_frame
	quit()


func wait_for_hold() -> void:
	var deadline := Time.get_ticks_msec() + 580
	while Time.get_ticks_msec() < deadline:
		await process_frame
	await process_frame


func pointer(point: Vector2, down: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = down
	event.global_position = point
	root.push_input(event, true)


func tool_button(game: Control, id: String) -> Button:
	for node in game.find_children("*", "Button", true, false):
		if node.icon != null and node.icon.resource_path.ends_with("/" + id + ".png"):
			return node
	return null


func record() -> void:
	var game := preload("res://scenes/casual.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if is_instance_valid(game.modal):
		game.modal.confirmed.emit()
	await process_frame
	await create_timer(1.0).timeout
	var targets: Array = game.guide_marks.duplicate()
	if targets.size() != 2:
		quit(1)
		return
	var moves: int = game.board.moves_left
	pointer(game.cell_screen(targets[0]), true)
	await process_frame
	pointer(game.cell_screen(targets[1]), false)
	while game.busy:
		await process_frame
	if game.board.moves_left >= moves:
		push_error("The opening swipe did not play through the board input")
		quit(1)
		return
	await create_timer(0.4).timeout
	var rng := RandomNumberGenerator.new()
	rng.seed = 32
	for _move in 20:
		if game.board.state != "jugando":
			break
		var action := CasualBot.choose(game.board, rng)
		if action.has("swap"):
			game.act(action.swap[0], action.swap[1])
		elif action.has("tap"):
			game.act(action.tap)
		while game.busy:
			await process_frame
		await create_timer(0.12).timeout
	await create_timer(1.2).timeout
	for level in [3, 9]:
		if is_instance_valid(game.modal):
			game.modal.queue_free()
			await process_frame
		game.save.close_attempt()
		game.save.commit(func(progress: CasualProgress): progress.data.nivel = maxi(level, int(progress.data.nivel)))
		game.start(level)
		await create_timer(0.8).timeout
		while not game.guide_marks.is_empty():
			var marks: Array = game.guide_marks.duplicate()
			game.act(marks[0], marks[1] if marks.size() == 2 else game.OUTSIDE)
			if not game.busy:
				break
			while game.busy:
				await process_frame
			await create_timer(0.7).timeout
	quit(0)
