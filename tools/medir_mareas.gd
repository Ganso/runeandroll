extends SceneTree
# Run in a disposable profile with --headless --fixed-fps 12 --script tools/medir_mareas.gd.
# Simulated time includes retries, enemy turns and cascades, but no menu reading.

func _initialize() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("rr-nav-") or FileAccess.file_exists(Expedition.SAVE_PATH):
		push_error("Use an empty rr-nav- data directory.")
		quit(1)
		return
	call_deferred("_run")


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.intro_active = false
	game.title_overlay.hide()
	game.sfx.set_muted(true)
	game.rng.seed = 9231
	game.auto_play = true
	game.quiet_mode = false
	if not game._prepare_story():
		quit(1)
		return
	game._show_cheat_chapter(Expedition.open_chapter_with_cheats(game.exp_state,4))
	var elapsed := 0.0
	for tide in range(1,13):
		for index in [0,2,3,5,6,7,9]:
			game._enter_map_node(index)
			var attempts := 0
			for frame in 30000:
				if game.dialogue_panel.visible:
					game._close_dialogue()
				if game.tut_card_panel.visible:
					game._on_tut_card_ok()
				if game.cosme_panel.visible:
					attempts += 1
					game._retry_combat()
				if game.shop_panel.visible:
					game._on_shop_continue()
				if game.map_overlay.visible:
					break
				elapsed += game.get_process_delta_time()
				await process_frame
			print(tide," node ",index," retries ",attempts," elapsed ",int(elapsed)," level ",game.hero_level)
			if not index in game.exp_state.completed or int(game.exp_state.get("tide",1)) != tide:
				push_error("Unfinished tide")
				quit(1)
				return
		if tide < 12:
			game._show_cheat_chapter(Expedition.next_tide(game.exp_state))
	game.queue_free()
	await process_frame
	quit()
