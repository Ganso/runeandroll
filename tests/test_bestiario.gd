extends SceneTree

var game
var failures := 0


func _initialize() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("rr-nav-"):
		print("SKIP: Use a temporary rr-nav- data directory.")
		quit(1)
		return
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func picture(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/evidencias/bestiario/" + tag + ".png")


func _run() -> void:
	I18n.set_lang("es", false)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.intro_active = false
	game.title_overlay.hide()
	game.sfx.set_muted(true)
	game.rng.seed = 568
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/evidencias/bestiario"))
	for chapter in [4,5]:
		check(game._prepare_story(chapter),"Prepare chapter")
		game._show_cheat_chapter(game.exp_state)
		game._open_node_preview(0)
		await picture("preview%d" % chapter)
		game._close_node_preview()
		game._enter_map_node(0)
		var roster: Array = game.ENEMY_BOOK[chapter-4]
		for i in roster.size():
			var index: int = [0,3,9][i]
			game.exp_state.node_index = index
			game.exp_wave_idx = 2 if i==2 else 0
			game._spawn_wave()
			check(game.enemies[0].get_meta("enemy_id") == roster[i],"Encounter " + roster[i])
			await picture("game_" + roster[i])
		game.expedition_active = false
	game._open_levels(true)
	game._show_league()
	await picture("ventajas")
	game._close_power_dialog()
	game._open_levels(false)
	for n in [71,72,80]:
		game._start_procedural_level(n)
		await picture("game_" + str(game.enemies[0].get_meta("enemy_id")))
	game._open_quick_help(true)
	game._enemy_index()
	await picture("indice")
	game._close_power_dialog()
	game._open_quick_help(false)
	for lang in ["es","en"]:
		I18n.set_lang(lang,false)
		RuneUi.large = lang == "en"
		for group in game.ENEMY_BOOK:
			for id in group:
				game._configure_enemy(0,id)
				var enemy: Combatant = game.enemies[0]
				var frames := enemy.sprite.sprite_frames
				check(enemy.sprite.self_modulate == Color.WHITE, "Original colors")
				for animation in ["reposo","reposo_parpadeo","ataque","golpe","muerte"]:
					check(frames.get_frame_count(animation) >= 8,"Animation " + id + animation)
					var path := frames.get_frame_texture(animation,0).resource_path
					check(path == "res://assets/personajes/%s/%s/01.png" % [id,animation],"Own frames " + id)
				check(enemy._intent_label.texture.resource_path.ends_with("intencion_%s.png" % id),"Own icon " + id)
				game._enemy_page(id)
				await process_frame
				var scroll: ScrollContainer = game.power_window.get_child(0).get_child(1)
				check(scroll.get_child(0).size.x <= scroll.size.x,"Page fits " + id)
				if lang=="es":
					await picture("guia_" + id)
				game._close_power_dialog()
				game._show_help_at(enemy.chest_point())
				check(is_instance_valid(game.power_window),"Hold " + id)
				game._close_power_dialog()
	print("Bestiary failures ",failures)
	quit(1 if failures else 0)
