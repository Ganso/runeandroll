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
	game._apply_hero("elowen")
	game.hero_level = 5
	game.hero_subclass = "cazadora"
	game.subclass_rune = Rules.get_subclasses("elowen")[0].rune
	game.ultimate_rune = Rules.get_ultimate_rune("elowen", "cazadora")
	game.mana = 10
	game._refresh_header()
	var slots: Array = Rules.get_hero("elowen").runes + [game.subclass_rune, game.ultimate_rune]
	for slot in [1, 2, 3]:
		_check(not game._power_block(slots[slot]).is_empty(), "Each dependent power requires Mark.")
		_check(game.rune_icons[slot].modulate.r < 0.6, "Each dependent icon is visibly dimmed.")
		await game._activate_rune(slot, true)
	_check(game.prepared.is_empty(), "Blocked powers cannot be prepared even when free.")
	game._select_target(0)
	await game._activate_rune(0)
	var prey: Combatant = game.marked_enemy
	_check(prey == game.enemies[0] and game.mark_left == 3 and prey._mark_badge.visible, "The active target shows three turns.")
	game._select_target(1)
	var mana_after_mark: int = game.mana
	await game._activate_rune(0)
	_check(game.marked_enemy == prey and game.mana == mana_after_mark, "Mark cannot be moved or bought again while active.")
	for slot in [2, 3]:
		_check(game.rune_icons[slot].modulate.r < 0.6, "Support powers stay dim until Thorns is active.")
		await game._activate_rune(slot, true)
	_check(game.prepared.is_empty(), "Mark by itself cannot unlock support powers.")
	game._tick_mark()
	game._tick_mark()
	_check(game.mark_left == 1, "The original mark is on its last move.")
	await game._activate_rune(1)
	_check(game.mark_left == 3 and "3" in prey._mark_badge.text, "Activating Thorns renews the same mark and badge.")
	_check(game.rune_icons[2].modulate.r >= 0.6 and game.rune_icons[3].modulate.r >= 0.6, "Support powers are bright when Thorns is active and mana is sufficient.")
	await game._activate_rune(2)
	_check(game.prepared.has("espinas") and game.prepared.has("flecha_doble") and game._power_block(slots[3]).is_empty(), "A support power can still lack mana even when its prerequisites are met.")
	game._tick_mark()
	game._tick_mark()
	_check(game.mark_left == 1 and game.combo_first.is_empty(), "A previously prepared sequence can reach the last move.")
	var health_before: int = prey.hp
	await game._track_combo("escudo")
	_check(game.mark_left == 2, "Starting on the last move reserves one more move.")
	await game._after_player_turn()
	_check(game.mark_left == 1 and game.prepared.has("espinas"), "The first match no longer expires the sequence.")
	await game._track_combo("mana")
	_check(prey.hp < health_before, "The second match fires on the reserved move.")
	_check(game._mark_available() and not game.prepared.has("espinas"), "Completing Thorns does not consume all remaining Mark turns.")
	_check(game.rune_icons[2].modulate.r < 0.6 and game.rune_icons[3].modulate.r < 0.6, "Support powers dim again after the sequence, even while Mark still exists.")
	await game._after_player_turn()
	_check(game.marked_enemy == null and not prey._mark_badge.visible and game.prepared.is_empty(), "Expiration clears the badge and dependent preparations.")
	game.mana = 10
	await game._activate_rune(0)
	_check(game.marked_enemy == game.enemies[1], "A different enemy can be marked after expiry.")
	var next_prey: Combatant = game.marked_enemy
	next_prey.damage(next_prey.hp)
	await game._defeat(next_prey)
	_check(game.marked_enemy == null and not next_prey._mark_badge.visible, "Defeat clears the mark immediately.")

	game._apply_hero("hildur")
	game.subclass_rune = Rules.get_subclasses("hildur")[0].rune
	game.ultimate_rune = Rules.get_ultimate_rune("hildur", "vengadora")
	game.mana = 10
	game._refresh_header()
	for slot in [1, 2, 3]:
		_check(game.rune_icons[slot].modulate.r < 0.6, "Smite and its upgrades are dim without a response.")
	game.counter_target = prey
	game.smite_ready = true
	await game._activate_rune(2)
	await game._activate_rune(3)
	_check(game.prepared.has("luz_abrasadora") and game.prepared.has("aura_solar"), "The upgrades unlock when Smite is ready.")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("ALL POWER DEPENDENCY TESTS PASSED")
	quit(0 if failures == 0 else 1)
