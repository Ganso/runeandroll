extends SceneTree

var game: Node
var random := RandomNumberGenerator.new()


func _initialize() -> void:
	call_deferred("_run")


func _legal_moves() -> Array:
	var choices: Array = []
	for a in game.gems:
		if game.traps.get(a, {}).get("kind") == "telarana":
			continue
		for direction in [Vector2i.RIGHT, Vector2i.DOWN]:
			var b: Vector2i = a + direction
			if not game.gems.has(b) or game.traps.get(b, {}).get("kind") == "telarana":
				continue
			var first: String = game.gems[a].get_meta("kind")
			var second: String = game.gems[b].get_meta("kind")
			if first == second:
				continue
			game.gems[a].set_meta("kind", second)
			game.gems[b].set_meta("kind", first)
			var matches: Array = game._find_matches()
			game.gems[a].set_meta("kind", first)
			game.gems[b].set_meta("kind", second)
			if not matches.is_empty():
				choices.append([[a, b], game._active_match_kind(matches)])
	return choices


func _pick(planned: bool) -> Array:
	var choices := _legal_moves()
	if choices.is_empty():
		return []
	if not planned:
		return choices[random.randi_range(0, choices.size() - 1)][0]
	for mark in game.river_marks:
		if mark.kind == "gate" and mark.remaining == 1:
			var response: Array = game._find_valid_move("", mark.cell)
			if not response.is_empty():
				return response
	var preference := ["pocion", "escudo"] if game.hp * 3 < game.hp_max else ["espada", "mana"]
	if game.mana < 4 and game.hp * 3 >= game.hp_max:
		preference = ["mana", "espada"]
	for kind in preference:
		for choice in choices:
			if choice[1] == kind and choice[1] != game.combo_first:
				return choice[0]
	return choices[0][0]


func _run() -> void:
	Engine.time_scale = 18.0
	print("capitulo,semilla,planifica,turnos,pg_final,resultado")
	for chapter in [1, 2, 3]:
		var node := Expedition.chapter_nodes(chapter).size() - 1
		for sample in [31, 67]:
			for planned in [false, true]:
				random.seed = sample
				game = load("res://main.tscn").instantiate()
				root.add_child(game)
				await process_frame
				game.set_process(false)
				game.title_overlay.hide()
				game.sfx.set_muted(true)
				game.hard_difficulty = false
				game.quiet_mode = true
				game.rng.seed = sample
				var state := Expedition.new_run("elowen")
				state.merge({"chapter": chapter, "level": 5, "xp": Rules.LEVEL_XP[5], "hp": 30, "bonus_max_hp": 11, "bonus_atk": 1, "bonus_damage": 1, "extra_attack": true, "last_node": node - 1, "seen_dialogues": ["jefe_rasca", "jefe_morduk", "jefe_wheel", "victoria_cap1", "victoria_cap2", "victoria_cap3", "intro_historia"]}, true)
				Expedition.set_hero_subclass(state, "elowen", "cazadora")
				game.exp_state = state
				game._enter_map_node(node)
				assert(Expedition.current_node(game.exp_state).get("type") == "jefe")
				var turns := 0
				while turns < 85 and not game.map_overlay.visible and not game.cosme_panel.visible:
					if planned and not game.dying:
						for slot in [0, 1, 2, 3]:
							if slot == 0 and is_instance_valid(game.marked_enemy) and game.marked_enemy.hp > 0 and game.mark_left > 0:
								continue
							var power: Dictionary = game.ultimate_rune if slot == 3 else (game.subclass_rune if slot == 2 else Rules.get_hero("elowen").runes[slot])
							if power.is_empty() or not game._power_block(power).is_empty():
								continue
							var cost: int = game._power_cost(power, slot)
							if game.mana >= cost:
								await game._activate_rune(slot)
					var pair := _pick(planned)
					if pair.is_empty():
						await game._shuffle_board()
					else:
						await game._try_swap(pair[0], pair[1])
					turns += 1
					if game.map_overlay.visible or game.cosme_panel.visible:
						break
					for foe in game.enemies:
						if foe.hp > 0 and foe.initiative >= 1.0 and not game.dying:
							await game._enemy_act(foe)
				print("%d,%d,%d,%d,%d,%s" % [chapter, sample, int(planned), turns, game.hp, "victoria" if game.map_overlay.visible else ("derrota" if game.cosme_panel.visible else "límite")])
				game.queue_free()
				await process_frame
	Engine.time_scale = 1.0
	quit()
