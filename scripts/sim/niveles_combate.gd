class_name CombatLevels
extends RefCounted
## Procedural Candy Crush-style combat levels starting right after the 8-step tutorial (N >= 9).
## Each level N is 100% deterministic from its seed and uses a sawtooth episode curve (10 levels/episode).

const FIRST_PROCEDURAL := 9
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
	if n >= 13:
		pool.append("esqueleto")
	if n >= 15:
		pool.append("artificiero")
	return pool


static func _scaled_enemy(eid: String, hp_mult: float, atk_bonus: int, dmg_bonus: int) -> Dictionary:
	var base := Rules.get_enemy(eid)
	return {
		"id": eid,
		"name": str(base["name"]),
		"hp": maxi(10, int(round(float(base["hp"]) * hp_mult))),
		"ac": int(base["ac"]) + (1 if hp_mult >= 1.35 else 0),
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
	var hero_level := clampi(1 + ep, 1, 5)

	# Enemy roster & scaling tuned against Monte Carlo multi-profile simulation.
	var hp_mult := clampf(0.80 + 0.22 * d + 0.03 * float(ep), 0.78, 1.22)
	var atk_bonus := 1 if ep >= 3 else 0
	var dmg_bonus := 1 if (d >= 0.85 or ep >= 2) else 0

	var count := 2
	if t == "respiro":
		count = 2 if ep < 2 else 3
	elif t == "normal":
		count = 2 if (ep == 0 and lvl < 13) else 3
	elif t == "dificil":
		count = 3
	elif t == "jefe":
		count = 2 if ep == 0 else 3

	var pool := _enemy_pool(lvl)
	var enemies_out: Array[Dictionary] = []
	if t == "jefe":
		enemies_out.append(_scaled_enemy("rasca", clampf(hp_mult * 0.82, 0.74, 1.08), atk_bonus, dmg_bonus))
		for i in range(1, count):
			var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
			enemies_out.append(_scaled_enemy(eid, hp_mult, atk_bonus, dmg_bonus))
	else:
		for i in count:
			var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
			enemies_out.append(_scaled_enemy(eid, hp_mult, atk_bonus, dmg_bonus))

	# Total enemy HP determines the base move budget (~2.55 dmg/move average with 6 colors).
	var total_hp := 0
	for ed in enemies_out:
		total_hp += int(ed["hp"])
	var slack: float = {"respiro": 1.26, "normal": 1.04, "dificil": 0.92, "jefe": 0.96}.get(t, 1.0)
	var moves := clampi(int(round((float(total_hp) / 2.55) * slack)), 14, 38)
	var init_step := clampf(0.32 + 0.08 * d + 0.01 * float(ep), 0.32, 0.42)

	var init_frost := 0
	var init_webs := 0
	var init_bombs := 0
	if lvl >= 11:
		init_frost = clampi(1 + int(floor(2.2 * d)), 1, 4)
	if lvl >= 13:
		init_webs = clampi(1 + int(floor(1.8 * d)), 1, 3)
	if lvl >= 15 and (t == "dificil" or t == "jefe" or rng.randf() < 0.45):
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
		"bomb_fuse": 4 if d < 0.7 else 3,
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


static func default_progress() -> Dictionary:
	return {"unlocked_until": FIRST_PROCEDURAL, "stars": {}}


static func load_progress() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return default_progress()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		return default_progress()
	var d: Dictionary = parsed
	if not d.has("unlocked_until"):
		d["unlocked_until"] = FIRST_PROCEDURAL
	if not (d.get("stars") is Dictionary):
		d["stars"] = {}
	return d


static func save_progress(state: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state, "\t"))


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
