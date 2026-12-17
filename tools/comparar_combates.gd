extends SceneTree
## Runs the actual combat scene. Use only a disposable user directory.
var games := 0

func _initialize() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("rr-bench-"):
		printerr("Use tools/comparar_combates.sh to isolate the saves.")
		quit(2)
		return
	call_deferred("_run")


func _run() -> void:
	var cache = load("res://main.tscn").instantiate()
	root.add_child(cache)
	cache.set_process(false)
	cache.sfx.set_muted(true)
	cache._apply_hero(["ulf", "hildur", "theobald", "elowen"][int(OS.get_cmdline_user_args()[0]) / 2])
	var args := OS.get_cmdline_user_args()
	var branch := int(args[0])
	var hero: String = ["ulf", "hildur", "theobald", "elowen"][branch / 2]
	var sub := branch % 2
	var cases := []
	for ch in range(1, 4):
		var nodes := Expedition.chapter_nodes(ch)
		for index in nodes.size():
			if nodes[index].get("type") in ["combate", "elite", "jefe"]:
				cases.append([ch, index])
	for n in range(1, 71):
		cases.append([0, n])
	for entry in cases:
		for hard in [false, true]:
			for policy in ["auto", "attack", "defend", "random"]:
				await battle(hero, sub, entry[0], entry[1], hard, policy)
				games += 1
				if args.size() > 1 and games >= int(args[1]):
					quit()
					return
	quit()


func battle(hero: String, sub: int, chapter: int, index: int, hard: bool, policy: String) -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.title_overlay.hide()
	g.intro_active = false
	g.sfx.set_muted(true)
	g.hard_difficulty = hard
	g.auto_play = true
	g.quiet_mode = true
	g.fast_combat = true
	g.capture_path = "benchmark"
	g.exp_state = Expedition.new_run(hero)
	g.level_progress = CombatLevels.default_progress()
	g._apply_hero(hero)
	var seed_value := 932000 + chapter * 1000 + index
	g.rng.seed = seed_value
	var choices := RandomNumberGenerator.new()
	choices.seed = seed_value
	var lvl := maxi(3, CombatLevels.expected_hero_level(index)) if chapter == 0 else chapter * 2 + 1
	for level in range(2, lvl + 1):
		CombatLevels.apply_hero_levelup(g.level_progress, hero, level, sub if level == 3 else int(level >= 4), "")
	if chapter == 0:
		g._start_procedural_level(index)
	else:
		var h := CombatLevels.get_hero_progress(g.level_progress, hero)
		g.exp_state.merge({"chapter":chapter, "level":lvl, "node_index":index, "bonus_max_hp":h.bonus_hp, "bonus_atk":h.bonus_atk, "bonus_ac":h.bonus_ac, "bonus_damage":h.bonus_dmg, "extra_attack":h.extra_attack}, true)
		Expedition.set_hero_subclass(g.exp_state, hero, h.subclass)
		g.hp = int(Rules.get_hero(hero).hp) + int(h.bonus_hp)
		g.mana = 2
		g._enter_map_node(index)
	var turns := 0
	var casts := [0,0,0,0]
	var blocks := 0
	var reason := "limit"
	for step in 230:
		if g.level_result_panel.visible or g.map_overlay.visible:
			reason = "win"
			break
		if g.cosme_panel.visible:
			reason = "health" if g.hp <= 0 else "moves"
			break
		if g.dying:
			await g._run_death_save()
			continue
		var attacker = null
		for e in g.enemies:
			if e.hp > 0 and e.initiative >= 1.0:
				attacker = e
				break
		if attacker != null:
			var before: int = g.mana
			await g._enemy_act(attacker)
			blocks += int(g.mana < before)
			continue
		if g._alive_target() == null:
			await process_frame
			continue
		turns += 1
		var slot: int = g._auto_power_slot()
		if slot >= 0:
			casts[slot] += 1
		if policy == "auto":
			await g._player_move()
		else:
			var wave: int = g.wave_token
			if slot >= 0:
				await g._activate_rune(slot)
			if wave != g.wave_token or g.level_result_panel.visible or g.map_overlay.visible:
				continue
			var kind := "espada"
			if policy == "defend":
				kind = "pocion" if g.hp * 2 < g.hp_max else ("escudo" if g.guard == 0 else "espada")
			elif policy == "random":
				kind = g.KINDS[choices.randi_range(0, 5)]
			var pair = g._find_valid_move(kind)
			if pair.is_empty():
				await g._shuffle_board()
			else:
				await g._try_swap(pair[0], pair[1])
	print("RUN,", hero, ",", sub, ",", chapter, ",", index, ",", int(hard), ",", policy, ",", reason, ",", g.hp, ",", turns, ",", blocks, ",", casts[0], ",", casts[1], ",", casts[2], ",", casts[3])
	g.queue_free()
	await process_frame
