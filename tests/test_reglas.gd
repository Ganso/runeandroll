extends SceneTree
## Headless unit tests for pure combat rules (Rules).
## Run: ~/bin/godot-4-fp --headless --path . --script tests/test_reglas.gd

var failures := 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failures += 1


func _init() -> void:
	_test_difficulty_damage()
	_test_determinism()
	_test_hero_sheets()
	_test_hero_attack_variants()
	_test_enemy_attack_and_arcane_shield()
	_test_heal_and_death_save()
	_test_progression_and_enemies()
	_test_balance_ttk()
	_test_060_enemies_and_subclasses()
	if failures > 0:
		print("TESTS FAILED: %d" % failures)
		quit(1)
		return
	print("ALL RULES TESTS PASSED")
	quit(0)


func _test_determinism() -> void:
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 12345
	r2.seed = 12345
	for i in 10:
		var a := Rules.resolve_hero_attack(r1, "ulf", 13, 1, {"furia": true})
		var b := Rules.resolve_hero_attack(r2, "ulf", 13, 1, {"furia": true})
		_check(a["d20"] == b["d20"] and a["damage"] == b["damage"] and a["formula"] == b["formula"], "determinism mismatch")


func _test_hero_sheets() -> void:
	for id in ["ulf", "hildur", "theobald", "elowen"]:
		var h := Rules.get_hero(id)
		_check(h["hp"] > 0 and h["ac"] >= 12 and h["runes"].size() == 2, "valid hero sheet for " + id)
	_check(Rules.get_hero("theobald")["max_mana"] == 10, "theobald has 10 max mana")


func _test_hero_attack_variants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var crit_res := Rules.resolve_hero_attack(rng, "hildur", 25, 0, {"forced_crit": true, "castigo": true})
	_check(crit_res["hit"] and crit_res["crit"], "forced crit always hits")
	_check(crit_res["damage"] >= 2 + 2 + 2, "crit smite rolls 2d6 + 2d8 + 2")

	var adv_rng := RandomNumberGenerator.new()
	adv_rng.seed = 99
	var adv := Rules.roll_d20(adv_rng, true, false)
	_check(adv["rolls"].size() == 2 and adv["result"] == maxi(adv["rolls"][0], adv["rolls"][1]), "advantage picks higher d20")

	var dis_rng := RandomNumberGenerator.new()
	dis_rng.seed = 99
	var dis := Rules.roll_d20(dis_rng, false, true)
	_check(dis["rolls"].size() == 2 and dis["result"] == mini(dis["rolls"][0], dis["rolls"][1]), "disadvantage picks lower d20")


func _test_enemy_attack_and_arcane_shield() -> void:
	# Find a seed where d20 + 4 >= 12 and < 16 so Arcane Shield (+4 AC) blocks it.
	var triggered := false
	for s in 100:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var res := Rules.resolve_enemy_attack(rng, "Goblin", 4, 6, 2, 12, {"arcane_shield_ready": true})
		if res["shielded"]:
			_check(not res["hit"] and res["damage"] == 0, "arcane shield turns hit into miss")
			triggered = true
			break
	_check(triggered, "arcane shield triggers on rolls 8..12 vs AC 12")

	var r_res := RandomNumberGenerator.new()
	r_res.seed = 1
	var normal := Rules.resolve_enemy_attack(r_res, "Goblin", 20, 6, 2, 10, {"resistance": false})
	r_res.seed = 1
	var half := Rules.resolve_enemy_attack(r_res, "Goblin", 20, 6, 2, 10, {"resistance": true})
	_check(half["damage"] == maxi(1, normal["damage"] / 2), "resistance halves damage")


func _test_heal_and_death_save() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var heal := Rules.resolve_heal(rng, "ulf", 2, true, false)
	_check(heal["heal"] >= 5, "ulf heal >= 1 + 2(con) + 2(gems)")

	var saw_revive := false
	var saw_fumble := false
	for s in 300:
		var r := RandomNumberGenerator.new()
		r.seed = s
		var ds := Rules.resolve_death_save(r)
		if ds["revived"]:
			saw_revive = true
		if ds["failures"] == 2:
			saw_fumble = true
	_check(saw_revive and saw_fumble, "death saves handle nat 20 and nat 1")


func _test_progression_and_enemies() -> void:
	_check(Rules.level_for_xp(0) == 1, "xp 0 is level 1")
	_check(Rules.level_for_xp(239) == 1, "xp 239 is still level 1")
	_check(Rules.level_for_xp(240) == 2, "xp 240 is level 2")
	_check(Rules.level_for_xp(2400) == 5, "xp 2400 is level 5")
	for eid in ["goblin", "chaman", "trampero", "artificiero", "rasca"]:
		var ed := Rules.get_enemy(eid)
		_check(ed["hp"] > 0 and ed["ac"] >= 12, "valid enemy sheet for " + eid)
	_check(Rules.get_enemy("rasca")["hp"] >= 25, "boss rasca has high hp")
	var brng := RandomNumberGenerator.new()
	brng.seed = 12
	var b := Rules.resolve_bomb_damage(brng)
	_check(b["damage"] >= 6 and b["damage"] <= 16, "bomb deals (1d6+2)x2 damage")
	var arng := RandomNumberGenerator.new()
	arng.seed = 33
	var boosted := Rules.resolve_hero_attack(arng, "ulf", 5, 0, {"forced_crit": true, "bonus_atk": 2, "bonus_dmg": 4})
	_check(boosted["damage"] >= 8, "level bonus applies to damage")


func _test_balance_ttk() -> void:
	var goblin_hp := float(Rules.get_enemy("goblin")["hp"])
	var rasca_hp := float(Rules.get_enemy("rasca")["hp"])
	for hid in ["ulf", "hildur", "theobald", "elowen"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 100
		var total_dmg := 0.0
		var hits := 0
		for i in 200:
			var r := Rules.resolve_hero_attack(rng, hid, 13, 0, {})
			if r["hit"]:
				total_dmg += float(r["damage"])
				hits += 1
		var avg_hit := total_dmg / maxf(1.0, float(hits))
		_check(avg_hit < goblin_hp * 0.55, "%s avg hit %.2f < 55%% goblin HP" % [hid, avg_hit])
		_check(avg_hit < rasca_hp * 0.20, "%s avg hit %.2f < 20%% rasca HP" % [hid, avg_hit])


func _test_060_enemies_and_subclasses() -> void:
	var sk := Rules.get_enemy("esqueleto")
	_check(int(sk["hp"]) >= 40 and bool(sk.get("revives", false)), "esqueleto configured with revive")
	var sp := Rules.get_enemy("arana")
	_check(int(sp["hp"]) == 36 and sp["intent"] == "telarana", "arana configured with telarana")
	for hid in ["ulf", "hildur", "theobald", "elowen"]:
		for br in Rules.get_hero(hid)["runes"]:
			_check(str(br["name"]).length() <= 10, "%s base rune '%s' <= 10 chars" % [hid, br["name"]])
		var subs := Rules.get_subclasses(hid)
		_check(subs.size() == 2, "%s has 2 subclasses" % hid)
		var sub_ids: Array[String] = []
		for s in subs:
			_check(s.has("rune") and int(s["rune"]["cost"]) >= 3, "%s subclass has valid rune" % hid)
			_check(str(s["rune"]["name"]).length() <= 10, "%s subclass rune '%s' <= 10 chars" % [hid, s["rune"]["name"]])
			sub_ids.append(str(s["rune"]["id"]))
		var ult := Rules.get_ultimate_rune(hid)
		_check(
			str(ult.get("id", "")) != "" and str(ult.get("name", "")) != "" and str(ult.get("desc", "")) != "" and int(ult.get("cost", 0)) >= 5,
			"%s ultimate rune is valid" % hid
		)
		_check(str(ult.get("name", "")).length() <= 10, "%s ultimate rune '%s' <= 10 chars" % [hid, ult.get("name", "")])
		_check(not sub_ids.has(str(ult.get("id", ""))), "%s ultimate rune id does not collide with subclass" % hid)


func _test_difficulty_damage() -> void:
	for seed_value in range(100):
		var normal := RandomNumberGenerator.new()
		var hard := RandomNumberGenerator.new()
		normal.seed = seed_value
		hard.seed = seed_value
		var a := Rules.resolve_enemy_attack(normal, "Enemy", 4, 6, 2, 10, {"damage_multiplier": 1})
		var b := Rules.resolve_enemy_attack(hard, "Enemy", 4, 6, 2, 10, {"damage_multiplier": 2})
		_check(int(b.damage) == int(a.damage) * 2, "difficulty enemy damage")
		normal.seed = seed_value
		hard.seed = seed_value
		var bomb_normal := Rules.resolve_bomb_damage(normal, 1)
		var bomb_hard := Rules.resolve_bomb_damage(hard, 2)
		_check(int(bomb_hard.damage) == int(bomb_normal.damage) * 2, "difficulty bomb damage")
