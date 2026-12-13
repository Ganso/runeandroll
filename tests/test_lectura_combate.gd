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
	game.queue_free()
	await process_frame
	if failures == 0:
		print("ALL COMBAT READABILITY TESTS PASSED")
	quit(0 if failures == 0 else 1)
