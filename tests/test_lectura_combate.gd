extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.title_overlay.hide()
	game.sfx.set_muted(true)
	game._start_procedural_level(55)
	var goals := CombatLevels.star_targets(game.moves_max,game.hp_max)
	for i in 2:
		var goal := goals[i]
		var tip = game._describe_at(game.moves_badge.get_global_rect().get_center())
		_check(tip[0] == I18n.t("guide_stage") and str(goal.x) in tip[1],"Move help shows star thresholds")
		_check(CombatLevels.calc_stars(goal.x,game.moves_max,goal.y,game.hp_max)==i+2,"Star minimum")
	var cell: Vector2i = game.gems.keys()[0]
	var gem: Sprite2D = game.gems[cell]
	game.traps[cell] = game._make_trap_entry(cell, "escarcha")
	_check(game._frost_absorbs(cell), "The first contact breaks frost.")
	_check(not game.traps.has(cell) and game.gems[cell] == gem, "The same gem stays on the board.")
	_check(game._frost_absorbs(cell), "Cascades in the same move still cannot consume the gem.")
	game.thawed_gems.clear()
	_check(not game._frost_absorbs(cell), "The next move can use the thawed gem.")
	for mark in game.river_marks.duplicate():
		if mark.kind != "gate":
			continue
		var owner: Combatant = mark.owner
		var health: int = owner.hp
		var hero_health: int = game.hp
		mark.remaining = 1
		game._tick_river_marks()
		_check(owner.hp == health and game.hp == hero_health, "The wheel does not deal damage.")
		_check(int(owner.get_meta("river_guard")) == 6, "The wheel protects its named owner.")
		_check(str(Rules.get_enemy(owner.get_meta("enemy_id")).name) in game.roll_history[0], "The log names the owner.")
	game._apply_hero("elowen")
	game.hero_level = 5
	var prey: Combatant = game.enemies[0]
	prey.hp = 120
	prey.hp_max = 120
	game.marked_enemy = prey
	game.mark_left = 3
	game.prepared = {"espinas": true, "flecha_doble": true, "lluvia_flechas": true}
	await game._track_combo("espada")
	_check(game.combo_first == "espada" and prey.hp == 120, "Thorns shows the first gem without firing.")
	await game._track_combo("mana")
	_check(game.combo_first.is_empty() and not game.prepared.has("espinas") and prey.hp <= 118, "A different match fires both arrows at the prey.")
	var log: String = "\n".join(game.roll_history)
	_check("Doble" in log or "Double" in log, "The log identifies the double arrow.")
	_check("Lluvia" in log or "Rain" in log, "The log identifies the rain arrows.")
	for message in [
		"Espinas ha registrado tu primera combinación. Une otro tipo de gema para disparar al Guardián del canal.",
		"Thorns recorded your first match. Match another gem type to shoot the Canal Keeper.",
	]:
		game._record_roll(message)
		await process_frame
		_check(game.log_label.get_line_count() <= 2, "The combat sentence fits in the ribbon.")
		_check(game.log_label.size.x + game.log_label.position.x <= game.log_label.get_parent().size.x, "The ribbon label stays inside its panel.")
		_check(str(game.log_drawer_text.text).begins_with(message), "The drawer keeps the full sentence.")
	game._apply_hero("theobald")
	game.hero_subclass = "evocador"
	for level in [6, 7, 8, 4]:
		game._open_levelup(level)
		_check(game.levelup_opt_b_title.get_parent().visible == (level == 4), "Only real choices have a second button.")
	game.levelup_panel.hide()
	var other: Vector2i = game.gems.keys()[1]
	game._mark_ember(cell)
	game._swap_cell_data(cell, other)
	_check(game.gems[other].has_node("EmberBadge"), "The badge follows the marked sprite.")
	var sources = game._show_sources([other, cell], [other])
	var original = game.gems[other].texture
	game._set_gem_kind(other, "mana" if game.gems[other].get_meta("kind") != "mana" else "espada")
	_check(sources.z_index > game.gems_layer.z_index and sources.get_child(0).get_child(0).texture == original, "Refill cannot hide or replace the roll source.")
	sources.queue_free()
	game.traps[other] = game._make_trap_entry(other, "escarcha")
	await game._detonate_ember([other])
	_check(game.ember_gem == game.gems[other], "Ice prevents Ember from firing.")
	game._frost_absorbs(other)
	game.thawed_gems.clear()
	for foe in game.enemies:
		foe.hp = 80
		foe.set_river_protection(0)
	await game._detonate_ember([other])
	_check(game.ember_gem == null, "Ember is spent.")
	await game._detonate_ember([other])
	for foe in game.enemies:
		_check(foe.hp >= 72 and foe.hp <= 77, "Ember hits each enemy exactly once.")
	game.expedition_active = true
	game.exp_state = Expedition.new_run("theobald")
	for chapter in [1, 2, 3]:
		game.exp_state.chapter = chapter
		_check(game._gate_guard() == (12 if chapter == 3 else 6), "Only the mill campaign doubles gate protection.")
	game._enter_dying()
	game.rng.seed = 31
	await game._run_death_save()
	_check(game.fx._combat_cues.has("death_save"), "Death saves explain the result.")
	await _check_stage_win_at_zero_hp(game)
	game.queue_free()
	await process_frame
	if failures == 0:
		print("ALL COMBAT READABILITY TESTS PASSED")
	quit(0 if failures == 0 else 1)


func _check_stage_win_at_zero_hp(game) -> void:
	game._start_procedural_level(1)
	game.hp = 0
	game._enter_dying()
	game.death_failures = 2
	var probe := RandomNumberGenerator.new()
	for seed_value in 100:
		probe.seed = seed_value
		if int(Rules.resolve_death_save(probe).failures) > 0:
			game.rng.seed = seed_value
			break
	for enemy in game.enemies:
		enemy.hp = 0
	await game._victory()
	await game._after_player_turn()
	_check(game.level_result_panel.visible and not game.cosme_panel.visible, "A final blow at 0 HP only shows victory.")
	_check(CombatLevels.get_level_fails(game.level_progress, 1) == 0, "A win at 0 HP does not count as a defeat.")
	game.level_result_panel.hide()
	game.level_result_dim.hide()
	game._start_procedural_level(2)
	_check(game.hp == game.hp_max and not game.dying, "The next stage starts at full health outside death saves.")
	_check(game.death_failures == 0 and not game.death_box.visible and not game.arena_dim.visible, "The next stage clears the old death-save UI.")
	_check(not game.cosme_panel.visible and game._alive_target() != null, "The next stage starts with a live enemy and no retry prompt.")
