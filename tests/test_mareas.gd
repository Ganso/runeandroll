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
	root.get_texture().get_image().save_png("/tmp/mareas-" + tag + ".png")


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
	var original := Expedition.new_run()
	original.merge({"level":5,"xp":2600,"gold":500,"bonus_ac":1,"bonus_atk":2,"bonus_damage":2,"bonus_max_hp":12,"extra_attack":true},true)
	Expedition.set_hero_subclass(original,"ulf","lobo")
	Expedition.set_hero_subclass(original,"hildur","protectora")
	Expedition.reset_shop_stock(original)
	Expedition.buy_shop_item(original,"amuleto_roble",14)
	Expedition.buy_shop_item(original,"piedra_afilado",14)
	Expedition.apply_node_relic(original, Expedition.chapter_nodes(1)[2])
	Expedition.apply_node_relic(original, Expedition.chapter_nodes(2)[2])
	var draft := CombatLevels.default_progress()
	for lvl in range(2,6):
		CombatLevels.apply_hero_levelup(draft,"ulf",lvl,0,"")
	var rebuilt := Expedition.retrain(original,"ulf",draft.heroes.ulf)
	check(rebuilt.bonus_damage == 2 and rebuilt.bonus_atk == 1 and rebuilt.bonus_max_hp == 24,"Keep purchased and relic bonuses")
	check(not rebuilt.extra_attack and rebuilt.subclasses.hildur == "protectora","Other subclass unaffected")
	check(Expedition.retrain(rebuilt,"ulf",draft.heroes.ulf) == rebuilt,"No stacking")
	draft = CombatLevels.default_progress()
	for lvl in range(2,6):
		CombatLevels.apply_hero_levelup(draft,"ulf",lvl,0 if lvl == 2 else 1,"")
	var restored := Expedition.retrain(rebuilt,"ulf",draft.heroes.ulf)
	for field in ["bonus_damage","bonus_max_hp","bonus_atk","extra_attack","bonus_ac","gold","xp","relics","shop_stock"]:
		check(original[field] == restored[field],"Round trip " + field)
	original.chapter = 3
	original.victory = true
	Expedition.mark_dialogue_seen(original,"intro_historia")
	Expedition.save_state(original)
	var next := Expedition.advance_chapter(Expedition.load_state())
	game._show_cheat_chapter(next)
	check(game.map_node_centers.size() == 10,"Map loaded")
	await picture("mapa")
	game._open_node_preview(0)
	await picture("reglas")
	game._close_node_preview()
	game._enter_map_node(0)
	check(game.hp == game.hp_max and game.enemies[0].intent == "spell","Start full vs caster")
	var foe = game.enemies[0]
	game._counterplay(foe)
	check(game.traps.size() == 1 and game.traps.values()[0].kind == "escarcha","Freeze")
	game._counterplay(foe)
	check(game.traps.size() == 1,"Cooldown")
	game._configure_enemy(1,"scribe")
	game.enemies[1].show()
	game._counterplay(game.enemies[1])
	check(not game._find_valid_move().is_empty(),"Keep a legal move")
	check(game.traps.size() == 2,"Web")
	await picture("duelo")
	game._ring_chime(game.chimes[0])
	game._ring_chime(game.chimes[0])
	check(game.mana == 5 and game.traps.is_empty() and foe.initiative == 0,"Chime payoff")
	game.expedition_active = false
	Expedition.complete_node(game.exp_state,0)
	game._open_map(true)
	game._enter_map_node(1)
	await picture("paso")
	game.auto_play = true
	game._tick_auto_modals(1)
	game._tick_auto_modals(10)
	check(not game.event_resolved and game.event_panel.visible, "Auto waits for a story decision")
	game.auto_play = false
	game._on_event_action(1)
	await picture("pesas")
	var wheels = game.pulleys
	var before_turn = wheels.puzzle.values.duplicate()
	var start_gold: int = game.gold
	wheels.tap(wheels.global_position+wheels._center(5))
	await picture("giro")
	wheels.tap(wheels.actions[0].get_global_rect().get_center())
	check(before_turn == wheels.puzzle.values,"Undo both weights")
	wheels.tap(wheels.actions[1].get_global_rect().get_center())
	await picture("pista")
	check(wheels.hint >= 0 and wheels.puzzle.history.is_empty(),"Hint does not turn a wheel")
	for edge in wheels.puzzle.solution():
		wheels.tap(wheels.global_position+wheels._center(edge))
	await picture("equilibrio")
	check(wheels.puzzle.solved() and game.gold == start_gold,"Wait for explicit claim")
	wheels.tap(wheels.actions[3].get_global_rect().get_center())
	await picture("premio")
	check(game.gold == start_gold + 25,"Balanced")
	game._on_event_action()
	check(Expedition.load_state().ink == 2,"Travel reward persisted")
	game._enter_map_node(3)
	check(game.mana == 4,"Ink applied")
	game.expedition_active = false
	Expedition.complete_node(game.exp_state,3)
	game._open_map(true)
	game._enter_map_node(4)
	await picture("hoguera")
	game._on_camp_action(1)
	game._on_camp_action()
	check(Expedition.load_state().xp == 2685,"Training")
	var before: Dictionary = game.exp_state.duplicate(true)
	game._open_hero_selector("expedition")
	game._replay_levels("ulf",false,5,CombatLevels.default_progress())
	await picture("evolucion")
	game._close_power_dialog()
	check(before == game.exp_state,"Cancel")
	for stages in [false,true]:
		game._replay_levels("ulf",stages,5,CombatLevels.default_progress())
		for step in range(2,7):
			var window = game.power_window
			var buttons = window.find_children("*","Button",true,false)
			check(buttons.size() >= 2,"Choice available")
			buttons[0].pressed.emit()
			await process_frame
		check(not is_instance_valid(game.power_window),"Saved replay")
	check(game.exp_state.bonus_ac == 3 and game.level_progress.heroes.ulf.bonus_ac == 3,"Both modes")
	game._show_selector(false)
	game._open_map(false)
	game.exp_state = Expedition.new_run()
	check(game._prepare_story(4) and game.exp_state.level == 5,"Shortcut prepares chapter four")
	game._show_cheat_chapter(game.exp_state)
	game._enter_map_node(0)
	var transmuted := false
	for trial in 8:
		if game._levy_sword(game.enemies[0]):
			transmuted = true
			check(game._find_matches().is_empty() and not game._find_valid_move().is_empty(),"Tithe is stable")
			break
		game._spawn_wave()
	check(transmuted,"Bell keeper can break a sword attack")
	game.expedition_active = false
	game._open_map(true)
	game.exp_state.last_node = 7
	game.exp_state.completed = [0,2,3,5,6,7]
	Expedition.mark_dialogue_seen(game.exp_state,"jefe_bell")
	game._enter_map_node(9)
	game.exp_wave_idx = 2
	game._spawn_wave()
	check(game.enemies[0].get_meta("enemy_id") == "bell","Boss reached")
	await picture("jefe")
	game._open_quick_help(true)
	await picture("guia")
	game._open_quick_help(false)
	game.expedition_active = false
	game._open_map(true)
	var fork: Dictionary = game.exp_state.duplicate(true)
	fork.last_node = 6
	fork.completed = [0,2,3,5,6]
	for outcome in ["miss","win","skip"]:
		game.exp_state = fork.duplicate(true)
		game._open_node_preview(8)
		if outcome == "miss":
			await picture("decision")
		game._close_node_preview()
		game._enter_map_node(8)
		var coins: int = game.exp_state.gold
		var ink: int = game.exp_state.get("ink",0)
		if outcome == "skip":
			game._on_event_action(1)
			var leave = wheels.actions[3].get_global_rect().get_center()
			wheels.tap(leave)
			check(wheels.leaving and not game.event_resolved,"Confirm skip")
			wheels.tap(wheels.actions[1].get_global_rect().get_center())
			check(not wheels.leaving and not game.event_resolved,"Cancel skip")
			wheels.tap(leave)
			wheels.tap(leave)
			check(game.gold == coins and game.exp_state.ink == ink+2, "Skip coins deliberately")
		else:
			var node := Expedition.current_node(game.exp_state)
			var probe := RandomNumberGenerator.new()
			for seed_value in 200:
				probe.seed = seed_value
				var roll := probe.randi_range(1,20)
				if roll == node.dc - (2 if outcome == "win" else 3):
					game.rng.seed = seed_value
					break
			game._on_event_action()
			await picture(outcome)
			if outcome == "win":
				check(game.gold == coins+node.success_gold and game.exp_state.ink == ink+4,"Exact threshold wins")
			else:
				check(game.gold == coins and game.exp_state.ambush, "One below freezes gems")
		game._on_event_action()
		if outcome == "skip":
			game._enter_map_node(9)
			check(game.mana == 4, "Even a skipped puzzle starts with two extra mana")
	game.queue_free()
	await process_frame
	print("Tides failures ",failures)
	quit(failures)
