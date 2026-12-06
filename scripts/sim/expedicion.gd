extends RefCounted
class_name Expedition
## Pure expedition state, Chapter 1 route, skill checks, camp/shop actions, and JSON save/load.

const SAVE_PATH := "user://save_runeandroll.json"

const CHAPTER_1 := [
	{
		"id": "n1_claro",
		"type": "combate",
		"title": "Claro del Bosque",
		"subtitle": "Goblin y araña gigante en el sendero",
		"enemies": 2,
		"roster": ["goblin", "arana"],
		"forma": "esquinas",
		"boss": false,
		"wave_base": 1,
	},
	{
		"id": "n2_puente",
		"type": "suceso",
		"title": "Puente de Piedra",
		"subtitle": "Un viajero atrapado bajo un carro volcado",
		"dc": 11,
		"stat": "fue",
		"success_gold": 12,
		"success_xp": 8,
		"fail_damage": 3,
	},
	{
		"id": "n3_campamento",
		"type": "elite",
		"title": "Campamento Artificiero",
		"subtitle": "Esqueleto, kobold artificiero y araña",
		"enemies": 3,
		"roster": ["esqueleto", "artificiero", "arana"],
		"forma": "pilares",
		"boss": false,
		"wave_base": 2,
	},
	{
		"id": "n4_hoguera",
		"type": "hoguera",
		"title": "Hoguera del Viejo Roble",
		"subtitle": "Brasas seguras para recuperar aliento",
		"heal_pct": 0.45,
	},
	{
		"id": "n5_buhonero",
		"type": "tienda",
		"title": "Carromato del Buhonero",
		"subtitle": "Pócimas y amuletos antes de la guarida",
	},
	{
		"id": "n6_rasca",
		"type": "jefe",
		"title": "Guarida de Rasca",
		"subtitle": "El orco jefe aguarda con guardia ósea",
		"enemies": 3,
		"roster": ["rasca", "esqueleto", "artificiero"],
		"forma": "puente",
		"boss": true,
		"wave_base": 3,
	},
]


static func chapter_nodes() -> Array:
	return CHAPTER_1.duplicate(true)


static func new_run(hero_id: String = "ulf") -> Dictionary:
	return {
		"version": 1,
		"hero_id": hero_id,
		"chapter": 1,
		"node_index": 0,
		"completed": [],
		"gold": 10,
		"hp": -1,
		"max_hp": -1,
		"xp": 0,
		"level": 1,
		"bonus_damage": 0,
		"bonus_max_hp": 0,
		"tutorial_done": false,
		"victory": false,
		"seen_dialogues": [],
	}


static func current_node(state: Dictionary) -> Dictionary:
	var idx := int(state.get("node_index", 0))
	if idx < 0 or idx >= CHAPTER_1.size():
		return {}
	return CHAPTER_1[idx].duplicate(true)


static func resolve_skill_check(rng: RandomNumberGenerator, stat_mod: int, dc: int = 11) -> Dictionary:
	var roll := rng.randi_range(1, 20)
	var total := roll + stat_mod
	return {
		"roll": roll,
		"mod": stat_mod,
		"total": total,
		"dc": dc,
		"success": total >= dc,
	}


static func apply_campfire(state: Dictionary, hero_max_hp: int, heal_pct: float = 0.45) -> Dictionary:
	var effective_max := maxi(1, hero_max_hp + int(state.get("bonus_max_hp", 0)))
	var cur_hp := int(state.get("hp", -1))
	if cur_hp <= 0:
		cur_hp = effective_max
	var heal_amt := maxi(4, int(round(float(effective_max) * heal_pct)))
	var new_hp := mini(effective_max, cur_hp + heal_amt)
	state["hp"] = new_hp
	state["max_hp"] = effective_max
	return {
		"healed": new_hp - cur_hp,
		"hp": new_hp,
		"max_hp": effective_max,
	}


static func shop_catalog() -> Array:
	return [
		{
			"id": "pocion",
			"name": "Poción de Musgo",
			"desc": "Recupera +8 PG al instante",
			"cost": 10,
		},
		{
			"id": "amuleto_roble",
			"name": "Amuleto de Roble",
			"desc": "+3 PG máximos y +3 PG",
			"cost": 12,
		},
		{
			"id": "piedra_afilado",
			"name": "Piedra de Afilar",
			"desc": "+1 al daño de tus ataques",
			"cost": 14,
		},
	]


static func buy_shop_item(state: Dictionary, item_id: String, hero_max_hp: int) -> Dictionary:
	var found := {}
	for it in shop_catalog():
		if it["id"] == item_id:
			found = it
			break
	if found.is_empty():
		return {"ok": false, "reason": "Objeto desconocido", "item": {}}
	var gold := int(state.get("gold", 0))
	var cost := int(found["cost"])
	if gold < cost:
		return {"ok": false, "reason": "Oro insuficiente", "item": found}
	state["gold"] = gold - cost
	var effective_max := maxi(1, hero_max_hp + int(state.get("bonus_max_hp", 0)))
	var cur_hp := int(state.get("hp", -1))
	if cur_hp <= 0:
		cur_hp = effective_max
	match item_id:
		"pocion":
			state["hp"] = mini(effective_max, cur_hp + 8)
		"amuleto_roble":
			state["bonus_max_hp"] = int(state.get("bonus_max_hp", 0)) + 3
			effective_max += 3
			state["max_hp"] = effective_max
			state["hp"] = mini(effective_max, cur_hp + 3)
		"piedra_afilado":
			state["bonus_damage"] = int(state.get("bonus_damage", 0)) + 1
	return {"ok": true, "reason": "", "item": found}


static func advance_node(state: Dictionary) -> void:
	var idx := int(state.get("node_index", 0))
	var completed: Array = state.get("completed", [])
	if idx >= 0 and idx < CHAPTER_1.size() and not completed.has(idx):
		completed.append(idx)
	state["completed"] = completed
	var next_idx := idx + 1
	if next_idx >= CHAPTER_1.size():
		state["node_index"] = CHAPTER_1.size() - 1
		state["victory"] = true
	else:
		state["node_index"] = next_idx


static func save_state(state: Dictionary, path: String = SAVE_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state))
	f.flush()
	f.close()
	return true


static func load_state(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	if not (parsed.get("seen_dialogues") is Array):
		parsed["seen_dialogues"] = []
	return parsed


static func has_seen_dialogue(state: Dictionary, scene_id: String) -> bool:
	var seen: Variant = state.get("seen_dialogues", [])
	return (seen is Array) and seen.has(scene_id)


static func mark_dialogue_seen(state: Dictionary, scene_id: String) -> void:
	var seen: Variant = state.get("seen_dialogues", [])
	if not (seen is Array):
		seen = []
	if not seen.has(scene_id):
		seen.append(scene_id)
	state["seen_dialogues"] = seen


static func clear_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
