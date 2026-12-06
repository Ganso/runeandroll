extends SceneTree
## End-to-end automated verification of the 8-step guided tutorial across all 4 heroes.
## Instantiates main.tscn headless, plays every guided move + combat to completion,
## and asserts board integrity, enemy visibility, power-ups, runes, level-up, and Rasca.

const HEROES := ["ulf", "hildur", "theobald", "elowen"]
const SEEDS := [11, 22, 33, 44]


func _init() -> void:
	call_deferred("_run_all")


func _fail(msg: String) -> void:
	push_error("TUTORIAL E2E FAIL: " + msg)
	Engine.time_scale = 1.0
	quit(1)


func _wait_idle(game: Node, max_frames := 1800) -> bool:
	var frames := 0
	while frames < max_frames:
		Engine.time_scale = 16.0
		await process_frame
		frames += 1
		if game.levelup_panel.visible:
			return true
		if not game.busy and not game.celebrating:
			return true
	return false


func _pick_best_move(game: Node) -> Array:
	# Prefer tapping an active special, then a sword match, then any valid swap.
	for sc in game.specials.keys():
		if game.gems.has(sc) and not (game.traps.has(sc) and game.traps[sc]["kind"] == "telarana"):
			return ["tap", sc]
	var fallback: Array = []
	for y in 8:
		for x in 8:
			var a := Vector2i(x, y)
			if not game.gems.has(a) or (game.traps.has(a) and game.traps[a]["kind"] == "telarana"):
				continue
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + dir
				if not game.gems.has(b) or (game.traps.has(b) and game.traps[b]["kind"] == "telarana"):
					continue
				if game.specials.has(a) or game.specials.has(b):
					return ["swap", a, b]
				var ka: String = game.gems[a].get_meta("kind")
				var kb: String = game.gems[b].get_meta("kind")
				if ka == kb:
					continue
				game.gems[a].set_meta("kind", kb)
				game.gems[b].set_meta("kind", ka)
				var runs: Array = game._find_matches()
				game.gems[a].set_meta("kind", ka)
				game.gems[b].set_meta("kind", kb)
				if not runs.is_empty():
					for r in runs:
						if str(r["kind"]) == "espada":
							return ["swap", a, b]
					if fallback.is_empty():
						fallback = ["swap", a, b]
	return fallback


func _run_all() -> void:
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		_fail("Could not load res://main.tscn")
		return
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame
	game.title_overlay.visible = false
	game.map_overlay.visible = false
	game.selector_overlay.visible = false
	game.sfx.set_muted(true)

	var total_steps := BoardShapes.tutorial_steps().size()
	if total_steps != 9:
		_fail("Expected 9 tutorial steps, got %d" % total_steps)
		return

	for hi in HEROES.size():
		var hid: String = HEROES[hi]
		var s: int = SEEDS[hi]
		game.rng.seed = s
		seed(s)
		game._apply_hero(hid)
		game._start_tutorial_intro()
		await process_frame
		if not game.tut_card_panel.visible or not game.tut_card_is_intro:
			_fail("[%s] Intro RPG card did not open on _start_tutorial_intro()" % hid)
			return
		game._on_tut_card_ok()
		await process_frame

		for step_num in range(1, total_steps + 1):
			var st := BoardShapes.tutorial_step(step_num)
			if not game.tutorial_active or game.tutorial_step != step_num:
				_fail("[%s] Expected tutorial step %d, got active=%s step=%d" % [hid, step_num, str(game.tutorial_active), game.tutorial_step])
				return

			# 1. Verify zero initial matches on the board.
			var init_runs: Array = game._find_matches()
			if not init_runs.is_empty():
				_fail("[%s step %d] Board started with %d pre-existing matches" % [hid, step_num, init_runs.size()])
				return

			# 2. Verify all roster enemies are visible and alive (and Step 8 is Rasca).
			var roster: Array = st.get("enemigos", ["goblin"])
			var visible_alive := 0
			var found_rasca := false
			for ei in roster.size():
				var foe = game.enemies[ei]
				if not foe.visible or foe.hp <= 0:
					_fail("[%s step %d] Enemy %d (%s) not visible/alive (visible=%s hp=%d)" % [hid, step_num, ei, str(roster[ei]), str(foe.visible), foe.hp])
					return
				if str(foe.get_meta("enemy_id", "")) == "rasca":
					found_rasca = true
				visible_alive += 1
			if step_num == 9:
				if not found_rasca:
					_fail("[%s step 9] Boss Rasca did not spawn!" % hid)
					return
				if game.enemies[0].hp_max < 36:
					_fail("[%s step 9] Expected Rasca hp_max >= 36, got %d" % [hid, game.enemies[0].hp_max])
					return
			if step_num == 8:
				if not game.dying or not game.death_box.visible:
					_fail("[%s step 8] Expected hero to start dying with death_box visible!" % hid)
					return

			# 3. Execute every guided action in order.
			var guia: Array = st.get("guia", [])
			for gi in guia.size():
				if game.guide_idx != gi:
					_fail("[%s step %d] Expected guide_idx=%d, got %d" % [hid, step_num, gi, game.guide_idx])
					return
				var tgt: Array = game._current_guide_targets()
				if tgt.is_empty():
					_fail("[%s step %d guide %d] Empty guide targets!" % [hid, step_num, gi])
					return
				var kind_t := str(tgt[0])
				if kind_t == "card":
					if not game.tut_card_panel.visible:
						_fail("[%s step %d guide %d] Tutorial card did not open!" % [hid, step_num, gi])
						return
					if step_num == 6:
						var r0_name: String = str(Rules.get_hero(hid)["runes"][0]["name"])
						var r1_name: String = str(Rules.get_hero(hid)["runes"][1]["name"])
						if not game.tut_card_body.text.contains(r0_name) or not game.tut_card_body.text.contains(r1_name):
							_fail("[%s step 6] Rune card missing hero rune names (%s, %s)" % [hid, r0_name, r1_name])
							return
					if step_num == 5 and bool(guia[gi].get("soltar_bomba", false)):
						if game.bombs.is_empty():
							_fail("[%s step 5] Expected Artificer bomb on board for bomb card!" % hid)
							return
					game._on_tut_card_ok()
					await process_frame
					continue
				if kind_t == "swap":
					var a: Vector2i = tgt[1]
					var b: Vector2i = tgt[2]
					if not game._guide_allows_swap(a, b):
						_fail("[%s step %d guide %d] _guide_allows_swap rejected its own target" % [hid, step_num, gi])
						return
					game._try_swap(a, b)
				elif kind_t == "tap":
					var c: Vector2i = tgt[1]
					if not game.specials.has(c):
						_fail("[%s step %d guide %d] Expected special at %s, none found" % [hid, step_num, gi, str(c)])
						return
					if not game._guide_allows_special_tap(c):
						_fail("[%s step %d guide %d] _guide_allows_special_tap rejected its own target" % [hid, step_num, gi])
						return
					game._trigger_special(c)
				elif kind_t == "rune":
					var slot := int(tgt[1])
					if not game._guide_allows_rune(slot):
						_fail("[%s step %d] _guide_allows_rune rejected slot %d" % [hid, step_num, slot])
						return
					game._activate_rune(slot)
				else:
					_fail("[%s step %d guide %d] Unknown guide target kind: %s" % [hid, step_num, gi, kind_t])
					return

				if not await _wait_idle(game):
					_fail("[%s step %d guide %d] Timed out waiting for idle" % [hid, step_num, gi])
					return

				if step_num == 5 and bool(guia[gi].get("desactivar_bomba", false)):
					if not game.bombs.is_empty():
						_fail("[%s step 5] Guided bomb defusal did not clear the bomb!" % hid)
						return
				if step_num == 8 and kind_t == "swap":
					if game.dying or game.hp <= 0:
						_fail("[%s step 8] Guided Potion match did not revive hero! (dying=%s hp=%d)" % [hid, str(game.dying), game.hp])
						return

				# If another guided action remains in this step, at least one visible enemy MUST still be alive!
				if gi < guia.size() - 1:
					var alive_vis := 0
					for foe in game.enemies:
						if foe.visible and foe.hp > 0:
							alive_vis += 1
					if alive_vis == 0 or game.tutorial_step != step_num:
						_fail("[%s step %d guide %d] Enemy died before testing forged power-up/rune!" % [hid, step_num, gi])
						return

			# 4. On Step 7, verify Level-Up triggered and apply choice!
			if step_num == 7:
				if game.pending_levelup < 2 and not game.levelup_panel.visible:
					_fail("[%s step 7] Expected Level-Up to trigger (xp=%d, lvl=%d, pending=%d)" % [hid, game.xp, game.hero_level, game.pending_levelup])
					return
				if not game.levelup_panel.visible:
					await process_frame
					await process_frame
				if not game.levelup_panel.visible:
					_fail("[%s step 7] levelup_panel did not open!" % hid)
					return
				game._apply_levelup(0)
				await process_frame
				if game.hero_level < 2:
					_fail("[%s step 7] hero_level did not reach 2 after _apply_levelup" % hid)
					return

			# 5. After all guided steps, board must NOT be dimmed by guide_dim_rects.
			if game.tutorial_active and game.tutorial_step == step_num and game.guide_idx >= guia.size():
				if not game.guide_dim_rects.is_empty():
					_fail("[%s step %d] Board remained dimmed after guided steps finished (%d rects)" % [hid, step_num, game.guide_dim_rects.size()])
					return

			# 6. Finish combat on this step cleanly.
			var turns := 0
			while game.tutorial_active and game.tutorial_step == step_num and turns < 60:
				if game.levelup_panel.visible:
					game._apply_levelup(0)
					await process_frame
					continue
				if game.cosme_panel.visible:
					game._retry_combat()
					await process_frame
					continue
				if game.busy or game.celebrating:
					if not await _wait_idle(game):
						_fail("[%s step %d] Hung during free combat" % [hid, step_num])
						return
					continue
				# Keep hero alive during automated combat stress test so RNG doesn't flake.
				if game.hp < game.hp_max / 2:
					game.hp = game.hp_max
				var mv := _pick_best_move(game)
				if mv.is_empty():
					game._shuffle_board()
					if not await _wait_idle(game):
						_fail("[%s step %d] Hung during shuffle" % [hid, step_num])
						return
					continue
				if str(mv[0]) == "tap":
					game._trigger_special(mv[1])
				else:
					game._try_swap(mv[1], mv[2])
				turns += 1
				if not await _wait_idle(game):
					_fail("[%s step %d] Hung after move %d" % [hid, step_num, turns])
					return
				# Ensure no invisible living enemies exist.
				for foe in game.enemies:
					if foe.hp > 0 and not foe.visible:
						_fail("[%s step %d] Invisible living enemy detected!" % [hid, step_num])
						return

			# Wait for victory celebration to advance to next step or finish tutorial.
			var wait_v := 0
			while game.tutorial_active and game.tutorial_step == step_num and wait_v < 600:
				Engine.time_scale = 16.0
				await process_frame
				wait_v += 1
			if game.tutorial_active and game.tutorial_step == step_num:
				_fail("[%s step %d] Failed to complete step within %d turns" % [hid, step_num, turns])
				return

		# Verify tutorial finished cleanly after Step 8!
		if game.tutorial_active:
			_fail("[%s] Tutorial still active after Step 8!" % hid)
			return
		if not bool(game.exp_state.get("tutorial_done", false)):
			_fail("[%s] exp_state.tutorial_done not set after tutorial completion!" % hid)
			return
		if game.guide_overlay.visible:
			_fail("[%s] guide_overlay still visible after tutorial completion!" % hid)
			return
		print("PASS: Hero '%s' (seed %d) completed all %d tutorial steps cleanly!" % [hid, s, total_steps])

	Engine.time_scale = 1.0
	print("ALL TUTORIAL E2E PASSES SUCCEEDED (%d heroes x %d steps)" % [HEROES.size(), total_steps])
	quit(0)
