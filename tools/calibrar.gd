extends SceneTree
## Headless combat calibration bot (GDD §11.5): simulates 200 fights per hero.

func _init() -> void:
	for hid in ["ulf", "hildur", "theobald", "elowen"]:
		var wins_w1 := _sim_wave(hid, ["goblin", "goblin", "chaman"], 200)
		var wins_boss := _sim_wave(hid, ["rasca", "chaman", "artificiero"], 200)
		print("CALIBRACION %-9s | Oleada 1: %3d/200 (%5.1f%%) | Jefe Rasca: %3d/200 (%5.1f%%)" % [
			hid, wins_w1, wins_w1 * 0.5, wins_boss, wins_boss * 0.5
		])
	quit(0)


func _sim_wave(hid: String, roster: Array, runs: int) -> int:
	var hd := Rules.get_hero(hid)
	var wins := 0
	for s in runs:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + s
		var hp: int = int(hd["hp"])
		var ac: int = int(hd["ac"])
		var foes := []
		for eid in roster:
			var ed := Rules.get_enemy(eid)
			foes.append({"id": eid, "hp": int(ed["hp"]), "ac": int(ed["ac"]), "atk": int(ed["atk"]), "ds": int(ed["dmg_sides"]), "db": int(ed["dmg_bonus"]), "name": ed["name"]})
		var turn := 0
		while hp > 0 and turn < 60:
			turn += 1
			var target = null
			for f in foes:
				if f["hp"] > 0:
					target = f
					break
			if target == null:
				break
			# Simulate ~1.35 player sword/rune actions per round, plus occasional potion heal.
			var res := Rules.resolve_hero_attack(rng, hid, target["ac"], rng.randi_range(0, 1), {})
			if res["hit"]:
				target["hp"] = maxi(0, target["hp"] - int(res["damage"]))
			if rng.randf() < 0.25:
				var hres := Rules.resolve_heal(rng, hid, 0, false, false)
				hp = mini(int(hd["hp"]), hp + int(hres["heal"]) / 2)
			for f in foes:
				if f["hp"] > 0 and turn % 3 == 0:
					var er := Rules.resolve_enemy_attack(rng, f["name"], f["atk"], f["ds"], f["db"], ac, {"arcane_shield_ready": hid == "theobald"})
					if er["hit"]:
						hp = maxi(0, hp - int(er["damage"]))
		if hp > 0:
			wins += 1
	return wins
