extends SceneTree
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, what: String) -> void:
	if not condition:
		failures += 1
		push_error(what)


func _run() -> void:
	var path := "user://recovery_%d.json" % OS.get_process_id()
	for story in [true, false]:
		var data := Expedition.new_run() if story else CombatLevels.default_progress()
		for value in [53, 61]:
			data.gold = value
			check(Expedition.save_state(data, path) if story else CombatLevels.save_progress(data, path), "Can save")
		var unfinished := FileAccess.open(path + ".tmp", FileAccess.WRITE)
		unfinished.store_string("{")
		unfinished.close()
		var intact := Expedition.load_state(path) if story else CombatLevels.load_progress(path)
		check(intact.gold == 61, "Interrupted write preserves last save")
		var broken := FileAccess.open(path, FileAccess.WRITE)
		broken.store_string("{")
		broken.close()
		var fallback := Expedition.load_state(path) if story else CombatLevels.load_progress(path)
		check(fallback.gold == 53, "Corrupt save restores previous progress")
		Expedition.clear_save(path)
		check(not FileAccess.file_exists(path + ".bak"), "Reset removes backup")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.title_overlay.hide()
	game.set_process(false)
	game.sfx.set_muted(true)
	game.intro_active = false
	game._apply_hero("theobald")
	game.hp = 5
	game.mana = 4
	game._refresh_header()
	check(game._auto_power_slot() == -1, "Save mana at low health")
	check(game.rune_costs[1].text == I18n.t("shield_ready"), "Shield can block")
	game.mana = 5
	check(game._auto_power_slot() == 0, "Surplus can buy Missile")
	game._apply_hero_damage(3, "Goblin")
	game._heal_with(4, "Potion")
	game._show_help_at(Vector2(170, 23))
	check("Goblin" in game.help_body.text and "Potion" in game.help_body.text, "Health history identifies causes")
	game._back()
	game._open_pause(true)
	game._open_quick_help(true)
	game._back()
	check(game.pause_panel.visible and not game.quick_help_panel.visible, "Back closes only top window")
	game._back()
	game._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(game.pause_panel.visible, "Backgrounding pauses idle combat")
	game._back()
	game.fast_combat = true
	game._set_busy(true)
	check(Engine.time_scale == 2, "Combat animation boost")
	game._set_busy(false)
	check(Engine.time_scale == 1, "Normal clock restored")
	game._apply_hero("ulf")
	game.hero_subclass = "lobo"
	game.mana = 3
	game.hp = 6
	check(game._auto_power_slot() == 2, "Recover before Rage")
	game._apply_hero("hildur")
	check(game._preferred_gem() == "escudo", "Build Guard")
	game._apply_hero("elowen")
	var original := {}
	for cell in game.gems:
		original[cell] = game.gems[cell].get_meta("kind")
	game._combo_options()
	for cell in game.gems:
		check(original[cell] == game.gems[cell].get_meta("kind"), "Planning preserves board")
	game.queue_free()
	await process_frame
	print("Polish failures: ", failures)
	quit(int(failures > 0))
