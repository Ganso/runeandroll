extends SceneTree
## End-to-end Story Mode (Ch. 1 -> Ch. 2) campaign simulator for Rune & Roll.
## Run: ~/bin/godot-4-fp --headless --path . --script tools/simular_historia.gd

const WEIGHTS := {"espada": 24, "pocion": 14, "escudo": 14, "mana": 15, "oro": 11, "estrella": 10}
const HERO_IDS := ["ulf", "hildur", "theobald", "elowen"]
const PROFILES := ["Casual", "Medio", "Optimo"]


func _init() -> void:
	print("=== SIMULACION COMPLETA MODO HISTORIA (CAP. 1 -> CAP. 2) ===")
	print("LEVEL_XP: %s" % str(Rules.LEVEL_XP))
	for profile in PROFILES:
		print("\n--- Perfil: %s ---" % profile)
		for hid in HERO_IDS:
			var stats := _simulate_hero(hid, profile, 100)
			print(
				"  %-9s | Try1 Camp: %5.1f%% | <=3 Reintentos: %5.1f%% | Muertes/camp: %4.2f | Max reint.: %d | Nv.Rasca: %.1f | Nv.Morduk: %.1f | Oro fin: %d" % [
					hid,
					stats["try1_campaign_pct"],
					stats["clear_le3_pct"],
					stats["avg_deaths"],
					stats["max_retries"],
					stats["avg_lvl_rasca"],
					stats["avg_lvl_morduk"],
					stats["avg_gold"],
				]
			)
	quit(0)


func _simulate_hero(hid: String, profile: String, runs: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var try1_wins := 0
	var le3_wins := 0
	var total_deaths := 0
	var max_retries := 0
	var sum_lvl_rasca := 0.0
	var sum_lvl_morduk := 0.0
	var sum_gold := 0

	for r in runs:
		rng.seed = 9000 + r * 37 + HERO_IDS.find(hid) * 1000 + PROFILES.find(profile) * 50000
		var st := Expedition.new_run(hid)
		var hd := Rules.get_hero(hid)
		st["hp"] = int(hd["hp"])
		st["max_hp"] = int(hd["hp"])
		var deaths_this_run := 0
		var failed_over_3 := false
		var combat_route := (r % 2 == 0)

		for ch in [1, 2]:
			if ch == 2:
				Expedition.advance_chapter(st)
			var nodes := Expedition.chapter_nodes(ch)
			var path := [0, 2 if combat_route else 1, 3, 4 if (r % 3 != 0) else 5, 6]
			for idx in path:
				var nd: Dictionary = nodes[idx]
				var nid := str(nd["id"])
				if nid == "n5_rasca":
					sum_lvl_rasca += float(st["level"])
				elif nid == "c2_morduk":
					sum_lvl_morduk += float(st["level"])

				var ntype := str(nd["type"])
				if ntype == "suceso":
					var check := Expedition.resolve_skill_check(rng, 2, int(nd.get("dc", 11)))
					if bool(check["success"]):
						st["gold"] = int(st["gold"]) + int(nd.get("success_gold", 18))
						st["xp"] = int(st["xp"]) + int(nd.get("success_xp", 45))
						_apply_pending_levelups(st, hid, profile)
					else:
						st["hp"] = maxi(1, int(st["hp"]) - int(nd.get("fail_damage", 4)))
				elif ntype == "hoguera":
					Expedition.apply_campfire(st, int(hd["hp"]), float(nd.get("heal_pct", 0.45)))
				elif ntype == "tienda":
					Expedition.reset_shop_stock(st)
					var cur_hp := int(st["hp"])
					var max_hp := int(st["max_hp"])
					if cur_hp < int(float(max_hp) * 0.75):
						Expedition.buy_shop_item(st, "pocion", int(hd["hp"]))
					if int(st["hp"]) < int(float(max_hp) * 0.65):
						Expedition.buy_shop_item(st, "pocion", int(hd["hp"]))
					if profile != "Casual":
						Expedition.buy_shop_item(st, "piedra_afilado", int(hd["hp"]))
						Expedition.buy_shop_item(st, "amuleto_roble", int(hd["hp"]))
					else:
						Expedition.buy_shop_item(st, "amuleto_roble", int(hd["hp"]))
				else:
					var fails := 0
					var won := false
					while fails <= 5:
						var sim := _sim_combat_node(rng, st, nd, ch, fails, profile)
						if bool(sim["won"]):
							won = true
							st["hp"] = int(sim["hp"])
							st["gold"] = int(sim["gold"]) + 8 + int(nd.get("bonus_gold", 0))
							st["xp"] = int(sim["xp"])
							_apply_pending_levelups(st, hid, profile)
							var rel_lbl := Expedition.apply_node_relic(st, nd)
							if rel_lbl != "":
								st["hp"] = mini(int(st["max_hp"]), int(st["hp"]) + int(nd.get("relic", {}).get("hp", 0)))
							break
						fails += 1
						deaths_this_run += 1
						st["hp"] = int(st["max_hp"])
					max_retries = maxi(max_retries, fails)
					if not won or fails > 3:
						failed_over_3 = true

		total_deaths += deaths_this_run
		if deaths_this_run == 0:
			try1_wins += 1
		if not failed_over_3:
			le3_wins += 1
		sum_gold += int(st["gold"])

	return {
		"try1_campaign_pct": 100.0 * float(try1_wins) / float(runs),
		"clear_le3_pct": 100.0 * float(le3_wins) / float(runs),
		"avg_deaths": float(total_deaths) / float(runs),
		"max_retries": max_retries,
		"avg_lvl_rasca": sum_lvl_rasca / float(runs),
		"avg_lvl_morduk": sum_lvl_morduk / float(runs),
		"avg_gold": int(round(float(sum_gold) / float(runs))),
	}


func _apply_pending_levelups(st: Dictionary, hid: String, profile: String) -> void:
	var target := Rules.level_for_xp(int(st["xp"]))
	while int(st["level"]) < target:
		var next_lvl := int(st["level"]) + 1
		st["level"] = next_lvl
		if next_lvl >= 3 and str(st.get("subclass", "")) == "":
			var subs := Rules.get_subclasses(hid)
			var pick_idx := 0 if profile == "Optimo" else 1
			st["subclass"] = str(subs[pick_idx]["id"])
			st["bonus_max_hp"] = int(st["bonus_max_hp"]) + 3
			st["max_hp"] = int(Rules.get_hero(hid)["hp"]) + int(st["bonus_max_hp"])
			st["hp"] = mini(int(st["max_hp"]), int(st["hp"]) + 5)
		elif profile == "Casual" or next_lvl == 2:
			st["bonus_max_hp"] = int(st["bonus_max_hp"]) + 5
			st["max_hp"] = int(Rules.get_hero(hid)["hp"]) + int(st["bonus_max_hp"])
			st["hp"] = int(st["max_hp"])
			st["bonus_ac"] = int(st["bonus_ac"]) + 1
		else:
			st["bonus_max_hp"] = int(st["bonus_max_hp"]) + 2
			st["max_hp"] = int(Rules.get_hero(hid)["hp"]) + int(st["bonus_max_hp"])
			st["hp"] = mini(int(st["max_hp"]), int(st["hp"]) + 2)
			st["bonus_atk"] = int(st["bonus_atk"]) + 1
			st["bonus_damage"] = int(st["bonus_damage"]) + 1
			if next_lvl >= 5:
				st["extra_attack"] = true


func _sim_combat_node(rng: RandomNumberGenerator, st: Dictionary, nd: Dictionary, ch: int, fails: int, profile: String) -> Dictionary:
	var hid := str(st["hero_id"])
	var hd := Rules.get_hero(hid)
	var hp_max := int(st["max_hp"])
	var hp := int(st["hp"])
	var mana := 2
	var max_mana := int(hd["max_mana"])
	var guard := 0
	var temp_hp := 0
	var furia_left := 0
	var smite_ready := false
	var mark_left := 0
	var gold := int(st["gold"])
	var xp := int(st["xp"])
	var ac := int(hd["ac"]) + int(st["bonus_ac"])
	var b_atk := int(st["bonus_atk"])
	var b_dmg := int(st["bonus_damage"])
	var extra_atk := bool(st["extra_attack"])
	var lvl := int(st["level"])
	var sub := str(st.get("subclass", ""))

	var hp_assist := CombatLevels.enemy_hp_scale_for_fails(fails)
	var step := (0.37 if str(nd["type"]) in ["elite", "jefe"] else 0.33) if ch >= 2 else (0.32 if str(nd["type"]) in ["elite", "jefe"] else 0.28)
	var waves: Array = nd.get("waves", [nd.get("roster", ["goblin"])])

	for w_arr in waves:
		var foes := []
		for eid in w_arr:
			var ed := Rules.get_enemy(str(eid))
			var hp_m := 1.20 if ch >= 2 else 1.05
			var e_hp := maxi(8, int(round(float(ed["hp"]) * hp_m * hp_assist)))
			var e_atk := int(ed["atk"]) + (1 if ch >= 2 or str(nd["type"]) in ["elite", "jefe"] else 0) - (2 if fails >= 3 else (1 if fails >= 1 else 0))
			e_atk = maxi(1, e_atk)
			var e_db := int(ed["dmg_bonus"]) + (1 if ch >= 2 else 0) - (2 if fails >= 3 else (1 if fails >= 2 else 0))
			e_db = maxi(0, e_db)
			foes.append({
				"id": str(eid), "name": str(ed["name"]),
				"hp": e_hp, "hp_max": e_hp, "ac": int(ed["ac"]),
				"atk": e_atk, "ds": int(ed["dmg_sides"]), "db": e_db,
				"init": 0.0, "revived": false, "fury": false,
				"xp": int(ed["xp"]), "gold": int(ed["gold"]),
			})
		var bombs := 0
		var bomb_timer := 0
		var turns := 0
		while turns < 140:
			turns += 1
			var cascade_p := 0.25 if profile == "Casual" else (0.32 if profile == "Medio" else 0.38)
			var matches_this_turn := 1 + (1 if rng.randf() < cascade_p else 0) + (1 if rng.randf() < (cascade_p * 0.28) else 0)
			for mi in matches_this_turn:
				var impulse := mi >= 1
				var kind := _pick_gem(rng, profile, float(hp) / float(hp_max), mana, max_mana) if mi == 0 else _pick_random_gem(rng)
				var extra := 1 if (rng.randf() < (0.18 if profile == "Casual" else 0.28)) else 0
				if mi == 0 and (profile != "Casual" or (mana >= 6 and rng.randf() < 0.45)):
					if lvl >= 5 and mana >= 5 and foes.size() >= 2:
						mana -= 5
						var ult_dmg: int = int(Rules.roll_dice(rng, 3, 6)["total"]) + 2
						for f in foes:
							if f["hp"] > 0:
								f["hp"] = maxi(0, f["hp"] - ult_dmg)
					elif hid == "ulf" and mana >= 4 and furia_left == 0:
						mana -= 4
						furia_left = 2
					elif hid == "hildur" and mana >= 3 and hp < int(float(hp_max) * 0.65):
						mana -= 3
						hp = mini(hp_max, hp + 6)
					elif hid == "hildur" and mana >= 2 and not smite_ready:
						mana -= 2
						smite_ready = true
					elif hid == "theobald" and mana >= 5 and sub == "evoker" and foes.size() >= 2:
						mana -= 5
						for f in foes:
							if f["hp"] > 0:
								f["hp"] = maxi(0, f["hp"] - (int(Rules.roll_dice(rng, 2, 6)["total"]) + 1))
					elif hid == "theobald" and mana >= 4:
						mana -= 2
						for _b in 3:
							var tf := _first_alive(foes)
							if tf >= 0:
								foes[tf]["hp"] = maxi(0, foes[tf]["hp"] - (rng.randi_range(1, 3) + 1))
					elif hid == "elowen" and mana >= 3 and foes.size() >= 2:
						mana -= 3
						var td: int = int(Rules.roll_dice(rng, 1, 6)["total"]) + 2
						for f in foes:
							if f["hp"] > 0:
								f["hp"] = maxi(0, f["hp"] - td)
					elif hid == "elowen" and mana >= 2 and mark_left == 0:
						mana -= 2
						mark_left = 3

				match kind:
					"espada":
						var atk_count := 2 if extra_atk else 1
						for ai in atk_count:
							var ti := _first_alive(foes)
							if ti < 0:
								break
							var f = foes[ti]
							var res := Rules.resolve_hero_attack(rng, hid, int(f["ac"]), extra if ai == 0 else 0, {
								"advantage": impulse, "furia": furia_left > 0, "castigo": smite_ready, "presa": mark_left > 0,
								"bonus_atk": b_atk, "bonus_dmg": b_dmg,
							})
							if furia_left > 0:
								furia_left -= 1
							if res["hit"]:
								if smite_ready:
									smite_ready = false
								if mark_left > 0:
									mark_left -= 1
								f["hp"] = maxi(0, int(f["hp"]) - int(res["damage"]))
								if f["hp"] == 0 and f["id"] == "esqueleto" and not bool(res["crit"]) and not bool(f["revived"]):
									f["revived"] = true
									f["hp"] = 6
					"pocion":
						var hres := Rules.resolve_heal(rng, hid, extra, impulse, false)
						hp = mini(hp_max, hp + int(hres["heal"]))
					"escudo":
						guard = mini(3, guard + 1)
						if extra > 0:
							temp_hp += extra
					"mana":
						mana = mini(max_mana, mana + 3 + extra)
					"oro":
						gold += rng.randi_range(2, 4) + mini(extra, 2)
					"estrella":
						xp += 15 + extra * 5

			for f in foes:
				if f["hp"] == 0 and not f.has("counted"):
					f["counted"] = true
					gold += maxi(1, int(round(float(f["gold"]) * 0.45)))
					xp += int(f["xp"])
			if _first_alive(foes) < 0:
				break

			if ch >= 2 and bombs == 0 and rng.randf() < 0.07:
				bombs = 1
				bomb_timer = 3
			if bombs > 0:
				bomb_timer -= 1
				if bomb_timer <= 0:
					bombs = 0
					var bd: int = int(Rules.resolve_bomb_damage(rng)["damage"])
					var rem := maxi(0, bd - temp_hp)
					temp_hp = maxi(0, temp_hp - bd)
					hp -= rem
			for f in foes:
				if f["hp"] <= 0:
					continue
				f["init"] += step
				if f["init"] >= 1.0:
					f["init"] -= 1.0
					if f["id"] in ["rasca", "caballero_cripta", "morduk"] and f["hp"] <= f["hp_max"] / 2 and not f["fury"]:
						f["fury"] = true
						f["atk"] += 1
						f["db"] += 1
					if f["id"] == "artificiero" and bombs == 0 and rng.randf() < 0.40:
						bombs = 1
						bomb_timer = 3
						continue
					var eres := Rules.resolve_enemy_attack(rng, f["name"], int(f["atk"]), int(f["ds"]), int(f["db"]), ac, {
						"disadvantage": guard > 0,
						"resistance": furia_left > 0,
						"arcane_shield_ready": hid == "theobald" and mana >= 2,
					})
					if bool(eres["shielded"]):
						mana -= 2
					if guard > 0:
						guard -= 1
					if bool(eres["hit"]):
						var edmg := int(eres["damage"])
						var r_hp := maxi(0, edmg - temp_hp)
						temp_hp = maxi(0, temp_hp - edmg)
						hp -= r_hp
			if hp <= 0:
				return {"won": false, "hp": 0, "gold": gold, "xp": xp}
	return {"won": true, "hp": hp, "gold": gold, "xp": xp}


func _first_alive(foes: Array) -> int:
	for i in foes.size():
		if int(foes[i]["hp"]) > 0:
			return i
	return -1


func _pick_random_gem(rng: RandomNumberGenerator) -> String:
	var total := 0
	for k in WEIGHTS:
		total += WEIGHTS[k]
	var pick := rng.randi() % total
	for k in WEIGHTS:
		pick -= WEIGHTS[k]
		if pick < 0:
			return k
	return "espada"


func _pick_gem(rng: RandomNumberGenerator, profile: String, hp_ratio: float, mana: int, _max_mana: int) -> String:
	if profile == "Optimo":
		if hp_ratio < 0.48 and rng.randf() < 0.55:
			return "pocion"
		if hp_ratio < 0.68 and rng.randf() < 0.35:
			return "escudo"
		if mana < 3 and rng.randf() < 0.45:
			return "mana"
		if rng.randf() < 0.52:
			return "espada"
	elif profile == "Medio":
		if hp_ratio < 0.45 and rng.randf() < 0.40:
			return "pocion"
		if rng.randf() < 0.42:
			return "espada"
	return _pick_random_gem(rng)
