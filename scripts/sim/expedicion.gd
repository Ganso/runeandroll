extends RefCounted
class_name Expedition
## Pure expedition state, Chapter 1 route, skill checks, camp/shop actions, and JSON save/load.

const SAVE_PATH := "user://save_runeandroll.json"

const CHAPTER_1 := [
	{
		"id": "n1_claro",
		"type": "combate",
		"title": "Claro del Bosque",
		"subtitle": "2 oleadas · Goblins, araña y trampero",
		"enemies": 3,
		"roster": ["goblin", "arana", "trampero"],
		"waves": [["goblin", "goblin"], ["goblin", "arana", "trampero"]],
		"forma": "esquinas",
		"bg": "musgoviejo",
		"boss": false,
		"wave_base": 1,
		"pos": Vector2(0.49, 0.63),
		"next": [1, 2],
	},
	{
		"id": "n2a_puente",
		"type": "suceso",
		"title": "Puente de Piedra",
		"subtitle": "Un viajero atrapado bajo un carro volcado",
		"npc": "retrato_cosme.png",
		"dc": 11,
		"stat": "fue",
		"success_gold": 14,
		"success_xp": 12,
		"fail_damage": 3,
		"pos": Vector2(0.32, 0.51),
		"next": [3],
	},
	{
		"id": "n2b_telaranas",
		"type": "combate",
		"title": "Senda de Telarañas",
		"subtitle": "2 oleadas · Araña, chamán y trampero (+18 oro)",
		"enemies": 3,
		"roster": ["arana", "chaman", "trampero"],
		"waves": [["arana", "chaman"], ["arana", "chaman", "trampero"]],
		"forma": "cruz",
		"bg": "telarana",
		"bonus_gold": 18,
		"boss": false,
		"wave_base": 2,
		"pos": Vector2(0.71, 0.53),
		"next": [3],
	},
	{
		"id": "n3_campamento",
		"type": "elite",
		"title": "Campamento Artificiero",
		"subtitle": "2 oleadas · Esqueleto, artificiero y araña",
		"enemies": 3,
		"roster": ["esqueleto", "artificiero", "arana"],
		"waves": [["esqueleto", "artificiero"], ["esqueleto", "artificiero", "arana"]],
		"forma": "pilares",
		"bg": "fragua",
		"boss": false,
		"wave_base": 2,
		"pos": Vector2(0.49, 0.40),
		"next": [4, 5],
	},
	{
		"id": "n4a_buhonero",
		"type": "tienda",
		"title": "Puesto de Brom",
		"subtitle": "Pócimas y amuletos antes de la guarida",
		"npc": "retrato_brom.png",
		"pos": Vector2(0.24, 0.32),
		"next": [6],
	},
	{
		"id": "n4b_hoguera",
		"type": "hoguera",
		"title": "Viejo Roble",
		"subtitle": "Brasas seguras para recuperar aliento",
		"npc": "retrato_cosme.png",
		"heal_pct": 0.45,
		"pos": Vector2(0.73, 0.34),
		"next": [6],
	},
	{
		"id": "n5_rasca",
		"type": "jefe",
		"title": "Guarida de Rasca",
		"subtitle": "2 oleadas · Guardia y Rasca con su garrote",
		"enemies": 3,
		"roster": ["rasca", "esqueleto", "artificiero"],
		"waves": [["esqueleto", "artificiero", "chaman"], ["rasca", "esqueleto", "artificiero"]],
		"forma": "puente",
		"bg": "mazmorra",
		"npc": "retrato_rasca.png",
		"boss": true,
		"wave_base": 3,
		"pos": Vector2(0.53, 0.16),
		"next": [],
	},
]


const CHAPTER_1_EN := {
	"n1_claro": {"title": "Forest Clearing", "subtitle": "2 waves · Goblins, spider & trapper"},
	"n2a_puente": {"title": "Stone Bridge", "subtitle": "A traveler trapped under an overturned cart"},
	"n2b_telaranas": {"title": "Cobweb Trail", "subtitle": "2 waves · Spider, shaman & trapper (+18 gold)"},
	"n3_campamento": {"title": "Artificer Camp", "subtitle": "2 waves · Skeleton, artificer & spider"},
	"n4a_buhonero": {"title": "Brom's Stall", "subtitle": "Potions and charms before the lair"},
	"n4b_hoguera": {"title": "Old Oak", "subtitle": "Safe embers to catch your breath"},
	"n5_rasca": {"title": "Scratch's Lair", "subtitle": "2 waves · Guards & Scratch with his club"},
}


const CHAPTER_2 := [
	{
		"id": "c2_desfiladero",
		"type": "combate",
		"title": "Desfiladero Rúnico",
		"subtitle": "3 oleadas · Gólems, cultistas y artificieros",
		"enemies": 3,
		"roster": ["golem", "golem", "cultista"],
		"waves": [["golem", "cultista"], ["esqueleto", "cultista", "artificiero"], ["golem", "golem", "cultista"]],
		"forma": "puente",
		"bg": "fragua",
		"boss": false,
		"wave_base": 4,
		"pos": Vector2(0.49, 0.72),
		"next": [1, 2],
	},
	{
		"id": "c2_forja",
		"type": "suceso",
		"title": "Puente de la Fragua",
		"subtitle": "Zarza vigila el mecanismo del puente",
		"npc": "retrato_zarza.png",
		"dc": 12,
		"stat": "fue",
		"success_gold": 18,
		"success_xp": 18,
		"fail_damage": 4,
		"pos": Vector2(0.30, 0.56),
		"next": [3],
	},
	{
		"id": "c2_galeria",
		"type": "combate",
		"title": "Galería de Hueso",
		"subtitle": "3 oleadas · Esqueletos, arañas y cultistas (+22 oro)",
		"enemies": 3,
		"roster": ["golem", "esqueleto", "cultista"],
		"waves": [["esqueleto", "cultista"], ["arana", "esqueleto", "cultista"], ["golem", "esqueleto", "cultista"]],
		"forma": "pilares",
		"bg": "cripta",
		"bonus_gold": 22,
		"boss": false,
		"wave_base": 4,
		"pos": Vector2(0.71, 0.56),
		"next": [3],
	},
	{
		"id": "c2_cripta",
		"type": "elite",
		"title": "Altar de la Cripta",
		"subtitle": "3 oleadas · El Caballero Óseo guarda la segunda hoja",
		"enemies": 3,
		"roster": ["caballero_cripta", "cultista", "esqueleto"],
		"waves": [["esqueleto", "cultista", "chaman"], ["golem", "cultista", "esqueleto"], ["caballero_cripta", "cultista", "esqueleto"]],
		"npc": "retrato_caballero_cripta.png",
		"forma": "escudo",
		"bg": "cripta",
		"boss": false,
		"wave_base": 5,
		"pos": Vector2(0.49, 0.42),
		"next": [4, 5],
	},
	{
		"id": "c2_buhonero",
		"type": "tienda",
		"title": "Puesto de Brom",
		"subtitle": "Provisiones antes del Bastión",
		"npc": "retrato_brom.png",
		"pos": Vector2(0.26, 0.29),
		"next": [6],
	},
	{
		"id": "c2_hoguera",
		"type": "hoguera",
		"title": "Santuario de Ortiga",
		"subtitle": "Tía Ortiga aviva unas brasas seguras",
		"npc": "retrato_ortiga.png",
		"heal_pct": 0.50,
		"pos": Vector2(0.72, 0.30),
		"next": [6],
	},
	{
		"id": "c2_morduk",
		"type": "jefe",
		"title": "Bastión de Morduk",
		"subtitle": "3 oleadas · Morduk el Bizco aguarda en su trono",
		"enemies": 3,
		"roster": ["morduk", "golem", "cultista"],
		"waves": [["golem", "cultista", "artificiero"], ["golem", "esqueleto", "cultista"], ["morduk", "golem", "cultista"]],
		"forma": "cruz",
		"bg": "bastion",
		"npc": "retrato_morduk.png",
		"boss": true,
		"wave_base": 6,
		"pos": Vector2(0.51, 0.16),
		"next": [],
	},
]


const CHAPTER_2_EN := {
	"c2_desfiladero": {"title": "Runic Gorge", "subtitle": "3 waves · Golems, cultists & artificers"},
	"c2_forja": {"title": "Forge Bridge", "subtitle": "Bramble watches the bridge mechanism"},
	"c2_galeria": {"title": "Bone Gallery", "subtitle": "3 waves · Skeletons, spiders & cultists (+22 gold)"},
	"c2_cripta": {"title": "Crypt Altar", "subtitle": "3 waves · The Bone Knight guards the second leaf"},
	"c2_buhonero": {"title": "Brom's Stall", "subtitle": "Supplies before the Bastion"},
	"c2_hoguera": {"title": "Nettle's Shrine", "subtitle": "Aunt Nettle tends safe embers"},
	"c2_morduk": {"title": "Morduk's Bastion", "subtitle": "3 waves · Morduk the Squint awaits on his throne"},
}


static func _localize_node(nd: Dictionary) -> Dictionary:
	if I18n.is_en():
		var nid := str(nd.get("id", ""))
		if CHAPTER_1_EN.has(nid):
			nd["title"] = CHAPTER_1_EN[nid]["title"]
			nd["subtitle"] = CHAPTER_1_EN[nid]["subtitle"]
		elif CHAPTER_2_EN.has(nid):
			nd["title"] = CHAPTER_2_EN[nid]["title"]
			nd["subtitle"] = CHAPTER_2_EN[nid]["subtitle"]
	return nd


static func _raw_chapter(ch: int) -> Array:
	return CHAPTER_2 if ch >= 2 else CHAPTER_1


static func chapter_nodes(ch: int = 1) -> Array:
	var out: Array = _raw_chapter(ch).duplicate(true)
	if I18n.is_en():
		for i in out.size():
			out[i] = _localize_node(out[i])
	return out


static func chapter_map(ch: int = 1) -> String:
	return "res://assets/fondos/mapa_cap2.png" if ch >= 2 else "res://assets/fondos/mapa_cap1.png"


static func chapter_title(ch: int = 1) -> String:
	if ch >= 2:
		return I18n.pick("Cap. 2 · Cripta y Bastión", "Ch. 2 · Crypt & Bastion")
	return I18n.pick("Cap. 1 · Bosque de Musgoviejo", "Ch. 1 · Oldmoss Forest")


static func advance_chapter(state: Dictionary) -> Dictionary:
	var next_ch := mini(2, int(state.get("chapter", 1)) + 1)
	state["chapter"] = next_ch
	state["node_index"] = 0
	state["last_node"] = -1
	state["completed"] = []
	state["victory"] = false
	return state


static func new_run(hero_id: String = "ulf") -> Dictionary:
	return {
		"version": 1,
		"hero_id": hero_id,
		"chapter": 1,
		"node_index": 0,
		"last_node": -1,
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
	var ch := int(state.get("chapter", 1))
	var arr := _raw_chapter(ch)
	var idx := int(state.get("node_index", 0))
	if idx < 0 or idx >= arr.size():
		return {}
	return _localize_node(arr[idx].duplicate(true))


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
			"name": I18n.pick("Poción de Musgo", "Moss Potion"),
			"desc": I18n.pick("Recupera +8 PG al instante", "Restores +8 HP instantly"),
			"cost": 10,
			"icon": "res://assets/ui/tienda_pocion.png",
		},
		{
			"id": "amuleto_roble",
			"name": I18n.pick("Amuleto de Roble", "Oak Charm"),
			"desc": I18n.pick("+3 PG máximos y +3 PG", "+3 max HP and +3 HP"),
			"cost": 12,
			"icon": "res://assets/ui/tienda_roble.png",
		},
		{
			"id": "piedra_afilado",
			"name": I18n.pick("Piedra de Afilar", "Whetstone"),
			"desc": I18n.pick("+1 al daño de tus ataques", "+1 damage on your attacks"),
			"cost": 14,
			"icon": "res://assets/ui/tienda_piedra.png",
		},
	]


static func buy_shop_item(state: Dictionary, item_id: String, hero_max_hp: int) -> Dictionary:
	var found := {}
	for it in shop_catalog():
		if it["id"] == item_id:
			found = it
			break
	if found.is_empty():
		return {"ok": false, "reason": I18n.pick("Objeto desconocido", "Unknown item"), "item": {}}
	var gold := int(state.get("gold", 0))
	var cost := int(found["cost"])
	if gold < cost:
		return {"ok": false, "reason": I18n.pick("Oro insuficiente", "Not enough gold"), "item": found}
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


static func available_node_indices(state: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if bool(state.get("victory", false)):
		return out
	var arr := _raw_chapter(int(state.get("chapter", 1)))
	var last := int(state.get("last_node", -1))
	if last < 0:
		out.append(0)
		return out
	if last < arr.size():
		var next_arr: Array = arr[last].get("next", [])
		for n in next_arr:
			out.append(int(n))
	return out


static func complete_node(state: Dictionary, idx: int) -> Dictionary:
	var arr := _raw_chapter(int(state.get("chapter", 1)))
	var completed: Array = state.get("completed", [])
	if idx >= 0 and idx < arr.size() and not completed.has(idx):
		completed.append(idx)
	state["completed"] = completed
	state["last_node"] = idx
	if idx >= 0 and idx < arr.size():
		var nxt: Array = arr[idx].get("next", [])
		if bool(arr[idx].get("boss", false)) or nxt.is_empty():
			state["node_index"] = arr.size() - 1
			state["victory"] = true
		else:
			state["node_index"] = int(nxt[0])
	return state


static func advance_node(state: Dictionary) -> void:
	complete_node(state, int(state.get("node_index", 0)))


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
	if not parsed.has("last_node"):
		var comp: Array = parsed.get("completed", []) if (parsed.get("completed") is Array) else []
		parsed["last_node"] = int(comp[comp.size() - 1]) if not comp.is_empty() else -1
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
