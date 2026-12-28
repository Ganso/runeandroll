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
	DirAccess.make_dir_recursive_absolute("/tmp/rr44")
	check(root.get_texture().get_image().save_png("/tmp/rr44/" + tag + ".png") == OK,"Capture " + tag)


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
	check(game._prepare_story(4),"Prepare tide")
	var tide: Dictionary = game.exp_state.duplicate(true)
	tide.victory = true
	tide.tide = 11
	check(Expedition.advance_chapter(tide).chapter == 4,"One boat left")
	tide.tide = 12
	var sky := Expedition.advance_chapter(tide)
	check(sky.chapter == 5 and sky.level == 5 and Expedition.save_state(sky),"Open fifth chapter")
	game._show_cheat_chapter(Expedition.load_state())
	check(game.map_node_centers.size() == 10,"Sky map")
	await picture("mapa")
	game._open_node_preview(0)
	await picture("orbita")
	game._close_node_preview()
	game._enter_map_node(0)
	var foe = game.enemies[0]
	check(foe.get_meta("enemy_id") == "oracle" and game.chimes.size() == 2,"Orbit")
	game._counterplay(foe)
	check(game.traps.size() == 1 and game.traps.values()[0].kind == "podredumbre","Rot targets a line")
	await picture("oraculo")
	game._ring_chime(game.chimes.front())
	check(game.traps.is_empty() and game.chimes.is_empty(),"Cleanse")
	game._spawn_wave()
	game._ring_chime(game.chimes.back())
	check(game.orbit_ward and game.chimes.is_empty(),"Ward")
	game._counterplay(foe)
	check(not game.orbit_ward and game.traps.is_empty(),"Block once")
	game.expedition_active = false
	game._open_map(true)
	for i in [0,2,3,5,6,7]:
		check(i in Expedition.available_node_indices(game.exp_state),"Route %d" % i)
		Expedition.complete_node(game.exp_state,i)
	Expedition.mark_dialogue_seen(game.exp_state,"jefe_eclipse")
	game._enter_map_node(9)
	game.exp_wave_idx = 2
	game._spawn_wave()
	check(foe.get_meta("enemy_id") == "eclipse","Astronomer")
	if DisplayServer.get_name() != "headless":
		await create_timer(1.7).timeout
	await picture("eclipse")
	foe.hp = foe.hp_max / 2
	game._counterplay(foe)
	game._counterplay(foe)
	check(foe.get_meta("casts") == 2,"Increased casting rate")
	Expedition.complete_node(game.exp_state,9)
	check(Expedition.victory_scene(game.exp_state) == "victoria_cap5","Ending")
	game.expedition_active = false
	game.level_progress = CombatLevels.default_progress()
	game.level_progress.unlocked_until = 80
	for n in range(1,11):
		game.level_progress.stars[str(n)] = 3
	check(game._prepare_stage(80),"Prepare court")
	game._open_levels(true)
	await picture("corte")
	game._show_league()
	await picture("liga")
	game._pick_trait(2)
	check(CombatLevels.load_progress().league_ulf == 2,"Save perk")
	game._open_levels(false)
	game.guard = 1
	game.guard_bubble.show()
	game._start_procedural_level(80)
	check(game.guard == 0 and not game.guard_bubble.visible,"Reset guard when entering league")
	check(game.moves_left == 45 and foe.get_meta("enemy_id") == "queen","Queen and perk")
	await picture("dama")
	game._ring_chime(game.chimes.back())
	check(game.chimes.size() == 2,"Order matters")
	game.moves_left = 22
	game._ring_chime(game.chimes.front())
	game._ring_chime(game.chimes.front())
	check(game.moves_left == 24 and game.chimes.is_empty(),"Two moves")
	game._start_procedural_level(1)
	check(game.chimes.is_empty() and not game.orbit_ward,"Beginner stage")
	for spec in [[71,"espada","escudo"],[72,"mana","oro"]]:
		var worked := false
		for attempt in 12:
			game._start_procedural_level(spec[0])
			for i in attempt:
				game._apply_board_shape(game.current_shape,6)
			if game._levy_sword(foe,spec[1],spec[2]):
				worked = true
				check(game._find_matches().is_empty() and not game._find_valid_move().is_empty(),"Playable after spell")
				break
		check(worked,"Court counter %s" % spec[1])
	game._select_mode_hero("levels","elowen")
	check(Expedition.load_state().hero_id == "ulf","Stages preserve story hero")
	game._select_mode_hero("expedition","hildur")
	check(CombatLevels.load_progress().hero_id == "elowen","Story preserves stage hero")
	check(game._prepare_stage(80) and game.hero_id == "elowen","Return to league")
	game._start_procedural_level(80)
	check(game.moves_left == 44,"Personal perk")
	game._open_levels(true)
	await picture("elowen")
	game._open_levels(false)
	game._show_cheat_chapter(Expedition.load_state())
	check(game.hero_id == "hildur" and game.map_hero_lbl.text == Rules.get_hero("hildur").name,"Return to story")
	await picture("hildur")
	for route in [[0,1,3,4,6,8,9],[0,2,3,5,6,7,9]]:
		var state := Expedition.new_run()
		state.chapter = 5
		for index in route:
			check(index in Expedition.available_node_indices(state),"Fork")
			Expedition.complete_node(state,index)
		check(state.victory,"Finish route")
	for n in range(1,101):
		var stage := CombatLevels.generate(n)
		check(stage == CombatLevels.generate(n),"Deterministic stage")
		for enemy in stage.enemies:
			check(enemy.id not in ["eclipse","oracle","diver"],"Story roster excluded")
			check(enemy.id != "bishop" or n >= 31,"Bishop debut")
			check(enemy.id != "rook" or n >= 11,"Rook debut")
		if n > 1:
			check(stage.shape != CombatLevels.generate(n-1).shape,"Shape rotation %d" % n)
	for total in [0,2,3,11,12,29,30]:
		check(CombatLevels.league_rank({"stars":{"1":total}}) == (3 if total >= 30 else 2 if total >= 12 else 1 if total >= 3 else 0),"Rank")
	print("Sky failures ",failures)
	quit(1 if failures else 0)
