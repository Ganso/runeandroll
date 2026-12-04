class_name CombatLevels
extends RefCounted
## Procedural Candy Crush-style combat levels starting at level 1 (N >= 1).
## Each level N is 100% deterministic from its seed and uses a sawtooth episode curve (10 levels/episode).

const FIRST_PROCEDURAL := 1
const EPISODE := 10
const SEED_K := 1000003
const SEED_ADD := 17
const SAVE_PATH := "user://progreso_niveles.json"

const EPISODE_NAMES := [
	"Sendas de Musgoviejo",
	"Bosques de Telaraña",
	"Fragua Kobold",
	"Cripta Ósea",
	"Bastión de Rasca",
]


static func level_seed(n: int) -> int:
	return n * SEED_K + SEED_ADD


static func episode_index(n: int) -> int:
	return maxi(0, (n - FIRST_PROCEDURAL) / EPISODE)


static func episode_name(ep: int) -> String:
	if ep >= 0 and ep < EPISODE_NAMES.size():
		return EPISODE_NAMES[ep]
	return "Mazmorra Infinita %d" % (ep + 1)


static func tag(n: int) -> String:
	var idx := (maxi(FIRST_PROCEDURAL, n) - FIRST_PROCEDURAL) % EPISODE
	if idx == 0:
		return "respiro"
	if idx == 4 or idx == 7:
		return "dificil"
	if idx == 9:
		return "jefe"
	return "normal"


static func difficulty(n: int, t: String) -> float:
	var ep := episode_index(n)
	var idx := (maxi(FIRST_PROCEDURAL, n) - FIRST_PROCEDURAL) % EPISODE
	var off: float = {"respiro": -0.14, "normal": 0.0, "dificil": 0.14, "jefe": 0.24}.get(t, 0.0)
	return clampf(1.0 - exp(-float(ep) / 3.5) + 0.14 * float(idx) / 9.0 + off, 0.0, 1.35)


static func shape_for_level(n: int) -> String:
	var shapes: Array[String] = BoardShapes.campaign_shapes()
	if shapes.is_empty():
		return "cuadro8"
	if n == FIRST_PROCEDURAL:
		return "esquinas" if shapes.has("esquinas") else shapes[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed(n)
	var pick := shapes[rng.randi_range(0, shapes.size() - 1)]
	if n > FIRST_PROCEDURAL and pick == shape_for_level(n - 1):
		pick = shapes[(shapes.find(pick) + 1) % shapes.size()]
	return pick


static func _enemy_pool(n: int) -> Array[String]:
	var pool: Array[String] = ["goblin", "arana", "trampero", "chaman"]
	if n >= 5:
		pool.append("esqueleto")
	if n >= 7:
		pool.append("artificiero")
	return pool


static func _scaled_enemy(eid: String, hp_mult: float, ac_bonus: int, atk_bonus: int, dmg_bonus: int) -> Dictionary:
	var base := Rules.get_enemy(eid)
	return {
		"id": eid,
		"name": str(base["name"]),
		"hp": maxi(10, int(round(float(base["hp"]) * hp_mult))),
		"ac": int(base["ac"]) + ac_bonus,
		"atk": int(base["atk"]) + atk_bonus,
		"dmg_sides": int(base["dmg_sides"]),
		"dmg_bonus": int(base["dmg_bonus"]) + dmg_bonus,
		"intent": str(base["intent"]),
	}


static func generate(n: int) -> Dictionary:
	var lvl := maxi(FIRST_PROCEDURAL, n)
	var ep := episode_index(lvl)
	var t := tag(lvl)
	var d := difficulty(lvl, t)
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed(lvl)

	var shape := shape_for_level(lvl)
	var colors := 5 if (t == "respiro" and ep == 0) else 6
	var hero_level := clampi(1 + (ep / 2), 1, 5)

	# Enemy roster & scaling tuned against realistic Monte Carlo multi-profile simulation.
	var hp_mult := 1.00 + 0.42 * log(1.0 + float(lvl - 1) / 8.0) + 0.16 * d
	var ac_bonus := mini(2, (lvl - 1) / 18)
	var atk_bonus := mini(3, (lvl - 1) / 14 + (1 if t == "jefe" and lvl >= 20 else 0))
	var dmg_bonus := mini(3, (lvl - 1) / 14 + (1 if (t == "dificil" or t == "jefe") and lvl >= 15 else 0))

	var count := 3
	if (lvl <= 4 and (t == "respiro" or t == "normal")) or t == "jefe":
		count = 2

	var pool := _enemy_pool(lvl)
	var enemies_out: Array[Dictionary] = []
	if t == "jefe":
		enemies_out.append(_scaled_enemy("rasca", hp_mult * 0.86, ac_bonus, atk_bonus, mini(2, dmg_bonus)))
		for i in range(1, count):
			var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
			enemies_out.append(_scaled_enemy(eid, hp_mult, ac_bonus, atk_bonus, dmg_bonus))
	else:
		for i in count:
			var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
			enemies_out.append(_scaled_enemy(eid, hp_mult, ac_bonus, atk_bonus, dmg_bonus))

	# Total enemy HP determines the base move budget (~3.45 dmg/move average with cascades & power-ups).
	var total_hp := 0
	for ed in enemies_out:
		total_hp += int(ed["hp"])
	var slack: float = {"respiro": 1.18, "normal": 1.02, "dificil": 0.92, "jefe": 0.98}.get(t, 1.0)
	var moves := clampi(int(round((float(total_hp) / 3.45) * slack)), 14, 44)
	var init_step := clampf(0.32 + 0.04 * log(1.0 + float(lvl - 1) / 8.0) + 0.03 * d, 0.32, 0.46)

	var init_frost := 0
	var init_webs := 0
	var init_bombs := 0
	if lvl >= 3:
		init_frost = clampi(1 + int(floor(2.4 * d)), 1, 5)
	if lvl >= 5:
		init_webs = clampi(1 + int(floor(2.0 * d)), 1, 4)
	if lvl >= 7 and (t == "dificil" or t == "jefe" or rng.randf() < 0.45):
		init_bombs = 1 if d < 0.75 else 2

	return {
		"n": lvl,
		"episode": ep,
		"episode_name": episode_name(ep),
		"tag": t,
		"difficulty": d,
		"shape": shape,
		"colors": colors,
		"hero_level": hero_level,
		"moves": moves,
		"init_step": init_step,
		"enemies": enemies_out,
		"init_frost": init_frost,
		"init_webs": init_webs,
		"init_bombs": init_bombs,
		"bomb_fuse": 4 if lvl < 11 else 3,
		"bg": "mazmorra" if (t == "jefe" or ep >= 2) else "musgoviejo",
	}


static func calc_stars(moves_left: int, moves_max: int, hp: int, hp_max: int) -> int:
	if moves_max <= 0 or hp_max <= 0:
		return 1
	if moves_left >= int(ceil(float(moves_max) * 0.30)) and hp >= int(ceil(float(hp_max) * 0.65)):
		return 3
	if moves_left >= int(ceil(float(moves_max) * 0.15)) and hp >= int(ceil(float(hp_max) * 0.40)):
		return 2
	return 1


static func default_shop() -> Dictionary:
	return {"bonus_hp": 0, "bonus_dmg": 0, "bonus_moves": 0, "bonus_mana": 0}


static func default_progress() -> Dictionary:
	return {"v": 2, "unlocked_until": FIRST_PROCEDURAL, "stars": {}, "gold": 0, "shop": default_shop()}


static func migrate_progress(d: Dictionary) -> Dictionary:
	if int(d.get("v", 1)) >= 2:
		return d
	var old_un := int(d.get("unlocked_until", 9))
	d["unlocked_until"] = maxi(FIRST_PROCEDURAL, old_un - 8)
	var old_stars: Dictionary = d.get("stars", {}) if (d.get("stars") is Dictionary) else {}
	var new_stars := {}
	for k in old_stars.keys():
		var kn := int(str(k))
		if kn >= 9:
			new_stars[str(kn - 8)] = int(old_stars[k])
		elif kn >= 1:
			new_stars[str(kn)] = int(old_stars[k])
	d["stars"] = new_stars
	d["v"] = 2
	return d


static func load_progress(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return default_progress()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return default_progress()
	var d: Dictionary = parsed
	if not d.has("unlocked_until"):
		d["unlocked_until"] = FIRST_PROCEDURAL
	if not (d.get("stars") is Dictionary):
		d["stars"] = {}
	if not d.has("gold"):
		d["gold"] = 0
	var sh: Variant = d.get("shop", {})
	var base_sh := default_shop()
	if not (sh is Dictionary):
		d["shop"] = base_sh
	else:
		for sk in base_sh.keys():
			if not sh.has(sk):
				sh[sk] = base_sh[sk]
		d["shop"] = sh
	if int(d.get("v", 1)) < 2:
		d = migrate_progress(d)
		save_progress(d, path)
	return d


static func save_progress(state: Dictionary, path: String = SAVE_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state, "\t"))
	f.flush()
	f.close()
	return true


static func record_victory(state: Dictionary, n: int, stars: int) -> Dictionary:
	var stars_dict: Dictionary = state.get("stars", {})
	var key := str(n)
	stars_dict[key] = maxi(int(stars_dict.get(key, 0)), clampi(stars, 1, 3))
	state["stars"] = stars_dict
	state["unlocked_until"] = maxi(int(state.get("unlocked_until", FIRST_PROCEDURAL)), n + 1)
	save_progress(state)
	return state


static func total_stars(state: Dictionary) -> int:
	var total := 0
	var stars_dict: Dictionary = state.get("stars", {})
	for k in stars_dict.keys():
		total += int(stars_dict[k])
	return total


static func shop_catalog(state: Dictionary) -> Array[Dictionary]:
	var sh: Dictionary = state.get("shop", default_shop())
	var cur_hp := int(sh.get("bonus_hp", 0))
	var cur_dmg := int(sh.get("bonus_dmg", 0))
	var cur_mov := int(sh.get("bonus_moves", 0))
	var cur_mana := int(sh.get("bonus_mana", 0))
	var t_hp := cur_hp / 2
	return [
		{
			"id": "hp",
			"name": "Coraza rúnica (+2 PG máx.)",
			"desc": "Aumenta la vida máxima de tus héroes (%d/10)." % cur_hp,
			"cost": 40 + t_hp * 35,
			"maxed": cur_hp >= 10,
		},
		{
			"id": "dmg",
			"name": "Filo afilado (+1 daño)",
			"desc": "Tus ataques con Espadas suman daño permanente (%d/3)." % cur_dmg,
			"cost": 60 + cur_dmg * 55,
			"maxed": cur_dmg >= 3,
		},
		{
			"id": "moves",
			"name": "Botas de agilidad (+1 mov.)",
			"desc": "Cada nivel empieza con movimientos extra (%d/4)." % cur_mov,
			"cost": 50 + cur_mov * 45,
			"maxed": cur_mov >= 4,
		},
		{
			"id": "mana",
			"name": "Amuleto arcano (+1 maná inicial)",
			"desc": "Empiezas cada nivel con más maná disponible (%d/4)." % cur_mana,
			"cost": 45 + cur_mana * 40,
			"maxed": cur_mana >= 4,
		},
	]


static func buy_shop_item(state: Dictionary, item_id: String, path: String = SAVE_PATH) -> Dictionary:
	var sh: Dictionary = state.get("shop", default_shop())
	if not (state.get("shop") is Dictionary):
		sh = default_shop()
	var item := {}
	for it in shop_catalog(state):
		if str(it["id"]) == item_id:
			item = it
			break
	if item.is_empty():
		return {"ok": false, "reason": "Artículo desconocido"}
	if bool(item["maxed"]):
		return {"ok": false, "reason": "Mejora al máximo"}
	var cost := int(item["cost"])
	var g := int(state.get("gold", 0))
	if g < cost:
		return {"ok": false, "reason": "Oro insuficiente (%d/%d)" % [g, cost]}
	state["gold"] = g - cost
	match item_id:
		"hp":
			sh["bonus_hp"] = mini(10, int(sh.get("bonus_hp", 0)) + 2)
		"dmg":
			sh["bonus_dmg"] = mini(3, int(sh.get("bonus_dmg", 0)) + 1)
		"moves":
			sh["bonus_moves"] = mini(4, int(sh.get("bonus_moves", 0)) + 1)
		"mana":
			sh["bonus_mana"] = mini(4, int(sh.get("bonus_mana", 0)) + 1)
	state["shop"] = sh
	save_progress(state, path)
	return {"ok": true, "reason": "Comprado"}


static func reset_progress(path: String = SAVE_PATH) -> Dictionary:
	var fresh := default_progress()
	save_progress(fresh, path)
	return fresh
