extends SceneTree
## Automated combat & Chapter 1 balance study (Auto vs Manual Casual vs Manual Optimo).
## Run: ~/bin/godot-4-fp --headless --path . --script tools/estudio_balanceo.gd

const RUNS := 300
const HEROES := ["ulf", "hildur", "theobald", "elowen"]
const PROFILES := ["auto", "manual_casual", "manual_optimo"]

const PROFILE_CFG := {
	"auto": {
		"label": "Automático (0.5.1 corregido)",
		"sec_per_move": 4.5,
		"sword_prob": 0.18,
		"heal_prob": 0.17,
		"mana_prob": 0.17,
		"shield_prob": 0.17,
		"extra_prob": 0.0,
		"crit_prob": 0.0,
		"impulse_prob": 0.0,
		"rune_prob": 0.15,
		"defuse_prob": 0.20,
		"enemies_per_round": 0.34,
	},
	"manual_casual": {
		"label": "Manual Casual",
		"sec_per_move": 2.2,
		"sword_prob": 0.34,
		"heal_prob": 0.20,
		"mana_prob": 0.18,
		"shield_prob": 0.16,
		"extra_prob": 0.20,
		"crit_prob": 0.05,
		"impulse_prob": 0.12,
		"rune_prob": 0.65,
		"defuse_prob": 0.70,
		"enemies_per_round": 0.34,
	},
	"manual_optimo": {
		"label": "Manual Óptimo",
		"sec_per_move": 1.8,
		"sword_prob": 0.38,
		"heal_prob": 0.20,
		"mana_prob": 0.20,
		"shield_prob": 0.14,
		"extra_prob": 0.35,
		"crit_prob": 0.15,
		"impulse_prob": 0.32,
		"rune_prob": 0.90,
		"defuse_prob": 0.90,
		"enemies_per_round": 0.34,
	},
}


func _init() -> void:
	print("=== ESTUDIO DE BALANCEO RUNE & ROLL (0.5.1, N=%d por celda) ===" % RUNS)
	print("\n## 1. Combates individuales (estado actual 0.5.1)")
	for sc in [
		{"name": "Oleada 1 (Claro: 2 Goblins)", "roster": ["goblin", "goblin"]},
		{"name": "Oleada 2 (Campamento: Goblin + Artificiero + Trampero)", "roster": ["goblin", "artificiero", "trampero"]},
		{"name": "Jefe Rasca (Guarida: Rasca + Chamán + Artificiero)", "roster": ["rasca", "chaman", "artificiero"]},
	]:
		print("\n### " + sc["name"])
		print("| Perfil | Héroe | Victoria % | Turnos med. | Duración med. | Bajas enem. (si pierde) |")
		print("|---|---|---:|---:|---:|---:|")
		for p in PROFILES:
			for h in HEROES:
				var r := _sim_combat(h, sc["roster"], p, 1, 0, {})
				print("| %s | %s | %.1f%% | %.1f | %.0f s | %.1f/%d |" % [
					PROFILE_CFG[p]["label"], h.capitalize(), r["win_pct"], r["avg_turns"], r["avg_sec"], r["avg_kills_loss"], sc["roster"].size()
				])

	print("\n## 2. Capítulo 1 completo (6 nodos: Claro -> Puente d20 -> Campamento -> Hoguera -> Tienda -> Rasca)")
	print("| Perfil | Héroe | Completa Cap. 1 | Nodos med. | Duración total | PG fin (si gana) |")
	print("|---|---|---:|---:|---:|---:|")
	for p in PROFILES:
		for h in HEROES:
			var rc := _sim_chapter1(h, p, {})
			print("| %s | %s | %.1f%% | %.2f / 6 | %.0f s | %.1f |" % [
				PROFILE_CFG[p]["label"], h.capitalize(), rc["win_pct"], rc["avg_nodes"], rc["avg_sec"], rc["avg_hp_win"]
			])

	print("\n## 3. Simulación de ajuste propuesto (Auto lento/desfavorable + Theobald/Elowen equilibrados)")
	print("| Perfil | Héroe | Completa Cap. 1 | Oleada 1 % | Jefe Rasca % | Duración Cap. 1 |")
	print("|---|---|---:|---:|---:|---:|")
	var tuned := {
		"auto_atk_pen": -1,
		"auto_sec_per_move": 5.5,
		"theobald_hp": 16,
		"elowen_hp": 17,
		"proyectil_bonus": 1,
	}
	for p in PROFILES:
		for h in HEROES:
			var rc := _sim_chapter1(h, p, tuned)
			var w1 := _sim_combat(h, ["goblin", "goblin"], p, 1, 0, tuned)
			var boss := _sim_combat(h, ["rasca", "chaman", "artificiero"], p, 1, 0, tuned)
			print("| %s | %s | %.1f%% | %.1f%% | %.1f%% | %.0f s |" % [
				PROFILE_CFG[p]["label"], h.capitalize(), rc["win_pct"], w1["win_pct"], boss["win_pct"], rc["avg_sec"]
			])

	print("\nSTUDY_DONE")
	quit(0)


func _sim_combat(hid: String, roster: Array, profile: String, hero_lvl: int, bonus_dmg: int, tuned: Dictionary, start_hp := -1, bonus_max_hp := 0) -> Dictionary:
	var cfg: Dictionary = PROFILE_CFG[profile]
	var hd := Rules.get_hero(hid)
	var base_hp := int(hd["hp"])
	if hid == "theobald" and tuned.has("theobald_hp"):
		base_hp = int(tuned["theobald_hp"])
	elif hid == "elowen" and tuned.has("elowen_hp"):
		base_hp = int(tuned["elowen_hp"])
	var max_hp := base_hp + (hero_lvl - 1) * 2 + bonus_max_hp
	var wins := 0
	var total_turns := 0
	var total_kills_loss := 0
	var total_hp_win := 0
	var losses := 0

	for s in RUNS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2000 + s * 17 + hid.hash() % 97
		var res_one := _run_single_fight(rng, hid, roster, cfg, hero_lvl, bonus_dmg, tuned, start_hp if start_hp > 0 else max_hp, max_hp, profile)
		total_turns += int(res_one["turns"])
		if bool(res_one["win"]):
			wins += 1
			total_hp_win += int(res_one["hp"])
		else:
			losses += 1
			total_kills_loss += int(res_one["kills"])

	var avg_t := float(total_turns) / float(RUNS)
	var sec_move := float(tuned.get("auto_sec_per_move", cfg["sec_per_move"])) if profile == "auto" else float(cfg["sec_per_move"])
	return {
		"win_pct": float(wins) * 100.0 / float(RUNS),
		"avg_turns": avg_t,
		"avg_sec": avg_t * sec_move,
		"avg_kills_loss": float(total_kills_loss) / float(maxi(1, losses)),
		"avg_hp_win": float(total_hp_win) / float(maxi(1, wins)),
	}


func _run_single_fight(rng: RandomNumberGenerator, hid: String, roster: Array, cfg: Dictionary, hero_lvl: int, bonus_dmg: int, tuned: Dictionary, init_hp: int, max_hp: int, profile: String) -> Dictionary:
	var hd := Rules.get_hero(hid)
	var hp := init_hp
	var ac: int = int(hd["ac"])
	var mana := 2
	var max_mana: int = int(hd["max_mana"])
	var guard := 0
	var furia_left := 0
	var smite_ready := false
	var mark_left := 0
	var bonus_atk := (hero_lvl - 1) / 2
	if profile == "auto" and tuned.has("auto_atk_pen"):
		bonus_atk += int(tuned["auto_atk_pen"])

	var foes := []
	for eid in roster:
		var ed := Rules.get_enemy(eid)
		foes.append({
			"id": eid,
			"name": ed["name"],
			"hp": int(ed["hp"]),
			"ac": int(ed["ac"]),
			"atk": int(ed["atk"]),
			"ds": int(ed["dmg_sides"]),
			"db": int(ed["dmg_bonus"]),
			"init": rng.randf_range(0.0, 0.3),
			"bomb_cd": 0,
		})

	var turns := 0
	while hp > 0 and turns < 80:
		turns += 1
		var target = null
		for f in foes:
			if f["hp"] > 0:
				target = f
				break
		if target == null:
			break

		# Optional rune usage before board move
		if rng.randf() < float(cfg["rune_prob"]):
			if hid == "ulf" and mana >= 4 and furia_left == 0:
				mana -= 4
				furia_left = 3
			elif hid == "hildur" and mana >= 3 and hp <= max_hp - 5:
				mana -= 3
				hp = mini(max_hp, hp + 6)
			elif hid == "hildur" and mana >= 4 and not smite_ready:
				mana -= 4
				smite_ready = true
			elif hid == "theobald" and mana >= 2:
				mana -= 2
				var p_bonus := 1 + int(tuned.get("proyectil_bonus", 0))
				for _d in 3:
					if target["hp"] > 0:
						target["hp"] = maxi(0, int(target["hp"]) - (rng.randi_range(1, 2) + p_bonus))
			elif hid == "elowen" and mana >= 2 and mark_left == 0:
				mana -= 2
				mark_left = 3

		# Defuse an active bomb if player notices it
		var defused := false
		for f in foes:
			if f["bomb_cd"] > 0 and rng.randf() < float(cfg["defuse_prob"]):
				f["bomb_cd"] = 0
				defused = true
				break

		if not defused:
			var roll := rng.randf()
			var extra := rng.randi_range(1, 3) if rng.randf() < float(cfg["extra_prob"]) else 0
			var crit := rng.randf() < float(cfg["crit_prob"])
			var imp := rng.randf() < float(cfg["impulse_prob"])
			if roll < float(cfg["sword_prob"]) or (hp > max_hp * 0.65 and roll < float(cfg["sword_prob"]) + float(cfg["heal_prob"]) * 0.5):
				var opts := {
					"forced_crit": crit,
					"advantage": imp,
					"furia": furia_left > 0,
					"castigo": smite_ready,
					"presa": mark_left > 0,
					"bonus_atk": bonus_atk,
					"bonus_dmg": bonus_dmg + (hero_lvl - 1),
				}
				var res := Rules.resolve_hero_attack(rng, hid, int(target["ac"]), extra, opts)
				if bool(res["hit"]):
					target["hp"] = maxi(0, int(target["hp"]) - int(res["damage"]))
					if furia_left > 0:
						furia_left -= 1
					if smite_ready:
						smite_ready = false
					if mark_left > 0:
						mark_left -= 1
			elif roll < float(cfg["sword_prob"]) + float(cfg["heal_prob"]):
				var hres := Rules.resolve_heal(rng, hid, extra, imp, crit)
				hp = mini(max_hp, hp + int(hres["heal"]))
			elif roll < float(cfg["sword_prob"]) + float(cfg["heal_prob"]) + float(cfg["mana_prob"]):
				mana = mini(max_mana, mana + 2 + extra)
			elif roll < float(cfg["sword_prob"]) + float(cfg["heal_prob"]) + float(cfg["mana_prob"]) + float(cfg["shield_prob"]):
				guard = maxi(guard, 2)

		# Enemy initiative & bombs
		for f in foes:
			if f["hp"] <= 0:
				continue
			if f["bomb_cd"] > 0:
				f["bomb_cd"] -= 1
				if f["bomb_cd"] == 0:
					var bres := Rules.resolve_bomb_damage(rng)
					var bdmg := int(bres["damage"])
					if furia_left > 0:
						bdmg = maxi(1, bdmg / 2)
					hp = maxi(0, hp - bdmg)
			f["init"] += float(cfg["enemies_per_round"])
			if f["init"] >= 1.0 and hp > 0:
				f["init"] -= 1.0
				var eopts := {
					"disadvantage": guard > 0,
					"resistance": furia_left > 0,
					"arcane_shield_ready": hid == "theobald" and mana >= 1,
				}
				var er := Rules.resolve_enemy_attack(rng, f["name"], int(f["atk"]), int(f["ds"]), int(f["db"]), ac, eopts)
				if bool(er.get("arcane_shield_used", false)):
					mana = maxi(0, mana - 1)
				if bool(er["hit"]):
					hp = maxi(0, hp - int(er["damage"]))
				if (f["id"] == "artificiero" or f["id"] == "rasca") and f["bomb_cd"] == 0 and rng.randf() < 0.4:
					f["bomb_cd"] = 3
		if guard > 0:
			guard -= 1

	var kills := 0
	for f in foes:
		if f["hp"] <= 0:
			kills += 1
	return {
		"win": hp > 0 and kills == foes.size(),
		"hp": maxi(0, hp),
		"turns": turns,
		"kills": kills,
	}


func _sim_chapter1(hid: String, profile: String, tuned: Dictionary) -> Dictionary:
	var cfg: Dictionary = PROFILE_CFG[profile]
	var hd := Rules.get_hero(hid)
	var base_hp := int(hd["hp"])
	if hid == "theobald" and tuned.has("theobald_hp"):
		base_hp = int(tuned["theobald_hp"])
	elif hid == "elowen" and tuned.has("elowen_hp"):
		base_hp = int(tuned["elowen_hp"])
	var sec_move := float(tuned.get("auto_sec_per_move", cfg["sec_per_move"])) if profile == "auto" else float(cfg["sec_per_move"])

	var wins := 0
	var total_nodes := 0
	var total_turns := 0
	var total_hp_win := 0
	for s in RUNS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5000 + s * 31 + hid.hash() % 113
		var st := Expedition.new_run(hid)
		var max_hp := base_hp
		var hp := max_hp
		var lvl := 1
		var bonus_dmg := 0
		var cleared := 0

		# Node 0: Claro (2 goblins)
		var f0 := _run_single_fight(rng, hid, ["goblin", "goblin"], cfg, lvl, bonus_dmg, tuned, hp, max_hp, profile)
		total_turns += int(f0["turns"])
		if not bool(f0["win"]):
			total_nodes += cleared
			continue
		cleared += 1
		hp = int(f0["hp"])
		st["gold"] = int(st["gold"]) + 16
		lvl = 2
		max_hp += 2

		# Node 1: Puente de Piedra (d20 + 2 vs CD 11)
		var ev := Expedition.resolve_skill_check(rng, 2, 11)
		if bool(ev["success"]):
			st["gold"] = int(st["gold"]) + 12
		else:
			hp = maxi(1, hp - 3)
		cleared += 1

		# Node 2: Campamento (goblin + artificiero + trampero)
		var f2 := _run_single_fight(rng, hid, ["goblin", "artificiero", "trampero"], cfg, lvl, bonus_dmg, tuned, hp, max_hp, profile)
		total_turns += int(f2["turns"])
		if not bool(f2["win"]):
			total_nodes += cleared
			continue
		cleared += 1
		hp = int(f2["hp"])
		st["gold"] = int(st["gold"]) + 24

		# Node 3: Hoguera
		st["hp"] = hp
		var camp := Expedition.apply_campfire(st, max_hp, 0.45)
		hp = int(camp["hp"])
		cleared += 1

		# Node 4: Tienda (compra piedra o amuleto si tiene oro y no es auto)
		if profile != "auto":
			if int(st["gold"]) >= 14:
				Expedition.buy_shop_item(st, "piedra_afilado", max_hp)
				bonus_dmg = int(st.get("bonus_damage", 0))
			if int(st["gold"]) >= 12:
				Expedition.buy_shop_item(st, "amuleto_roble", max_hp)
				max_hp = int(st.get("max_hp", max_hp))
				hp = int(st.get("hp", hp))
		cleared += 1

		# Node 5: Guarida de Rasca
		var f5 := _run_single_fight(rng, hid, ["rasca", "chaman", "artificiero"], cfg, lvl, bonus_dmg, tuned, hp, max_hp, profile)
		total_turns += int(f5["turns"])
		if bool(f5["win"]):
			cleared += 1
			wins += 1
			total_hp_win += int(f5["hp"])
		total_nodes += cleared

	return {
		"win_pct": float(wins) * 100.0 / float(RUNS),
		"avg_nodes": float(total_nodes) / float(RUNS),
		"avg_sec": float(total_turns) / float(RUNS) * sec_move,
		"avg_hp_win": float(total_hp_win) / float(maxi(1, wins)),
	}
