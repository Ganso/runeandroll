class_name CombatLevels
extends RefCounted

const SafeFile = preload("res://scripts/sim/secure_save.gd")
## Procedural Candy Crush-style combat levels starting at level 1 (N >= 1).
## Each level N is 100% deterministic from its seed and uses a sawtooth episode curve (10 levels/episode).

const FIRST_PROCEDURAL := 1
const EPISODE := 10
const SEED_K := 1000003
const SEED_ADD := 17
const SAVE_PATH := "user://progreso_niveles.json"
const LEVEL_XP := [0, 0, 750, 2150, 4200, 6800, 10000, 14000, 19000]

const RIVER_STAGES := {
	51: [["porter", "goblin"], "cuadro8", 24, 0, 0],
	52: [["porter", "arana"], "esquinas", 24, 0, 0],
	53: [["keeper", "goblin"], "cuadro8", 25, 0, 0],
	54: [["keeper", "chaman"], "pilares", 26, 1, 0],
	55: [["porter", "keeper", "goblin"], "puente", 28, 0, 0],
	56: [["porter", "esqueleto"], "escudo", 26, 0, 1],
	57: [["keeper", "trampero"], "esquinas", 25, 1, 0],
	58: [["keeper", "arana", "goblin"], "hueco", 27, 0, 1],
	59: [["porter", "keeper"], "cuadro8", 27, 0, 0],
	60: [["caballero_cripta", "porter"], "escudo", 34, 1, 0],
	61: [["porter", "goblin"], "esquinas", 25, 0, 0],
	62: [["keeper", "esqueleto"], "pilares", 27, 0, 0],
	63: [["porter", "golem"], "cuadro8", 29, 0, 0],
	64: [["keeper", "chaman"], "cruz", 27, 1, 0],
	65: [["keeper", "porter", "arana"], "puente", 29, 0, 0],
	66: [["porter", "artificiero"], "escudo", 27, 0, 0],
	67: [["keeper", "golem"], "esquinas", 30, 0, 0],
	68: [["keeper", "porter", "esqueleto"], "reloj", 30, 1, 0],
	69: [["keeper", "porter"], "pilares", 28, 0, 0],
	70: [["wheel"], "cuadro8", 42, 0, 0],
}

const COURT := {
	71: [["rook"], "esquinas", 24, 0, 0],
	72: [["bishop"], "puente", 24, 0, 0],
	73: [["rook","arana"], "escudo", 32, 0, 1],
	74: [["bishop","goblin"], "cruz", 32, 2, 0],
	75: [["rook","bishop"], "reloj", 34, 0, 0],
	76: [["bishop","trampero"], "pilares", 36, 1, 0],
	77: [["rook","artificiero"], "hueco", 36, 0, 1],
	78: [["bishop","rook","goblin"], "puente", 40, 0, 0],
	79: [["rook","chaman"], "esquinas", 38, 0, 2],
	80: [["queen"], "cuadro8", 42, 0, 0],
}
const EPISODE_NAMES := [
	"Primer gambito", "La apertura", "Asedio", "La diagonal",
	"Pinza doble", "Contracorriente", "Engranajes", "La corte roja"
]
const EPISODE_NAMES_EN := [
	"First Gambit", "Opening", "Siege", "The Diagonal",
	"Double Pin", "Upstream", "Clockwork", "Red Court"
]


static func contract(n: int) -> Array:
	if n < 3:
		return []
	var kinds := ["escudo","espada","oro","mana","pocion"]
	var first := (n + episode_index(n)) % kinds.size()
	return [kinds[first], kinds[(first + 1 + episode_index(n) % 4) % kinds.size()]]


static func league_rank(progress: Dictionary) -> int:
	var stars := total_stars(progress)
	return int(stars >= 3) + int(stars >= 12) + int(stars >= 30)


static func level_seed(n: int) -> int:
	return n * SEED_K + SEED_ADD


static func episode_index(n: int) -> int:
	return maxi(0, (n - FIRST_PROCEDURAL) / EPISODE)


static func episode_name(ep: int) -> String:
	if ep >= 0 and ep < EPISODE_NAMES.size():
		return EPISODE_NAMES_EN[ep] if I18n.is_en() else EPISODE_NAMES[ep]
	return I18n.pick("Mazmorra Infinita %d", "Endless Dungeon %d") % (ep + 1)


static func tag_label(t: String) -> String:
	match t:
		"respiro":
			return I18n.pick("Respiro", "Breather")
		"dificil":
			return I18n.pick("Difícil", "Hard")
		"jefe":
			return I18n.pick("Jefe", "Boss")
		_:
			return I18n.pick("Normal", "Standard")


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
	if COURT.has(n):
		return COURT[n][1]
	if RIVER_STAGES.has(n):
		return str(RIVER_STAGES[n][1])
	return _legacy_shape_for_level(n)


static func _legacy_shape_for_level(n: int) -> String:
	var shapes: Array[String] = BoardShapes.campaign_shapes()
	if shapes.is_empty():
		return "cuadro8"
	if n == 80:
		return COURT[80][1]
	if n == FIRST_PROCEDURAL:
		return "esquinas" if shapes.has("esquinas") else shapes[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed(n)
	var pick := shapes[rng.randi_range(0, shapes.size() - 1)]
	if n > FIRST_PROCEDURAL and pick == _legacy_shape_for_level(n - 1):
		pick = shapes[(shapes.find(pick) + 1) % shapes.size()]
	return pick


static func _enemy_pool(n: int) -> Array[String]:
	var pool: Array[String] = ["goblin"]
	for pair in [[2,"arana"],[3,"trampero"],[5,"esqueleto"],[7,"artificiero"],[9,"chaman"],
			[11,"rook"],[15,"golem"],[21,"cultista"],[31,"bishop"]]:
		if n >= pair[0]:
			pool.append(pair[1])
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


static func level_for_xp(xp: int) -> int:
	var lvl := 1
	for i in range(2, LEVEL_XP.size()):
		if xp >= LEVEL_XP[i]:
			lvl = i
	return lvl


static func next_level_xp(lvl: int) -> int:
	if lvl + 1 < LEVEL_XP.size():
		return LEVEL_XP[lvl + 1]
	return 0


static func expected_hero_level(n: int) -> int:
	if n < 5:
		return 1
	if n < 11:
		return 2
	if n < 19:
		return 3
	if n < 29:
		return 4
	return 5 if n < 38 else (6 if n < 48 else (7 if n < 58 else 8))


static func victory_xp_bonus(n: int) -> int:
	var ep := episode_index(n)
	if tag(n) == "jefe":
		return 100 + ep * 20
	return 40 + ep * 10


static func generate(n: int) -> Dictionary:
	var lvl := maxi(FIRST_PROCEDURAL, n)
	if RIVER_STAGES.has(lvl) or COURT.has(lvl):
		return _fixed_stage(lvl)
	var ep := episode_index(lvl)
	var t := tag(lvl)
	var d := difficulty(lvl, t)
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed(lvl)

	var shape := shape_for_level(lvl)
	var colors := 5 if (t == "respiro" and ep == 0) else 6
	var hero_level := expected_hero_level(lvl)

	# Enemy roster & scaling tuned against realistic Monte Carlo multi-profile simulation.
	var hp_mult := 1.35 + 0.62 * log(1.0 + float(lvl - 1) / 5.5) + 0.24 * d + (0.20 if lvl >= 30 else 0.0) + 0.008 * float(maxi(0, lvl - 30))
	var ac_bonus := mini(3, (lvl - 1) / 14)
	var atk_bonus := mini(3, (lvl - 1) / 14 + (1 if t == "jefe" and lvl >= 20 else 0))
	var dmg_bonus := mini(3, (lvl - 1) / 12 + (1 if (t == "dificil" or t == "jefe") and lvl >= 18 else 0))

	var count := 3
	if (lvl <= 3 and (t == "respiro" or t == "normal")) or t == "jefe":
		count = 2

	var pool := _enemy_pool(lvl)
	var enemies_out: Array[Dictionary] = []
	if t == "jefe":
		var boss_id := "rasca"
		if ep == 1 or ep == 3:
			boss_id = "caballero_cripta"
		elif ep == 2 or ep >= 4:
			boss_id = "morduk"
		enemies_out.append(_scaled_enemy(boss_id, hp_mult * 0.86, ac_bonus, atk_bonus, mini(3, dmg_bonus)))
		for i in range(1, count):
			var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
			enemies_out.append(_scaled_enemy(eid, hp_mult, ac_bonus, atk_bonus, dmg_bonus))
	else:
		var debut := {2:"arana",3:"trampero",5:"esqueleto",7:"artificiero",9:"chaman",11:"rook",15:"golem",21:"cultista",31:"bishop",41:"rook"}
		for i in count:
			var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
			if i == 0 and debut.has(lvl):
				eid = debut[lvl]
			elif i == 1 and lvl == 41:
				eid = "bishop"
			enemies_out.append(_scaled_enemy(eid, hp_mult, ac_bonus, atk_bonus, dmg_bonus))

	# Total enemy HP and expected hero DPS determine the tight move budget.
	var total_hp := 0
	for ed in enemies_out:
		total_hp += int(ed["hp"])
	var expected_dps := 3.85 + 0.50 * float(hero_level - 1) + (1.05 if hero_level >= 5 else 0.0) + 0.025 * float(lvl - 1)
	var slack: float = {"respiro": 1.15, "normal": 1.00, "dificil": 0.90, "jefe": 0.96}.get(t, 1.00)
	var moves := clampi(int(round((float(total_hp) / expected_dps) * slack)), 14, 42)
	var init_step := clampf(0.32 + 0.035 * log(1.0 + float(lvl - 1) / 7.0) + 0.03 * d, 0.32, 0.45)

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
		"bg": "bastion" if ep >= 4 else ("cripta" if ep == 3 else ("fragua" if ep == 2 else ("mazmorra" if t == "jefe" else ("telarana" if ep == 1 else "musgoviejo")))),
	}


static func _fixed_stage(lvl: int) -> Dictionary:
	var row: Array = COURT[lvl] if COURT.has(lvl) else RIVER_STAGES[lvl]
	var ep := episode_index(lvl)
	var stage_tag := tag(lvl)
	var roster: Array[Dictionary] = []
	for enemy_id in row[0]:
		var scale: float = {"respiro": 2.6, "normal": 3.0, "dificil": 3.1, "jefe": 2.3}[stage_tag]
		if stage_tag == "jefe" and not roster.is_empty():
			scale = 2.6
		roster.append(_scaled_enemy(str(enemy_id), scale, 0 if lvl in [70,80] else 2, 2, 2))
	return {
		"n": lvl,
		"episode": ep,
		"episode_name": episode_name(ep),
		"tag": stage_tag,
		"difficulty": difficulty(lvl, stage_tag),
		"shape": row[1],
		"colors": 6,
		"hero_level": expected_hero_level(lvl),
		"moves": row[2],
		"init_step": {"respiro": 0.32, "normal": 0.35, "dificil": 0.37, "jefe": 0.36}[stage_tag],
		"enemies": roster,
		"init_frost": row[3],
		"init_webs": row[4],
		"init_bombs": 0,
		"bomb_fuse": 3,
		"bg": "bastion" if COURT.has(lvl) else "river" if lvl <= 54 else ("lock" if lvl <= 60 else "mill"),
	}


static func star_targets(moves_max: int, hp_max: int) -> Array[Vector2i]:
	return [Vector2i(ceili(moves_max*0.15),ceili(hp_max*0.40)),
			Vector2i(ceili(moves_max*0.30),ceili(hp_max*0.65))]


static func calc_stars(moves_left: int, moves_max: int, hp: int, hp_max: int) -> int:
	if moves_max <= 0 or hp_max <= 0:
		return 1
	var stars := 1
	for target in star_targets(moves_max,hp_max):
		if moves_left >= target.x and hp >= target.y:
			stars += 1
	return stars


static func default_shop() -> Dictionary:
	return {"bonus_hp": 0, "bonus_dmg": 0, "bonus_moves": 0, "bonus_mana": 0}


static func default_hero_progress() -> Dictionary:
	return {
		"xp": 0,
		"level": 1,
		"bonus_hp": 0,
		"bonus_ac": 0,
		"bonus_atk": 0,
		"bonus_dmg": 0,
		"extra_attack": false,
		"subclass": "",
	}


static func get_hero_progress(state: Dictionary, hero_id: String) -> Dictionary:
	var heroes: Variant = state.get("heroes", {})
	if not (heroes is Dictionary):
		heroes = {}
		state["heroes"] = heroes
	var h: Variant = heroes.get(hero_id, {})
	var base := default_hero_progress()
	if not (h is Dictionary):
		h = base
	else:
		for k in base.keys():
			if not h.has(k):
				h[k] = base[k]
	var sxp := maxi(int(state.get("shared_xp", 0)), int(h.get("xp", 0)))
	state["shared_xp"] = sxp
	h["xp"] = sxp
	heroes[hero_id] = h
	state["heroes"] = heroes
	return h


static func add_hero_xp(state: Dictionary, hero_id: String, amount: int) -> Dictionary:
	var h := get_hero_progress(state, hero_id)
	var new_xp := maxi(0, int(state.get("shared_xp", 0)) + amount)
	state["shared_xp"] = new_xp
	h["xp"] = new_xp
	var heroes_dict: Variant = state.get("heroes", {})
	if heroes_dict is Dictionary:
		for hid in heroes_dict.keys():
			if heroes_dict[hid] is Dictionary:
				heroes_dict[hid]["xp"] = new_xp
	return {
		"xp": new_xp,
		"level": int(h.get("level", 1)),
		"target_level": level_for_xp(new_xp),
	}


static func apply_hero_levelup(state: Dictionary, hero_id: String, new_level: int, choice: int, path: String = SAVE_PATH) -> Dictionary:
	var h := get_hero_progress(state, hero_id)
	h["level"] = new_level
	var out := {}
	if new_level >= 3 and str(h.get("subclass", "")) == "":
		var subs := Rules.get_subclasses(hero_id)
		var picked: Dictionary = subs[clampi(choice, 0, subs.size() - 1)]
		h["subclass"] = str(picked["id"])
		h["bonus_hp"] = int(h.get("bonus_hp", 0)) + 2
		out = {"kind": "subclass", "picked": picked, "hero": h}
	elif new_level >= 6:
		if new_level == 6:
			h["bonus_hp"] = int(h.get("bonus_hp", 0)) + 2
		out = {"kind": "mastery", "hero": h}
	elif choice == 0:
		h["bonus_hp"] = int(h.get("bonus_hp", 0)) + 4
		h["bonus_ac"] = int(h.get("bonus_ac", 0)) + 1
		out = {"kind": "temple", "hero": h}
	else:
		h["bonus_atk"] = int(h.get("bonus_atk", 0)) + 1
		h["bonus_dmg"] = int(h.get("bonus_dmg", 0)) + 1
		if new_level >= 5:
			h["extra_attack"] = true
		out = {"kind": "fuerza", "hero": h}
	if path != "":
		save_progress(state, path)
	return out


static func default_progress() -> Dictionary:
	return {"v": 4, "unlocked_until": FIRST_PROCEDURAL, "stars": {}, "fails": {}, "gold": 0, "shared_xp": 0, "shop": default_shop(), "heroes": {}}


static func migrate_progress(d: Dictionary) -> Dictionary:
	if int(d.get("v", 1)) < 2:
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
	if int(d.get("v", 2)) < 3:
		if not (d.get("heroes") is Dictionary):
			d["heroes"] = {}
		var heroes_dict: Dictionary = d["heroes"]
		var unlocked := int(d.get("unlocked_until", FIRST_PROCEDURAL))
		if heroes_dict.is_empty() and unlocked > FIRST_PROCEDURAL:
			var hid := str(d.get("hero_id", "ulf"))
			if not Rules.HEROES.has(hid):
				hid = "ulf"
			var cleared := unlocked - FIRST_PROCEDURAL
			var retro_xp := mini(LEVEL_XP[LEVEL_XP.size() - 1], cleared * 175)
			var hprog := default_hero_progress()
			hprog["xp"] = retro_xp
			hprog["level"] = 1
			heroes_dict[hid] = hprog
		d["v"] = 3
	if int(d.get("v", 3)) < 4:
		var heroes_v4: Variant = d.get("heroes", {})
		var summed_xp := 0
		if heroes_v4 is Dictionary:
			for hid in heroes_v4.keys():
				if heroes_v4[hid] is Dictionary:
					summed_xp += maxi(0, int(heroes_v4[hid].get("xp", 0)))
		var sxp := maxi(int(d.get("shared_xp", 0)), summed_xp)
		d["shared_xp"] = sxp
		if heroes_v4 is Dictionary:
			for hid in heroes_v4.keys():
				if heroes_v4[hid] is Dictionary:
					heroes_v4[hid]["xp"] = sxp
		d["v"] = 4
	return d


static func _valid_save(value: Dictionary) -> bool:
	return value.get("unlocked_until") is float or value.get("unlocked_until") is int or value.get("stars") is Dictionary


static func load_progress(path: String = SAVE_PATH) -> Dictionary:
	var parsed := SafeFile.read(path, _valid_save)
	if parsed.is_empty():
		return default_progress()
	var d: Dictionary = parsed
	if not d.has("unlocked_until"):
		d["unlocked_until"] = FIRST_PROCEDURAL
	if not (d.get("stars") is Dictionary):
		d["stars"] = {}
	if not d.has("gold"):
		d["gold"] = 0
	if not d.has("shared_xp"):
		d["shared_xp"] = 0
	var sh: Variant = d.get("shop", {})
	var base_sh := default_shop()
	if not (sh is Dictionary):
		d["shop"] = base_sh
	else:
		for sk in base_sh.keys():
			if not sh.has(sk):
				sh[sk] = base_sh[sk]
		d["shop"] = sh
	if not (d.get("heroes") is Dictionary):
		d["heroes"] = {}
	if not (d.get("fails") is Dictionary):
		d["fails"] = {}
	if int(d.get("v", 1)) < 4:
		d = migrate_progress(d)
		save_progress(d, path)
	return d


static func save_progress(state: Dictionary, path: String = SAVE_PATH) -> bool:
	return SafeFile.write(path, state, _valid_save) == OK


static func enemy_hp_scale_for_fails(fails: int) -> float:
	return clampf(1.0 - float(maxi(0, fails)) * 0.12, 0.55, 1.0)


static func get_level_fails(state: Dictionary, n: int) -> int:
	var fails_dict: Variant = state.get("fails", {})
	if not (fails_dict is Dictionary):
		return 0
	return maxi(0, int(fails_dict.get(str(n), 0)))


static func record_defeat(state: Dictionary, n: int, path: String = SAVE_PATH) -> int:
	var fails_dict: Variant = state.get("fails", {})
	if not (fails_dict is Dictionary):
		fails_dict = {}
	var key := str(n)
	var next_fails := mini(6, maxi(0, int(fails_dict.get(key, 0))) + 1)
	fails_dict[key] = next_fails
	state["fails"] = fails_dict
	if path != "":
		save_progress(state, path)
	return next_fails


static func record_victory(state: Dictionary, n: int, stars: int, path: String = SAVE_PATH) -> Dictionary:
	var stars_dict: Dictionary = state.get("stars", {})
	var key := str(n)
	stars_dict[key] = maxi(int(stars_dict.get(key, 0)), clampi(stars, 1, 3))
	state["stars"] = stars_dict
	if state.get("fails") is Dictionary:
		(state["fails"] as Dictionary).erase(key)
	state["unlocked_until"] = maxi(int(state.get("unlocked_until", FIRST_PROCEDURAL)), n + 1)
	if path != "":
		save_progress(state, path)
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
			"name": I18n.pick("Coraza rúnica (+2 PG máx.)", "Runic Breastplate (+2 max HP)"),
			"desc": I18n.t("guide_buy_hp",[cur_hp]),
			"cost": 40 + t_hp * 35,
			"maxed": cur_hp >= 10,
			"icon": "res://assets/ui/tienda_coraza.png",
		},
		{
			"id": "dmg",
			"name": I18n.pick("Filo afilado (+1 daño)", "Honed Edge (+1 dmg)"),
			"desc": I18n.t("guide_buy_dmg",[cur_dmg]),
			"cost": 60 + cur_dmg * 55,
			"maxed": cur_dmg >= 3,
			"icon": "res://assets/ui/tienda_filo.png",
		},
		{
			"id": "moves",
			"name": I18n.pick("Botas de agilidad (+1 mov.)", "Boots of Agility (+1 move)"),
			"desc": I18n.t("guide_buy_mov",[cur_mov]),
			"cost": 50 + cur_mov * 45,
			"maxed": cur_mov >= 4,
			"icon": "res://assets/ui/tienda_botas.png",
		},
		{
			"id": "mana",
			"name": I18n.pick("Amuleto arcano (+1 maná inicial)", "Arcane Charm (+1 start mana)"),
			"desc": I18n.t("guide_buy_mana",[cur_mana]),
			"cost": 45 + cur_mana * 40,
			"maxed": cur_mana >= 4,
			"icon": "res://assets/ui/tienda_amuleto.png",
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
		return {"ok": false, "reason": I18n.pick("Artículo desconocido", "Unknown item")}
	if bool(item["maxed"]):
		return {"ok": false, "reason": I18n.pick("Mejora al máximo", "Maxed out")}
	var cost := int(item["cost"])
	var g := int(state.get("gold", 0))
	if g < cost:
		return {"ok": false, "reason": I18n.pick("Oro insuficiente (%d/%d)", "Not enough gold (%d/%d)") % [g, cost]}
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
	return {"ok": true, "reason": I18n.pick("Comprado", "Purchased")}


static func reset_progress(path: String = SAVE_PATH) -> Dictionary:
	var fresh := default_progress()
	save_progress(fresh, path)
	return fresh
