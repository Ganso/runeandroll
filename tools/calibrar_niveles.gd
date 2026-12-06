extends SceneTree
## Monte Carlo calibrator for CombatLevels (levels 1..60, 3 player profiles x 4 heroes).
## Run: carga_segura ~/bin/godot-4-fp --headless --path . --script tools/calibrar_niveles.gd

const RUNS := 150
const SAMPLE_LEVELS := [1, 3, 5, 7, 10, 11, 15, 18, 20, 25, 30, 40, 50, 60]
const HEROES := ["ulf", "hildur", "theobald", "elowen"]
const PROFILES := ["Aleatorio", "Casual", "Optimo"]


func _pick_target(enemies: Array, profile: String) -> int:
	if profile == "Optimo":
		var best_i := -1
		var best_score := -999.0
		for i in enemies.size():
			var e: Dictionary = enemies[i]
			if int(e["hp"]) <= 0:
				continue
			var sc := 0.0
			if str(e["intent"]) == "bomba":
				sc += 40.0
			elif str(e["intent"]) in ["escarcha", "telarana"]:
				sc += 20.0
			sc -= float(e["hp"]) * 0.4
			if sc > best_score:
				best_score = sc
				best_i = i
		return best_i
	for i in enemies.size():
		if int(enemies[i]["hp"]) > 0:
			return i
	return -1


func _simulate_one(rng: RandomNumberGenerator, def: Dictionary, hero_id: String, profile: String) -> Dictionary:
	var hd := Rules.get_hero(hero_id)
	var lvl_n := int(def["n"])
	var ep := CombatLevels.episode_index(lvl_n)
	var h_lvl := CombatLevels.expected_hero_level(lvl_n)

	# Realistic shop progression for Casual and Optimo; Aleatorio buys nothing.
	var shop_hp := 0 if profile == "Aleatorio" else mini(10, ep * 2)
	var shop_dmg := 0 if profile == "Aleatorio" else mini(3, (ep + 1) / 2)
	var shop_moves := 0 if profile == "Aleatorio" else mini(4, ep)
	var shop_mana := 0 if profile == "Aleatorio" else mini(4, ep)

	# Realistic hero level-up build: Lv.2 Fuerza, Lv.3 Subclass, Lv.4 Temple, Lv.5 Fuerza.
	var lvl_bonus_hp := (2 if h_lvl >= 3 else 0) + (4 if h_lvl >= 4 else 0)
	var hp_max := int(hd["hp"]) + lvl_bonus_hp + shop_hp
	var hp := hp_max
	var temp_hp := 0
	var max_mana := int(hd["max_mana"])
	var mana := mini(max_mana, 2 + shop_mana)
	var ac := int(hd["ac"]) + (1 if h_lvl >= 4 else 0)
	var bonus_atk := (1 if h_lvl >= 2 else 0) + (1 if h_lvl >= 5 else 0)
	var bonus_dmg := (1 if h_lvl >= 2 else 0) + (1 if h_lvl >= 5 else 0) + shop_dmg
	var extra_attack := h_lvl >= 5
	var has_subclass := h_lvl >= 3
	var guard := 0
	var furia_left := 0
	var castigo_ready := false
	var presa_left := 0

	var enemies: Array = []
	for ed in def["enemies"]:
		var copy: Dictionary = ed.duplicate()
		copy["init"] = rng.randf_range(0.0, 0.25)
		copy["phase2"] = false
		copy["lair"] = 0
		enemies.append(copy)

	var frost := int(def["init_frost"])
	var webs := int(def["init_webs"])
	var bombs: Array[int] = []
	for i in int(def["init_bombs"]):
		bombs.append(int(def["bomb_fuse"]))

	var moves_left := int(def["moves"]) + shop_moves
	var init_step := float(def["init_step"])
	var six_colors := int(def["colors"]) >= 6

	while moves_left > 0:
		var alive := 0
		for e in enemies:
			if int(e["hp"]) > 0:
				alive += 1
		if alive == 0:
			return {"win": true, "moves_left": moves_left, "hp": hp, "hp_max": hp_max}

		moves_left -= 1

		# Choose gem action based on player profile and board state.
		var kind := "espada"
		var extra_gems := 0
		var forced_crit := false

		if profile == "Aleatorio":
			var r := rng.randf()
			if r < 0.36:
				kind = "espada"
			elif r < 0.56:
				kind = "escudo"
			elif r < 0.76:
				kind = "pocion"
			elif r < 0.90:
				kind = "mana"
			else:
				kind = "estrella"
			if rng.randf() < (0.14 if six_colors else 0.22):
				extra_gems = 1
		elif profile == "Casual":
			if hp <= int(hp_max * 0.45) and rng.randf() < 0.55:
				kind = "pocion"
			elif guard == 0 and rng.randf() < 0.18:
				kind = "escudo"
			elif mana < 3 and rng.randf() < 0.15:
				kind = "mana"
			else:
				kind = "espada" if rng.randf() < 0.72 else "escudo"
			if rng.randf() < (0.24 if six_colors else 0.34):
				extra_gems = 1
			if rng.randf() < 0.14:
				forced_crit = true
				extra_gems = maxi(extra_gems, 2)
		else: # Optimo
			if hp <= int(hp_max * 0.42) and rng.randf() < 0.75:
				kind = "pocion"
			elif not bombs.is_empty() and rng.randf() < 0.55:
				kind = "espada"
				bombs.pop_front()
			elif mana < 3 and rng.randf() < 0.24:
				kind = "mana"
			elif guard < 2 and rng.randf() < 0.18:
				kind = "escudo"
			else:
				kind = "espada"
			var p4 := 0.34 if six_colors else 0.45
			if rng.randf() < p4:
				extra_gems = 1
				if rng.randf() < 0.28:
					extra_gems = 2
			if rng.randf() < 0.24:
				forced_crit = true
				extra_gems = maxi(extra_gems, 2 if rng.randf() < 0.65 else 3)

		# Frost/webs slightly reduce effective extra gems or waste a turn clearing hazards.
		if frost > 0 or webs > 0:
			var clear_prob := 0.15 if profile == "Aleatorio" else (0.40 if profile == "Casual" else 0.65)
			if rng.randf() < clear_prob:
				if webs > 0:
					webs -= 1
				elif frost > 0:
					frost -= 1
			elif extra_gems > 0:
				extra_gems -= 1

		# Use hero runes tactically (including Lv.3 subclass and Lv.5 ultimate rune).
		var has_ultimate := h_lvl >= 5 and profile != "Aleatorio"
		var rune_prob := 0.15 if profile == "Aleatorio" else (0.65 if profile == "Casual" else 0.95)
		if rng.randf() < rune_prob:
			if hero_id == "ulf":
				if has_ultimate and mana >= 5 and alive >= 2:
					mana -= 5
					furia_left = maxi(furia_left, 1)
					for e in enemies:
						if int(e["hp"]) > 0:
							var udmg := rng.randi_range(1, 8) + rng.randi_range(1, 8) + 3
							e["hp"] = maxi(0, int(e["hp"]) - udmg)
				elif mana >= 4 and furia_left == 0:
					mana -= 4
					furia_left = 2
				elif has_subclass and mana >= 3:
					mana -= 3
					var ti_s := _pick_target(enemies, profile)
					if ti_s >= 0:
						var sdmg := rng.randi_range(1, 6) + rng.randi_range(1, 6) + 3
						enemies[ti_s]["hp"] = maxi(0, int(enemies[ti_s]["hp"]) - sdmg)
			elif hero_id == "hildur":
				if has_ultimate and mana >= 5 and (alive >= 2 or hp <= int(hp_max * 0.65)):
					mana -= 5
					hp = mini(hp_max, hp + 6)
					guard = mini(4, guard + 2)
					for e in enemies:
						if int(e["hp"]) > 0:
							var udmg := rng.randi_range(1, 6) + rng.randi_range(1, 6) + 2
							e["hp"] = maxi(0, int(e["hp"]) - udmg)
				elif hp <= int(hp_max * 0.55) and mana >= 3:
					mana -= 3
					hp = mini(hp_max, hp + 6)
				elif has_subclass and mana >= 3:
					mana -= 3
					var ti_s := _pick_target(enemies, profile)
					if ti_s >= 0:
						var sdmg := rng.randi_range(1, 6) + rng.randi_range(1, 6) + 2
						enemies[ti_s]["hp"] = maxi(0, int(enemies[ti_s]["hp"]) - sdmg)
				elif mana >= 2 and not castigo_ready:
					mana -= 2
					castigo_ready = true
			elif hero_id == "theobald":
				if has_ultimate and mana >= 6 and alive >= 2:
					mana -= 6
					for e in enemies:
						if int(e["hp"]) > 0:
							var udmg := rng.randi_range(1, 6) + rng.randi_range(1, 6) + rng.randi_range(1, 6) + rng.randi_range(1, 6) + 2
							e["hp"] = maxi(0, int(e["hp"]) - udmg)
				elif has_subclass and mana >= 4 and alive >= 2:
					mana -= 4
					for e in enemies:
						if int(e["hp"]) > 0:
							var fdmg := rng.randi_range(1, 6) + rng.randi_range(1, 6) + 1
							e["hp"] = maxi(0, int(e["hp"]) - fdmg)
				elif mana >= 2:
					mana -= 2
					var dmg_m := 0
					for d in 3:
						dmg_m += rng.randi_range(1, 3) + 1
					var ti := _pick_target(enemies, profile)
					if ti >= 0:
						enemies[ti]["hp"] = maxi(0, int(enemies[ti]["hp"]) - dmg_m)
			elif hero_id == "elowen":
				if has_ultimate and mana >= 5 and (alive >= 2 or frost + webs >= 2):
					mana -= 5
					for _ar in 4:
						var alive_idx: Array[int] = []
						for idx in enemies.size():
							if int(enemies[idx]["hp"]) > 0:
								alive_idx.append(idx)
						if alive_idx.is_empty():
							break
						var pick_i: int = alive_idx[rng.randi_range(0, alive_idx.size() - 1)]
						var udmg := rng.randi_range(1, 6) + 2
						enemies[pick_i]["hp"] = maxi(0, int(enemies[pick_i]["hp"]) - udmg)
					for _tr in 2:
						if webs > 0:
							webs -= 1
						elif frost > 0:
							frost -= 1
				elif has_subclass and mana >= 3:
					mana -= 3
					var ti_s := _pick_target(enemies, profile)
					if ti_s >= 0:
						var sdmg := (rng.randi_range(1, 6) + 2) + (rng.randi_range(1, 6) + 2)
						enemies[ti_s]["hp"] = maxi(0, int(enemies[ti_s]["hp"]) - sdmg)
				elif mana >= 3 and alive >= 2:
					mana -= 3
					for e in enemies:
						if int(e["hp"]) > 0:
							e["hp"] = maxi(0, int(e["hp"]) - (rng.randi_range(1, 6) + 1))
				elif mana >= 2 and presa_left == 0:
					mana -= 2
					presa_left = 3

		# Resolve gem match.
		if kind == "espada":
			var swings := 2 if extra_attack else 1
			for _sw in swings:
				var ti := _pick_target(enemies, profile)
				if ti >= 0:
					var e: Dictionary = enemies[ti]
					var res := Rules.resolve_hero_attack(rng, hero_id, int(e["ac"]), extra_gems if _sw == 0 else 0, {
						"forced_crit": forced_crit if _sw == 0 else false,
						"furia": furia_left > 0,
						"castigo": castigo_ready and not (forced_crit and _sw == 0),
						"presa": presa_left > 0,
						"bonus_atk": bonus_atk,
						"bonus_dmg": bonus_dmg,
					})
					if furia_left > 0:
						furia_left -= 1
					if castigo_ready and bool(res["hit"]):
						castigo_ready = false
					if presa_left > 0 and bool(res["hit"]):
						presa_left -= 1
					if bool(res["hit"]):
						e["hp"] = maxi(0, int(e["hp"]) - int(res["damage"]))
		elif kind == "escudo":
			guard = mini(3, guard + (2 if forced_crit else 1))
			if extra_gems >= 1 or forced_crit:
				temp_hp += extra_gems + (int(hd["hit_die"]) if forced_crit else 0)
		elif kind == "pocion":
			var heal := Rules.resolve_heal(rng, hero_id, extra_gems, false, forced_crit)
			hp = mini(hp_max, hp + int(heal["heal"]))
		elif kind == "mana":
			mana = mini(max_mana, mana + 3 + extra_gems)

		# Realistic cascade bonus (~28-36% on 6 colors, ~40% on 5 colors) with advantage (impulso).
		var casc_p := (0.28 if profile == "Aleatorio" else (0.32 if profile == "Casual" else 0.36)) if six_colors else 0.40
		if rng.randf() < casc_p:
			var cr := rng.randf()
			if cr < 0.42:
				var ti2 := _pick_target(enemies, profile)
				if ti2 >= 0:
					var res2 := Rules.resolve_hero_attack(rng, hero_id, int(enemies[ti2]["ac"]), 0, {
						"advantage": true, "bonus_atk": bonus_atk, "bonus_dmg": bonus_dmg
					})
					if bool(res2["hit"]):
						enemies[ti2]["hp"] = maxi(0, int(enemies[ti2]["hp"]) - int(res2["damage"]))
			elif cr < 0.64:
				var heal2 := Rules.resolve_heal(rng, hero_id, 0, true, false)
				hp = mini(hp_max, hp + int(heal2["heal"]))
			elif cr < 0.82:
				guard = mini(3, guard + 1)
			else:
				mana = mini(max_mana, mana + 3)

		# Tick bombs.
		var next_bombs: Array[int] = []
		for b in bombs:
			var nb := b - 1
			if nb <= 0:
				var bdmg := Rules.resolve_bomb_damage(rng)
				var raw := int(bdmg["damage"])
				if temp_hp > 0:
					var abs := mini(temp_hp, raw)
					temp_hp -= abs
					raw -= abs
				hp -= raw
			else:
				next_bombs.append(nb)
		bombs = next_bombs
		if hp <= 0:
			return {"win": false, "reason": "hp"}

		# Advance enemy initiative.
		for e in enemies:
			if int(e["hp"]) <= 0:
				continue
			e["init"] = float(e["init"]) + init_step
			if float(e["init"]) >= 1.0:
				e["init"] = float(e["init"]) - 1.0
				var eid := str(e["id"])
				if eid == "rasca" and int(e["hp"]) <= int(def["enemies"][0]["hp"]) / 2 and not bool(e["phase2"]):
					e["phase2"] = true
					e["atk"] = int(e["atk"]) + 1
					e["dmg_bonus"] = int(e["dmg_bonus"]) + 1
				var eres := Rules.resolve_enemy_attack(rng, str(e["name"]), int(e["atk"]), int(e["dmg_sides"]), int(e["dmg_bonus"]), ac, {
					"disadvantage": guard > 0,
					"resistance": furia_left > 0,
					"arcane_shield_ready": hero_id == "theobald" and mana >= 1,
				})
				if bool(eres.get("shielded", false)):
					mana -= 1
				if guard > 0:
					guard -= 1
				var dmg := int(eres["damage"])
				if temp_hp > 0:
					var abs2 := mini(temp_hp, dmg)
					temp_hp -= abs2
					dmg -= abs2
				hp -= dmg
				if str(e["intent"]) == "bomba" and bombs.size() < 2 and rng.randf() < 0.65:
					bombs.append(int(def["bomb_fuse"]))
				elif str(e["intent"]) == "escarcha" and frost < 4:
					frost += 1
				elif str(e["intent"]) == "telarana" and webs < 4:
					webs += 1
				if hp <= 0:
					return {"win": false, "reason": "hp"}

	return {"win": false, "reason": "moves"}


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	print("| Nivel | Ep | Tag | Forma | Mov | HP Enem | Aleatorio | Casual | Muerte PG% | Optimo |")
	print("|---:|---:|---|---|---:|---:|---:|---:|---:|---:|")
	for lvl in SAMPLE_LEVELS:
		var def := CombatLevels.generate(lvl)
		var tot_hp := 0
		for e in def["enemies"]:
			tot_hp += int(e["hp"])
		var rates := {}
		var casual_hp_deaths := 0
		var casual_total := 0
		for prof in PROFILES:
			var wins := 0
			var total := 0
			for h in HEROES:
				for r in RUNS:
					total += 1
					var sim := _simulate_one(rng, def, h, prof)
					if bool(sim["win"]):
						wins += 1
					elif prof == "Casual" and str(sim.get("reason", "")) == "hp":
						casual_hp_deaths += 1
					if prof == "Casual":
						casual_total += 1
			rates[prof] = 100.0 * float(wins) / float(total)
		var death_pct := 100.0 * float(casual_hp_deaths) / float(maxi(1, casual_total))
		print("| %d | %d | %s | %s | %d | %d | %.1f%% | %.1f%% | %.1f%% | %.1f%% |" % [
			lvl, int(def["episode"]) + 1, str(def["tag"]), str(def["shape"]), int(def["moves"]), tot_hp,
			rates["Aleatorio"], rates["Casual"], death_pct, rates["Optimo"]
		])
	quit(0)
