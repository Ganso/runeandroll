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
	DirAccess.make_dir_recursive_absolute(directory)
	I18n.set_lang("es", false)
	var main := preload("res://main.tscn").instantiate()
	root.add_child(main)
	main.title_overlay.show()
	await shot("portada")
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
	I18n.set_lang("en", false)
	game.show_board()
	game.show_help()
	await shot("guia-en")
	game.queue_free()
	await process_frame
	quit()
