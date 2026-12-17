extends SceneTree
## Exercise the same entry points that handle a player's power choices.

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.title_overlay.visible = false
	game.sfx.set_muted(true)
	game.rng.seed = 72
	game.hero_level = 5
	game._apply_hero("hildur")
	game.hp = game.hp_max - 2
	game.mana = 5
	await game._activate_rune(0)
	check(game.hp == game.hp_max and game.mana == 2, "Healing is capped at maximum health.")
	await game._activate_rune(1)
	check(game.mana == 2, "Smite cannot charge mana before Guard is consumed.")
	var foe = game.enemies[0]
	game.smite_ready = true
	game.counter_target = foe
	var health: int = foe.hp
	await game._activate_rune(1)
	check(game.mana == 0 and foe.hp <= health - 3 and not game.smite_ready, "Smite hits only after an attacker is available.")
	game._apply_hero("theobald")
	await game._activate_rune(1)
	check(not game.shield_enabled, "The wizard can reserve mana.")
	check(game.rune_costs[1].text == I18n.t("power_state_off"), "The shield button says it is off.")
	var off_border: Color = game.rune_panels[1].get_theme_stylebox("panel").border_color
	game.mana = 0
	await game._activate_rune(1)
	check(game.shield_enabled and game.rune_costs[1].text == I18n.t("shield_low"), "An enabled shield with no mana signals low mana.")
	check(game.rune_panels[1].get_theme_stylebox("panel").border_color != off_border, "The off and on states have different borders.")
	game._apply_hero("ulf")
	check(game.rune_costs[1].text == I18n.t("power_state_off"), "Reckless shows that it starts off.")
	await game._activate_rune(1)
	check(game.rune_costs[1].text == I18n.t("power_state_on"), "Reckless shows that it is on.")
	game._apply_hero("elowen")
	game.mana = 10
	await game._activate_rune(0)
	await game._activate_rune(1)
	health = game.marked_enemy.hp
	await game._track_combo("escudo")
	await game._track_combo("escudo")
	check(game.marked_enemy.hp == health, "Two identical matches cannot complete Thorns.")
	await game._track_combo("mana")
	check(game.marked_enemy.hp < health and not game.prepared.has("espinas"), "Two different voluntary matches fire exactly once.")
	game._apply_hero("ulf")
	game.subclass_rune = Rules.get_subclasses("ulf")[1].rune
	game.hp = 3
	game.mana = 10
	await game._activate_rune(2)
	await game._activate_rune(2)
	check(game.hp == 11 and game.mana == 4, "Recover works twice in the same wave.")
	game.hp = game.hp_max - 1
	await game._activate_rune(2)
	game.mana = 7
	await game._activate_rune(2)
	check(game.hp == game.hp_max and game.mana == 7, "Recover caps healing and costs nothing at full health.")
	game.hero_level = 8
	game.ultimate_rune = Rules.get_ultimate_rune("ulf", "lobo")
	await game._activate_rune(3)
	check(game.mana == 4 and game.prepared.has("resistir"), "The first ultimate receives the level-eight discount.")
	game.ultimate_rune = Rules.get_ultimate_rune("ulf", "berserker")
	game.mana = 10
	var snapshot: int = game.rng.state
	game._practice_power("ulf", game.ultimate_rune)
	game._close_power_dialog()
	check(game.mana == 10 and game.rng.state == snapshot, "Consulting a demonstration leaves combat unchanged.")
	var c := Vector2i(3, 3)
	for cell in [c, c + Vector2i.LEFT, c + Vector2i.RIGHT]:
		game._clear_cell_hazards(cell)
		game.specials.erase(cell)
	game._set_gem_kind(c, "espada")
	game._set_gem_kind(c + Vector2i.LEFT, "oro")
	game._set_gem_kind(c + Vector2i.RIGHT, "mana")
	await game._activate_rune(3)
	game._close_power_dialog()
	check(game.mana == 10 and game.gems[c + Vector2i.LEFT].get_meta("kind") == "oro", "Cancelling a board preview is free.")
	for hero in ["ulf", "hildur", "theobald", "elowen"]:
		var branches := Rules.get_subclasses(hero)
		check(Rules.get_ultimate_rune(hero, branches[0].id).id != Rules.get_ultimate_rune(hero, branches[1].id).id, "Both branches have distinct ultimate powers.")
	for lang in ["es", "en"]:
		I18n.set_lang(lang, false)
		for hid in ["ulf", "hildur", "theobald", "elowen"]:
			var powers: Array = Rules.get_hero(hid).runes
			for branch in Rules.get_subclasses(hid):
				powers.append(branch.rune)
				powers.append(Rules.get_ultimate_rune(hid, branch.id))
			for power in powers:
				var steps: Array = game._example_steps(power)
				check(steps.size() >= 2, "Examples are missing for " + str(power.id))
				for step in steps:
					check(not str(step[0]).begins_with("poder_ejemplo_"), "Example text must be translated.")
				game._practice_power(hid, power)
				await process_frame
				var buttons: Array = game.power_window.find_children("*", "Button", true, false)
				check(buttons.size() == 2, "The player can advance or return to battle.")
				for button in buttons:
					check(button.has_theme_stylebox_override("normal"), "All power actions use the game's buttons.")
				var next: Button = game.power_window.find_child("NextExample", true, false)
				var progress: Label = game.power_window.find_child("ExampleProgress", true, false)
				for i in range(1, steps.size() + 1):
					check(progress.text == I18n.t("power_help_example", [i, steps.size()]), "The example shows the current step.")
					var action := "power_help_first" if i == steps.size() else "power_help_next"
					check(next.text == I18n.t(action), "The next action says what pressing it will do.")
					next.pressed.emit()
				check(progress.text == I18n.t("power_help_example", [1, steps.size()]), "The last step returns to the first.")
				game.power_window.find_child("ClosePowerHelp", true, false).pressed.emit()
				check(not is_instance_valid(game.power_window), "Back closes the example.")
				await process_frame
			game._hero_lesson(hid)
			await process_frame
			var boards: Array = game.power_window.find_children("*", "GridContainer", true, false)
			if not boards.is_empty():
				var grid: GridContainer = boards[0]
				for index in [4, 1, 4, 1]:
					grid.get_child(index).pressed.emit()
				check(grid.get_child(0).disabled, "Two successful moves complete the lesson.")
			else:
				check(false, "Missing practice board.")
			game._close_power_dialog()
			await process_frame
	check(game.mana == 10 and game.rng.state == snapshot, "Examples and practice leave gameplay untouched.")
	game._apply_hero("theobald")
	game.hp = game.hp_max
	game.mana = 8
	game.guard = 0
	foe.set_meta("atk", 100)
	foe.set_meta("dmg_sides", 1)
	foe.set_meta("dmg_bonus", 0)
	for expected in [5, 2]:
		game.rng.seed = 1
		await game._enemy_act(foe)
		check(game.hp == game.hp_max and game.mana == expected, "Each blocked hit costs exactly three mana.")
	game.rng.seed = 1
	await game._enemy_act(foe)
	check(game.hp < game.hp_max and game.mana == 2, "Two mana cannot pay for Shield.")
	game.mana = 3
	game.hp = game.hp_max
	await game._activate_rune(1)
	game.rng.seed = 1
	await game._enemy_act(foe)
	check(game.hp < game.hp_max and game.mana == 3, "Switching Shield off saves mana and allows damage.")
	print("Hero power regression failures: ", failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
