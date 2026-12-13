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
	for n in range(1, 72):
		var lvl := CombatLevels.generate(n)
		if str(lvl["shape"]) == prev_shape:
			push_error("Consecutive repeated shape at level %d: %s" % [n, prev_shape])
			quit(1)
			return
		prev_shape = str(lvl["shape"])
		if (n - 1) % 10 == 9:
			if str(lvl["tag"]) != "jefe" or not (str(lvl["enemies"][0]["id"]) in ["rasca", "caballero_cripta", "morduk", "wheel"]):
				push_error("Missing Boss at level %d: %s" % [n, str(lvl["enemies"][0]["id"])])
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

	# 4) Migration v1 (9-based) -> v4 and v2 -> v4, plus save/load round-trip.
	var v1 := {"unlocked_until": 39, "stars": {"9": 3, "38": 2}}
	var v4_from_v1 := CombatLevels.migrate_progress(v1)
	if int(v4_from_v1.get("v", 0)) != 4 or int(v4_from_v1.get("unlocked_until", 0)) != 31 or int(v4_from_v1["stars"].get("1", 0)) != 3 or int(v4_from_v1["stars"].get("30", 0)) != 2:
		push_error("Migration v1->v4 mismatch: " + str(v4_from_v1))
		quit(1)
		return
	var retro_ulf := CombatLevels.get_hero_progress(v4_from_v1, "ulf")
	if int(retro_ulf["xp"]) != 5250 or int(retro_ulf["level"]) != 1:
		push_error("Retroactive XP v1->v4 mismatch: " + str(retro_ulf))
		quit(1)
		return

	var v2_old := {"v": 2, "unlocked_until": 11, "stars": {"10": 3}, "hero_id": "elowen"}
	var v4_from_v2 := CombatLevels.migrate_progress(v2_old)
	var retro_elowen := CombatLevels.get_hero_progress(v4_from_v2, "elowen")
	if int(v4_from_v2.get("v", 0)) != 4 or int(retro_elowen["xp"]) != 1750 or int(retro_elowen["level"]) != 1:
		push_error("Migration v2->v4 mismatch: " + str(v4_from_v2))
		quit(1)
		return

	var v3_split := {"v": 3, "unlocked_until": 5, "heroes": {"ulf": {"xp": 450, "level": 1}, "elowen": {"xp": 450, "level": 1}}}
	var v4_from_v3 := CombatLevels.migrate_progress(v3_split)
	if int(v4_from_v3.get("v", 0)) != 4 or int(v4_from_v3.get("shared_xp", 0)) != 900 or int(CombatLevels.get_hero_progress(v4_from_v3, "hildur")["xp"]) != 900:
		push_error("Migration v3->v4 shared_xp merge mismatch: " + str(v4_from_v3))
		quit(1)
		return

	var tmp_path := "user://test_niveles_tmp.json"
	if not CombatLevels.save_progress(v4_from_v1, tmp_path):
		push_error("Failed to save progress to " + tmp_path)
		quit(1)
		return
	var loaded := CombatLevels.load_progress(tmp_path)
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if int(loaded.get("unlocked_until", 0)) != 31 or int(loaded.get("stars", {}).get("30", 0)) != 2 or int(CombatLevels.get_hero_progress(loaded, "ulf")["xp"]) != 5250:
		push_error("Load round-trip mismatch: " + str(loaded))
		quit(1)
		return

	# 5) Shared XP across heroes + independent per-hero level-ups (including Lv.3 subclass and Lv.5 extra attack).
	if CombatLevels.level_for_xp(0) != 1 or CombatLevels.level_for_xp(749) != 1 or CombatLevels.level_for_xp(750) != 2 or CombatLevels.level_for_xp(2150) != 3 or CombatLevels.level_for_xp(4200) != 4 or CombatLevels.level_for_xp(6800) != 5:
		push_error("CombatLevels.level_for_xp threshold mismatch")
		quit(1)
		return
	if CombatLevels.next_level_xp(1) != 750 or CombatLevels.next_level_xp(5) != 10000 or CombatLevels.next_level_xp(8) != 0:
		push_error("CombatLevels.next_level_xp mismatch")
		quit(1)
		return
	if CombatLevels.victory_xp_bonus(1) != 40 or CombatLevels.victory_xp_bonus(10) != 100:
		push_error("CombatLevels.victory_xp_bonus mismatch")
		quit(1)
		return

	var xp_state := CombatLevels.default_progress()
	var add_r := CombatLevels.add_hero_xp(xp_state, "ulf", 6900)
	if int(add_r["xp"]) != 6900 or int(add_r["target_level"]) != 5:
		push_error("add_hero_xp mismatch: " + str(add_r))
		quit(1)
		return
	CombatLevels.apply_hero_levelup(xp_state, "ulf", 2, 1, "")
	var sub_r := CombatLevels.apply_hero_levelup(xp_state, "ulf", 3, 0, "")
	CombatLevels.apply_hero_levelup(xp_state, "ulf", 4, 0, "")
	CombatLevels.apply_hero_levelup(xp_state, "ulf", 5, 1, tmp_path)
	var ulf_p := CombatLevels.get_hero_progress(xp_state, "ulf")
	var elowen_p := CombatLevels.get_hero_progress(xp_state, "elowen")
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if str(sub_r.get("kind", "")) != "subclass" or str(ulf_p["subclass"]) == "" or int(ulf_p["bonus_hp"]) != 6 or int(ulf_p["bonus_ac"]) != 1 or int(ulf_p["bonus_atk"]) != 2 or int(ulf_p["bonus_dmg"]) != 2 or not bool(ulf_p["extra_attack"]):
		push_error("apply_hero_levelup mismatch: " + str(ulf_p))
		quit(1)
		return
	if int(elowen_p["level"]) != 1 or int(elowen_p["xp"]) != 6900:
		push_error("Shared XP / independent level mismatch: " + str(elowen_p))
		quit(1)
		return

	# 6) Combat Levels shop & reset_progress checks.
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
	if int(rst["unlocked_until"]) != 1 or int(rst["gold"]) != 0 or int(rst["shop"]["bonus_hp"]) != 0 or not rst["heroes"].is_empty():
		push_error("reset_progress mismatch: " + str(rst))
		quit(1)
		return

	# 7) Anti-stuck enemy HP reduction on consecutive defeats.
	if absf(CombatLevels.enemy_hp_scale_for_fails(0) - 1.0) > 0.001 or absf(CombatLevels.enemy_hp_scale_for_fails(1) - 0.88) > 0.001 or absf(CombatLevels.enemy_hp_scale_for_fails(4) - 0.55) > 0.001:
		push_error("enemy_hp_scale_for_fails mismatch")
		quit(1)
		return
	var fail_state := CombatLevels.default_progress()
	CombatLevels.record_defeat(fail_state, 10, "")
	CombatLevels.record_defeat(fail_state, 10, "")
	if CombatLevels.get_level_fails(fail_state, 10) != 2:
		push_error("Expected 2 recorded defeats on level 10")
		quit(1)
		return
	CombatLevels.record_victory(fail_state, 10, 2, "")
	if CombatLevels.get_level_fails(fail_state, 10) != 0:
		push_error("Expected fails cleared after victory on level 10")
		quit(1)
		return

	print("ALL COMBAT LEVELS TESTS PASSED (levels 1..60, 6 episodes, v3 migration, hero XP, shop, reset, anti-stuck)")
	quit(0)
