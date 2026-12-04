extends SceneTree


func _init() -> void:
	# 1) Determinism check across representative levels (1-based).
	for n in [1, 5, 7, 10, 15, 20, 30, 60]:
		var a := CombatLevels.generate(n)
		var b := CombatLevels.generate(n)
		if JSON.stringify(a) != JSON.stringify(b):
			push_error("Non-deterministic level %d" % n)
			quit(1)
			return

	# 2) Consecutive shape check + boss Rasca check on every 10th level (10, 20, 30, 40, 50, 60).
	var prev_shape := ""
	for n in range(1, 61):
		var lvl := CombatLevels.generate(n)
		if str(lvl["shape"]) == prev_shape:
			push_error("Consecutive repeated shape at level %d: %s" % [n, prev_shape])
			quit(1)
			return
		prev_shape = str(lvl["shape"])
		if (n - 1) % 10 == 9:
			if str(lvl["tag"]) != "jefe" or str(lvl["enemies"][0]["id"]) != "rasca":
				push_error("Missing Rasca boss at level %d" % n)
				quit(1)
				return

	# 3) Star calculation & progression state checks.
	if CombatLevels.calc_stars(8, 20, 16, 20) != 3:
		push_error("Expected 3 stars")
		quit(1)
		return
	if CombatLevels.calc_stars(4, 20, 10, 20) != 2:
		push_error("Expected 2 stars")
		quit(1)
		return
	if CombatLevels.calc_stars(1, 20, 3, 20) != 1:
		push_error("Expected 1 star")
		quit(1)
		return

	var st := CombatLevels.default_progress()
	CombatLevels.record_victory(st, 1, 2)
	CombatLevels.record_victory(st, 1, 1)
	if int(st["stars"]["1"]) != 2 or int(st["unlocked_until"]) != 2 or CombatLevels.total_stars(st) != 2:
		push_error("Progress tracking mismatch: " + str(st))
		quit(1)
		return

	# 4) Migration v1 (9-based) -> v2 (1-based) and save/load round-trip.
	var v1 := {"unlocked_until": 39, "stars": {"9": 3, "38": 2}}
	var v2 := CombatLevels.migrate_progress(v1)
	if int(v2.get("v", 0)) != 2 or int(v2.get("unlocked_until", 0)) != 31 or int(v2["stars"].get("1", 0)) != 3 or int(v2["stars"].get("30", 0)) != 2:
		push_error("Migration v1->v2 mismatch: " + str(v2))
		quit(1)
		return

	var tmp_path := "user://test_niveles_tmp.json"
	if not CombatLevels.save_progress(v2, tmp_path):
		push_error("Failed to save progress to " + tmp_path)
		quit(1)
		return
	var loaded := CombatLevels.load_progress(tmp_path)
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if int(loaded.get("unlocked_until", 0)) != 31 or int(loaded.get("stars", {}).get("30", 0)) != 2:
		push_error("Load round-trip mismatch: " + str(loaded))
		quit(1)
		return

	# 5) Combat Levels shop & reset_progress checks.
	var sh_state := CombatLevels.default_progress()
	sh_state["gold"] = 100
	var cat := CombatLevels.shop_catalog(sh_state)
	if cat.size() != 4:
		push_error("Expected 4 shop items, got %d" % cat.size())
		quit(1)
		return
	var r1 := CombatLevels.buy_shop_item(sh_state, "hp", tmp_path)
	if not bool(r1["ok"]) or int(sh_state["gold"]) != 60 or int(sh_state["shop"]["bonus_hp"]) != 2:
		push_error("Shop hp purchase mismatch: " + str(r1) + " state=" + str(sh_state))
		quit(1)
		return
	var r2 := CombatLevels.buy_shop_item(sh_state, "dmg", tmp_path)
	if not bool(r2["ok"]) or int(sh_state["gold"]) != 0 or int(sh_state["shop"]["bonus_dmg"]) != 1:
		push_error("Shop dmg purchase mismatch: " + str(r2) + " state=" + str(sh_state))
		quit(1)
		return
	var r3 := CombatLevels.buy_shop_item(sh_state, "moves", tmp_path)
	if bool(r3["ok"]):
		push_error("Expected insufficient gold failure")
		quit(1)
		return
	var rst := CombatLevels.reset_progress(tmp_path)
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if int(rst["unlocked_until"]) != 1 or int(rst["gold"]) != 0 or int(rst["shop"]["bonus_hp"]) != 0:
		push_error("reset_progress mismatch: " + str(rst))
		quit(1)
		return

	print("ALL COMBAT LEVELS TESTS PASSED (levels 1..60, 6 episodes, v2 migration, shop, reset)")
	quit(0)
