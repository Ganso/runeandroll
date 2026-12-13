extends SceneTree
## Runs real stage battles in a disposable profile. Launch through comparar_heroes.sh.

var game: Node
var frames := 0

func _init() -> void:
	call_deferred("_run")

func _process(_delta: float) -> bool:
	Engine.time_scale = 16.0
	frames += 1
	return false

func _run() -> void:
	if OS.get_environment("RR_TEST_PROFILE") == "" or OS.get_environment("XDG_DATA_HOME") != OS.get_environment("RR_TEST_PROFILE"):
		push_error("Use tools/comparar_heroes.sh to isolate the game's saves.")
		quit(1)
		return
	var samples := 3
	var stage := 1
	var first_seed := 1000
	var branch := 0
	var hard := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--semillas="):
			samples = maxi(1, int(arg.get_slice("=", 1)))
		elif arg.begins_with("--fase="):
			stage = clampi(int(arg.get_slice("=", 1)), 1, 1000)
		elif arg.begins_with("--semilla-inicial="):
			first_seed = int(arg.get_slice("=", 1))
		elif arg.begins_with("--rama="):
			branch = clampi(int(arg.get_slice("=", 1)), 1, 2) - 1
		elif arg == "--dificil":
			hard = true
	print("# Rama %d. Dificultad %s." % [branch + 1, "Difícil" if hard else "Normal"])
	print("fase,semilla,heroe,victoria,turnos,salud")
	for sample in samples:
		for hid in ["ulf", "hildur", "theobald", "elowen"]:
			seed(first_seed + sample)
			game = load("res://main.tscn").instantiate()
			root.add_child(game)
			await process_frame
			game.set_process(false)
			game.title_overlay.visible = false
			game.level_progress = CombatLevels.default_progress()
			game.sfx.set_muted(true)
			game._apply_hero(hid)
			game.hard_difficulty = hard
			var lvl := CombatLevels.expected_hero_level(stage)
			for n in range(2, lvl + 1):
				CombatLevels.apply_hero_levelup(game.level_progress, hid, n, branch if n == 3 else 0, "")
			CombatLevels.add_hero_xp(game.level_progress, hid, CombatLevels.LEVEL_XP[lvl])
			game.rng.seed = first_seed + sample
			game._start_procedural_level(stage)
			var turns := 0
			while turns < game.moves_max and not game.level_result_panel.visible and not game.cosme_panel.visible:
				if game.pending_levelup > game.hero_level:
					game._open_levelup(game.pending_levelup)
					game._apply_levelup(branch if game.pending_levelup == 3 else 0)
				if game.dying:
					var recovery: Array = game._find_valid_move("pocion")
					if recovery.is_empty():
						await game._shuffle_board()
						continue
					await game._try_swap(recovery[0], recovery[1])
				else:
					await game._player_move()
				turns += 1
				if game.level_result_panel.visible or game.cosme_panel.visible:
					break
				for foe in game.enemies:
					if game.cosme_panel.visible or game.dying:
						break
					if foe.hp > 0 and foe.initiative >= 1.0:
						await game._enemy_act(foe)
			print("%d,%d,%s,%d,%d,%d" % [stage, first_seed + sample, hid, int(game.level_result_panel.visible), turns, game.hp])
			game.queue_free()
			await process_frame
	Engine.time_scale = 1.0
	quit(0)
