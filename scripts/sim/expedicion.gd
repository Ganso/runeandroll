class_name Expedition
extends RefCounted

const SafeFile = preload("res://scripts/sim/secure_save.gd")
## Pure expedition state, Chapter 1 route, skill checks, camp/shop actions, and JSON save/load.

const SAVE_PATH := "user://save_runeandroll.json"

const CHAPTER_1 := [
	{
		"id": "n1_claro",
		"type": "combate",
		"title": "Claro del Bosque",
		"subtitle": "2 oleadas · Goblins, araña y trampero",
		"preview": "Combate (2 oleadas): Goblins, araña y trampero.\nRecompensa: PX de batalla y +8 oro.",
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
		"preview": "Elige cómo preparar el siguiente combate.",
		"npc": "retrato_cosme.png",
		"dc": 11,
		"stat": "fue",
		"success_gold": 18,
		"success_xp": 45,

		"pos": Vector2(0.32, 0.51),
		"next": [3],
	},
	{
		"id": "n2b_telaranas",
		"type": "combate",
		"title": "Senda de Telarañas",
		"subtitle": "2 oleadas · Araña, chamán y trampero (+30 oro, +1 ATQ)",
		"preview": "Ruta arriesgada (2 oleadas): Araña, chamán y trampero.\nRecompensa exclusiva: +30 oro, PX extra y Reliquia (+1 al ataque).",
		"enemies": 3,
		"roster": ["arana", "chaman", "trampero"],
		"waves": [["arana", "chaman"], ["arana", "chaman", "trampero"]],
		"forma": "cruz",
		"bg": "telarana",
		"bonus_gold": 30,
		"relic": {"stat": "atk", "amount": 1, "label_es": "Colmillo de Araña (+1 al ataque)", "label_en": "Spider Fang (+1 attack)"},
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
		"preview": "Élite (2 oleadas): Esqueleto, artificiero con bombas y araña.\nPeligro alto: Bomba de 3 turnos y telarañas.",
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
		"preview": "Tienda de Brom (gasta tu oro antes del jefe):\nTinta lunar (máx. 2), Amuleto de Roble (1) y Piedra de Afilar (1).",
		"npc": "retrato_brom.png",
		"pos": Vector2(0.24, 0.32),
		"next": [6],
	},
	{
		"id": "n4b_hoguera",
		"type": "hoguera",
		"title": "Viejo Roble",
		"subtitle": "Brasas seguras para recuperar aliento",
		"preview": "Elige cómo preparar el siguiente combate.",
		"npc": "retrato_cosme.png",

		"pos": Vector2(0.73, 0.34),
		"next": [6],
	},
	{
		"id": "n5_rasca",
		"type": "jefe",
		"title": "Guarida de Rasca",
		"subtitle": "2 oleadas · Guardia y Rasca con su garrote",
		"preview": "Jefe del Capítulo 1 (2 oleadas): Guardia y Rasca.\nRasca entra en furia bajo el 50% de vida.",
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
	"n1_claro": {"title": "Forest Clearing", "subtitle": "2 waves · Goblins, spider & trapper", "preview": "Combat (2 waves): Goblins, spider & trapper.\nReward: Battle XP and +8 gold."},
	"n2a_puente": {"title": "Stone Bridge", "subtitle": "A traveler trapped under an overturned cart", "preview": "Choose how to prepare for the next battle."},
	"n2b_telaranas": {"title": "Cobweb Trail", "subtitle": "2 waves · Spider, shaman & trapper (+30 gold, +1 ATK)", "preview": "Risky route (2 waves): Spider, shaman & trapper.\nExclusive reward: +30 gold, extra XP & Relic (+1 attack)."},
	"n3_campamento": {"title": "Artificer Camp", "subtitle": "2 waves · Skeleton, artificer & spider", "preview": "Elite (2 waves): Skeleton, artificer with bombs & spider.\nHigh danger: 3-turn bombs and cobwebs."},
	"n4a_buhonero": {"title": "Brom's Stall", "subtitle": "Ink and charms before the lair", "preview": "Brom's Shop (spend gold before the boss):\nMoon ink (max 2), Oak Charm (1) & Whetstone (1)."},
	"n4b_hoguera": {"title": "Old Oak", "subtitle": "Safe embers to catch your breath", "preview": "Choose how to prepare for the next battle."},
	"n5_rasca": {"title": "Scratch's Lair", "subtitle": "2 waves · Guards & Scratch with his club", "preview": "Chapter 1 Boss (2 waves): Guards & Scratch.\nScratch enrages below 50% HP."},
}


const CHAPTER_2 := [
	{
		"id": "c2_desfiladero",
		"type": "combate",
		"title": "Desfiladero Rúnico",
		"subtitle": "3 oleadas · Gólems, cultistas y artificieros",
		"preview": "Combate (3 oleadas): Gólems, cultistas y artificieros.\nPeligro: Gemas malditas de podredumbre y bombas.",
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
		"preview": "Elige cómo preparar el siguiente combate.",
		"npc": "retrato_zarza.png",
		"dc": 12,
		"stat": "fue",
		"success_gold": 25,
		"success_xp": 65,

		"pos": Vector2(0.30, 0.56),
		"next": [3],
	},
	{
		"id": "c2_galeria",
		"type": "combate",
		"title": "Galería de Hueso",
		"subtitle": "3 oleadas · Esqueletos, arañas y cultistas (+45 oro, +1 daño, +3 PG)",
		"preview": "Ruta arriesgada (3 oleadas): Esqueletos, arañas y cultistas.\nRecompensa exclusiva: +45 oro, PX extra y Reliquia (+1 daño y +3 PG máx.).",
		"enemies": 3,
		"roster": ["golem", "esqueleto", "cultista"],
		"waves": [["esqueleto", "cultista"], ["arana", "esqueleto", "cultista"], ["golem", "esqueleto", "cultista"]],
		"forma": "pilares",
		"bg": "cripta",
		"bonus_gold": 45,
		"relic": {"stat": "dmg_hp", "dmg": 1, "hp": 3, "label_es": "Runa de Hueso (+1 daño y +3 PG máx.)", "label_en": "Bone Rune (+1 dmg & +3 max HP)"},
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
		"preview": "Élite (3 oleadas): Cultistas, gólems y el Caballero Óseo.\nPeligro muy alto: 3 oleadas seguidas sin descanso.",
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
		"preview": "Tienda de Brom (gasta tu oro antes de Morduk):\nTinta lunar (máx. 2), Amuleto de Roble (1) y Piedra de Afilar (1).",
		"npc": "retrato_brom.png",
		"pos": Vector2(0.26, 0.29),
		"next": [6],
	},
	{
		"id": "c2_hoguera",
		"type": "hoguera",
		"title": "Santuario de Ortiga",
		"subtitle": "Tía Ortiga aviva unas brasas seguras",
		"preview": "Elige cómo preparar el siguiente combate.",
		"npc": "retrato_ortiga.png",

		"pos": Vector2(0.72, 0.30),
		"next": [6],
	},
	{
		"id": "c2_morduk",
		"type": "jefe",
		"title": "Bastión de Morduk",
		"subtitle": "3 oleadas · Morduk el Bizco aguarda en su trono",
		"preview": "Jefe final (3 oleadas): Guardia del Bastión y Morduk.\nCombate decisivo por el Trébol de Cuatro Hojas.",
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
	"c2_desfiladero": {"title": "Runic Gorge", "subtitle": "3 waves · Golems, cultists & artificers", "preview": "Combat (3 waves): Golems, cultists & artificers.\nDanger: Cursed rot gems and bombs."},
	"c2_forja": {"title": "Forge Bridge", "subtitle": "Bramble watches the bridge mechanism", "preview": "Choose how to prepare for the next battle."},
	"c2_galeria": {"title": "Bone Gallery", "subtitle": "3 waves · Skeletons, spiders & cultists (+45 gold, +1 dmg, +3 HP)", "preview": "Risky route (3 waves): Skeletons, spiders & cultists.\nExclusive reward: +45 gold, extra XP & Relic (+1 dmg & +3 max HP)."},
	"c2_cripta": {"title": "Crypt Altar", "subtitle": "3 waves · The Bone Knight guards the second leaf", "preview": "Elite (3 waves): Cultists, golems & the Bone Knight.\nVery high danger: 3 waves in a row without rest."},
	"c2_buhonero": {"title": "Brom's Stall", "subtitle": "Supplies before the Bastion", "preview": "Brom's Shop (spend gold before Morduk):\nMoon ink (max 2), Oak Charm (1) & Whetstone (1)."},
	"c2_hoguera": {"title": "Nettle's Shrine", "subtitle": "Aunt Nettle tends safe embers", "preview": "Choose how to prepare for the next battle."},
	"c2_morduk": {"title": "Morduk's Bastion", "subtitle": "3 waves · Morduk the Squint awaits on his throne", "preview": "Final Boss (3 waves): Bastion Guard & Morduk.\nDecisive battle for the Four-Leaf Clover."},
}


const CHAPTER_3 := [
	{
		"id": "c3_dock",
		"type": "combate",
		"title": "Embarcadero",
		"title_en": "Docks",
		"next": [1, 2],
		"forma": "cuadro8",
		"bg": "river",
		"waves": [["porter"], ["porter", "goblin"]],
		"roster": ["porter", "goblin"],
		"enemies": 2,
		"wave_base": 7,
		"boss": false,
		"subtitle": "Supera 2 oleadas sin descansar entre ellas.",
		"subtitle_en": "Win 2 waves without resting between them.",
		"pos": Vector2(0.50, 0.79),
	},
	{
		"id": "c3_ferry",
		"type": "suceso",
		"title": "Atajo",
		"title_en": "Shortcut",
		"next": [3],
		"subtitle": "Cruza en barca sin combatir.",
		"subtitle_en": "Cross by ferry without fighting.",
		"stat": "fue",
		"dc": 12,
		"success_gold": 30,
		"success_xp": 65,

		"npc": "retrato_zarza.png",
		"preview": "Elige cómo preparar el siguiente combate.",
		"preview_en": "Choose how to cross the river.",
		"pos": Vector2(0.26, 0.68),
	},
	{
		"id": "c3_sawmill",
		"type": "combate",
		"title": "Aserradero",
		"title_en": "Sawmill",
		"next": [3],
		"forma": "pilares",
		"bg": "river",
		"waves": [["arana", "goblin"], ["porter", "trampero"]],
		"roster": ["porter", "trampero"],
		"enemies": 2,
		"wave_base": 7,
		"boss": false,
		"subtitle": "Supera 2 oleadas sin descansar entre ellas.",
		"subtitle_en": "Win 2 waves without resting between them.",
		"bonus_gold": 35,
		"pos": Vector2(0.74, 0.68),
	},
	{
		"id": "c3_lock",
		"type": "combate",
		"title": "La esclusa",
		"title_en": "The Lock",
		"next": [4],
		"forma": "esquinas",
		"bg": "lock",
		"waves": [["keeper"], ["keeper", "goblin"]],
		"roster": ["keeper", "goblin"],
		"enemies": 2,
		"wave_base": 8,
		"boss": false,
		"subtitle": "Supera 2 oleadas sin descansar entre ellas.",
		"subtitle_en": "Win 2 waves without resting between them.",
		"pos": Vector2(0.50, 0.57),
	},
	{
		"id": "c3_fork",
		"type": "elite",
		"title": "Dos cauces",
		"title_en": "Twin Streams",
		"next": [5, 6],
		"forma": "puente",
		"bg": "lock",
		"waves": [["porter", "keeper"], ["keeper", "chaman"], ["porter", "keeper", "goblin"]],
		"roster": ["porter", "keeper", "goblin"],
		"enemies": 3,
		"wave_base": 8,
		"boss": false,
		"subtitle": "Supera 3 oleadas sin descansar entre ellas.",
		"subtitle_en": "Win 3 waves without resting between them.",
		"pos": Vector2(0.50, 0.46),
	},
	{
		"id": "c3_shop",
		"type": "tienda",
		"title": "Brom",
		"title_en": "Brom",
		"next": [7],
		"subtitle": "Compra provisiones antes del dique.",
		"subtitle_en": "Buy supplies before the dam.",
		"npc": "retrato_brom.png",
		"pos": Vector2(0.26, 0.35),
	},
	{
		"id": "c3_fire",
		"type": "hoguera",
		"title": "Hoguera",
		"title_en": "Campfire",
		"next": [7],
		"subtitle": "Prepara tinta o entrena.",
		"subtitle_en": "Brew ink or train.",
		"npc": "retrato_ortiga.png",

		"pos": Vector2(0.74, 0.35),
	},
	{
		"id": "c3_dam",
		"type": "combate",
		"title": "Último dique",
		"title_en": "Last Dam",
		"next": [8],
		"forma": "escudo",
		"bg": "mill",
		"waves": [["golem", "goblin"], ["keeper", "esqueleto"]],
		"roster": ["keeper", "esqueleto"],
		"enemies": 2,
		"wave_base": 9,
		"boss": false,
		"subtitle": "Supera 2 oleadas sin descansar entre ellas.",
		"subtitle_en": "Win 2 waves without resting between them.",
		"pos": Vector2(0.50, 0.24),
	},
	{
		"id": "c3_wheel",
		"type": "jefe",
		"title": "Gran rueda",
		"title_en": "Great Wheel",
		"next": [],
		"forma": "cuadro8",
		"bg": "mill",
		"waves": [["porter", "goblin", "chaman"], ["keeper", "porter", "trampero"], ["wheel", "porter"]],
		"roster": ["wheel", "porter"],
		"enemies": 2,
		"wave_base": 9,
		"boss": true,
		"subtitle": "Supera tres oleadas. Un porteador acompaña al autómata y, a media vida, el autómata golpea con más fuerza.",
		"subtitle_en": "Survive three waves. A porter joins the automaton, which hits harder at half health.",
		"pos": Vector2(0.50, 0.13),
	},
]


static func _localize_node(nd: Dictionary) -> Dictionary:
	if I18n.is_en():
		var nid := str(nd.get("id", ""))
		if nd.has("title_en"):
			for field in ["title", "subtitle", "preview"]:
				if nd.has(field + "_en"):
					nd[field] = nd[field + "_en"]
		elif CHAPTER_1_EN.has(nid):
			nd["title"] = CHAPTER_1_EN[nid]["title"]
			nd["subtitle"] = CHAPTER_1_EN[nid]["subtitle"]
			nd["preview"] = CHAPTER_1_EN[nid].get("preview", nd.get("preview", ""))
		elif CHAPTER_2_EN.has(nid):
			nd["title"] = CHAPTER_2_EN[nid]["title"]
			nd["subtitle"] = CHAPTER_2_EN[nid]["subtitle"]
			nd["preview"] = CHAPTER_2_EN[nid].get("preview", nd.get("preview", ""))
	return nd


# Each tide keeps the same junctions so saved routes survive board changes.
static func _bell_route() -> Array:
	var route := [
		["Salinas", "Salt flats", "combate", 0.50, 0.82, [1,2], [["weaver"],["weaver","porter"]]],
		["El contrapeso", "Counterweight", "suceso", 0.26, 0.71, [3], []],
		["El dique", "Sea wall", "elite", 0.74, 0.71, [3], [["scribe","arana"],["weaver","scribe"],["golem","scribe"]]],
		["Fundición", "Foundry", "combate", 0.50, 0.60, [4,5], [["scribe"],["artificiero","weaver"],["scribe","porter"]]],
		["Brasas azules", "Blue embers", "hoguera", 0.25, 0.49, [6], []],
		["La bóveda", "The vault", "elite", 0.75, 0.49, [6], [["weaver","cultista"],["scribe","golem"],["weaver","scribe"]]],
		["El carillón", "The chimes", "combate", 0.50, 0.38, [7,8], [["scribe","weaver"],["arana","weaver"],["scribe","artificiero"]]],
		["Mercado", "Market", "tienda", 0.26, 0.27, [9], []],
		["La cuerda", "Bell rope", "suceso", 0.74, 0.27, [9], []],
		["Campanario", "Belfry", "jefe", 0.50, 0.16, [], [["weaver","scribe"],["scribe","porter"],["bell"]]],
	]
	var result := []
	for i in route.size():
		var r: Array = route[i]
		var tip := I18n.pick("Los hechiceros buscan tus mejores líneas. La tejedora las congela y el escriba las enreda.", "Casters hunt your best lines. The weaver freezes them and the scribe webs them.")
		if r[2] == "elite":
			tip += I18n.pick(" Si ganas las tres oleadas, recibes 70 monedas extra.", " Win three waves for 70 extra coins.")
		elif r[2] == "tienda":
			tip = I18n.pick("Brom vende mejoras antes del último duelo.", "Brom sells upgrades before the final duel.")
		elif i == 9:
			tip = I18n.pick("Tras dos escoltas, el campanero alterna hielo y redes. A media vida también convierte espadas en oro.", "After two escorts, the bell keeper alternates frost and webs. At half health he can also turn swords into gold.")
		result.append({"id":"c4_%d" % i, "title":I18n.pick(r[0],r[1]), "type":r[2],
			"pos":Vector2(r[3],r[4]), "next":r[5], "waves":r[6], "boss":i == 9,
			"enemies":2, "wave_base":10, "bg":"belfry" if i == 9 else ["lock","fragua","bastion","cripta"][i % 4],
			"subtitle":tip, "bonus_gold":70 if r[2] == "elite" else 0,
			"dc":14, "success_xp":95, "success_gold":65})
	return result


static func _sky_route() -> Array:
	var route := [
		["El reflejo","Reflection","combate",0.50,0.82,[1,2],[["oracle"],["oracle","arana"]],"esquinas"],
		["El ancla","Anchor","suceso",0.26,0.71,[3],[],""],
		["Las agujas","Spires","elite",0.74,0.71,[3],[["oracle","porter"],["scribe","oracle"],["oracle","golem"]],"pilares"],
		["La lente","Lens","combate",0.50,0.60,[4,5],[["diver"],["diver","weaver"],["diver","oracle"]],"hueco"],
		["Luz de boya","Beacon","hoguera",0.26,0.49,[6],[],""],
		["El pecio","Wreck","elite",0.74,0.49,[6],[["diver","scribe"],["diver","porter"],["oracle","weaver","diver"]],"puente"],
		["El meridiano","Meridian","combate",0.50,0.38,[7,8],[["oracle","diver"],["diver","golem"],["oracle","scribe","arana"]],"escudo"],
		["El muelle","Dock","tienda",0.26,0.27,[9],[],""],
		["El sextante","Sextant","suceso",0.74,0.27,[9],[],""],
		["El eclipse","Eclipse","jefe",0.50,0.16,[],[["diver","weaver"],["scribe","oracle"],["eclipse"]],"reloj"],
	]
	var result := []
	for i in route.size():
		var r: Array = route[i]
		var tip := I18n.t("foe_oracle" if i < 3 else "foe_diver")
		if r[2] == "elite":
			tip += I18n.pick(" Gana tres oleadas para llevarte 90 monedas extra.", " Win three waves for 90 extra coins.")
		elif i == 9:
			tip = I18n.t("foe_eclipse")
		elif i == 7:
			tip = I18n.pick("Compra mejoras a Brom antes del eclipse.", "Buy upgrades from Brom before the eclipse.")
		result.append({"id":"c5_%d" % i,"title":I18n.pick(r[0],r[1]),"type":r[2],
			"pos":Vector2(r[3],r[4]),"next":r[5],"waves":r[6],"boss":i == 9,
			"forma":r[7],"enemies":3,"wave_base":10,"bg":["river","lock","cripta","belfry"][i % 4],
			"subtitle":tip,"bonus_gold":90 if r[2] == "elite" else 0,
			"dc":15,"success_xp":110,"success_gold":80})
	return result


static func _raw_chapter(ch: int) -> Array:
	if ch == 5:
		return _sky_route()
	if ch == 4:
		return _bell_route()
	if ch == 3:
		return CHAPTER_3
	return CHAPTER_2 if ch == 2 else CHAPTER_1


static func chapter_nodes(ch: int = 1) -> Array:
	var out: Array = _raw_chapter(ch).duplicate(true)
	if I18n.is_en():
		for i in out.size():
			out[i] = _localize_node(out[i])
	return out


static func chapter_map(ch: int = 1) -> String:
	return "res://assets/fondos/mapa_cap%d.png" % (3 if ch == 5 else clampi(ch, 1, 4))


static func chapter_title(ch: int = 1) -> String:
	if ch == 5:
		return I18n.pick("Cap. 5 · El cielo sumergido", "Ch. 5 · The Sunken Sky")
	if ch == 4:
		return I18n.pick("Cap. 4 · Las doce mareas", "Ch. 4 · The Twelve Tides")
	if ch == 3:
		return I18n.pick("Cap. 3 · El río al revés", "Ch. 3 · The Backward River")
	if ch >= 2:
		return I18n.pick("Cap. 2 · Cripta y Bastión", "Ch. 2 · Crypt & Bastion")
	return I18n.pick("Cap. 1 · Bosque de Musgoviejo", "Ch. 1 · Oldmoss Forest")


const CHAPTER_ROUTE_FIELDS := ["node_index", "last_node", "completed", "victory", "shop_stock"]


static func open_chapter_with_cheats(state: Dictionary, chapter: int) -> Dictionary:
	var next := state.duplicate(true)
	var current := int(next.get("chapter", 1))
	if chapter == current:
		return next
	var routes: Dictionary = next.get("cheat_chapter_routes", {})
	var route := {}
	for field in CHAPTER_ROUTE_FIELDS:
		if next.has(field):
			route[field] = next[field]
	routes[str(current)] = route
	var fresh := new_run()
	var target: Dictionary = routes.get(str(chapter), {})
	for field in CHAPTER_ROUTE_FIELDS:
		next[field] = target.get(field, fresh[field])
	next["chapter"] = chapter
	next["cheat_chapter_routes"] = routes
	return next


static func advance_chapter(state: Dictionary) -> Dictionary:
	var ch := int(state.get("chapter", 1))
	if not bool(state.get("victory", false)) or ch not in [1, 2, 3, 4]:
		return state
	if ch == 4 and int(state.get("tide",1)) < 12:
		return state
	var next := open_chapter_with_cheats(state, ch + 1)
	state.merge(next, true)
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
		"bonus_atk": 0,
		"bonus_ac": 0,
		"extra_attack": false,
		"subclass": "",
		"subclasses": {},
		"shop_stock": {},
		"relics": [],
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
	var node := _localize_node(arr[idx].duplicate(true))
	if ch == 4:
		var tide := int(state.get("tide", 1))
		var shapes := ["esquinas", "puente", "pilares", "reloj", "cruz", "hueco", "escudo", "cuadro8"]
		node.forma = shapes[(idx + tide) % shapes.size()]
		if tide > 1 and not node.waves.is_empty():
			var escort := ["arana","artificiero","golem","cultista","esqueleto","porter"]
			node.waves[0] = ["scribe" if tide % 2 else "weaver", escort[(idx + tide) % escort.size()]]
	return node


static func victory_scene(state: Dictionary) -> String:
	var tide := int(state.get("tide",1))
	if state.chapter == 4 and tide > 1:
		return "victoria_mareas" if tide == 12 else "boat_%d" % tide
	return "victoria_cap%d" % int(state.chapter)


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


# Only the three optional stat picks change. Keep fixed gains, relics and purchases.
static func retrain(state: Dictionary, hid: String, build: Dictionary) -> Dictionary:
	var next := state.duplicate(true)
	var delta := int(build.bonus_ac) - int(state.bonus_ac)
	next.bonus_ac = build.bonus_ac
	next.bonus_atk = maxi(0, int(state.bonus_atk) - delta)
	next.bonus_damage = maxi(0, int(state.bonus_damage) - delta)
	next.bonus_max_hp = maxi(0, int(state.bonus_max_hp) + 3 * delta)
	next.extra_attack = build.extra_attack
	if build.level >= 3:
		set_hero_subclass(next, hid, build.subclass)
	return next


static func next_tide(state: Dictionary) -> Dictionary:
	if state.chapter != 4 or not state.victory or int(state.get("tide",1)) >= 12:
		return state
	var next := state.duplicate(true)
	var fresh := new_run()
	for key in CHAPTER_ROUTE_FIELDS:
		next[key] = fresh[key]
	next.tide = int(state.get("tide", 1)) + 1
	return next


static func shop_catalog(ch: int = 1) -> Array:
	var is_c2 := ch >= 2
	var p_cost := 35 if is_c2 else 25
	var r_cost := 75 if is_c2 else 45
	var w_cost := 90 if is_c2 else 55
	return [
		{
			"id": "pocion",
			"name": I18n.pick("Tinta lunar", "Moon ink"),
			"desc": I18n.pick("Empiezas el próximo combate con 2 de maná extra.", "Start the next fight with 2 extra mana."),
			"cost": p_cost,
			"max_stock": 2,
			"icon": "res://assets/ui/tienda_pocion.png",
		},
		{
			"id": "amuleto_roble",
			"name": I18n.pick("Amuleto de Roble", "Oak Charm"),
			"desc": I18n.t("guide_story_hp"),
			"cost": r_cost,
			"max_stock": 1,
			"icon": "res://assets/ui/tienda_roble.png",
		},
		{
			"id": "piedra_afilado",
			"name": I18n.pick("Piedra de Afilar", "Whetstone"),
			"desc": I18n.t("guide_story_hit"),
			"cost": w_cost,
			"max_stock": 1,
			"icon": "res://assets/ui/tienda_piedra.png",
		},
	]


static func reset_shop_stock(state: Dictionary) -> void:
	var ch := int(state.get("chapter", 1))
	var stock := {}
	for it in shop_catalog(ch):
		stock[it["id"]] = int(it["max_stock"])
	state["shop_stock"] = stock


static func shop_item_stock(state: Dictionary, item_id: String) -> int:
	var stock: Variant = state.get("shop_stock", {})
	if stock is Dictionary and stock.has(item_id):
		return maxi(0, int(stock[item_id]))
	for it in shop_catalog(int(state.get("chapter", 1))):
		if it["id"] == item_id:
			return int(it["max_stock"])
	return 0


static func buy_shop_item(state: Dictionary, item_id: String, hero_max_hp: int) -> Dictionary:
	var ch := int(state.get("chapter", 1))
	var found := {}
	for it in shop_catalog(ch):
		if it["id"] == item_id:
			found = it
			break
	if found.is_empty():
		return {"ok": false, "reason": I18n.pick("Objeto desconocido", "Unknown item"), "item": {}}
	var rem := shop_item_stock(state, item_id)
	if rem <= 0:
		return {"ok": false, "reason": I18n.pick("Agotado en este puesto", "Sold out at this stall"), "item": found}
	var gold := int(state.get("gold", 0))
	var cost := int(found["cost"])
	if gold < cost:
		return {"ok": false, "reason": I18n.pick("Oro insuficiente", "Not enough gold"), "item": found}
	state["gold"] = gold - cost
	if not (state.get("shop_stock") is Dictionary) or (state["shop_stock"] as Dictionary).is_empty():
		reset_shop_stock(state)
	state["shop_stock"][item_id] = rem - 1
	match item_id:
		"pocion":
			state["ink"] = int(state.get("ink", 0)) + 2
		"amuleto_roble":
			state["bonus_max_hp"] = int(state.get("bonus_max_hp", 0)) + 3
			state["max_hp"] = hero_max_hp + int(state.bonus_max_hp)
		"piedra_afilado":
			state["bonus_damage"] = int(state.get("bonus_damage", 0)) + 1
	return {"ok": true, "reason": "", "item": found}


static func apply_node_relic(state: Dictionary, node: Dictionary) -> String:
	var rel: Variant = node.get("relic", {})
	if not (rel is Dictionary) or (rel as Dictionary).is_empty():
		return ""
	var nid := str(node.get("id", ""))
	var relics: Array = state.get("relics", []) if (state.get("relics") is Array) else []
	if relics.has(nid):
		return ""
	relics.append(nid)
	state["relics"] = relics
	var stat := str(rel.get("stat", ""))
	if stat == "atk":
		state["bonus_atk"] = int(state.get("bonus_atk", 0)) + int(rel.get("amount", 1))
	elif stat == "dmg_hp":
		state["bonus_damage"] = int(state.get("bonus_damage", 0)) + int(rel.get("dmg", 1))
		var add_hp := int(rel.get("hp", 3))
		state["bonus_max_hp"] = int(state.get("bonus_max_hp", 0)) + add_hp
		state["max_hp"] = int(state.get("max_hp", 14)) + add_hp
	return str(rel.get("label_en" if I18n.is_en() else "label_es", ""))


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


static func _valid_save(value: Dictionary) -> bool:
	return int(value.get("tide",1)) in range(1,13) and value.get("hero_id") is String and value.get("completed") is Array and int(value.get("chapter", 1)) in [1, 2, 3, 4, 5]


static func save_state(state: Dictionary, path: String = SAVE_PATH) -> bool:
	return SafeFile.write(path, state, _valid_save) == OK


static func load_state(path: String = SAVE_PATH) -> Dictionary:
	var parsed := SafeFile.read(path, _valid_save)
	if parsed.is_empty():
		return {}
	if not (parsed.get("seen_dialogues") is Array):
		parsed["seen_dialogues"] = []
	if not parsed.has("last_node"):
		var comp: Array = parsed.get("completed", []) if (parsed.get("completed") is Array) else []
		parsed["last_node"] = int(comp[comp.size() - 1]) if not comp.is_empty() else -1
	if not parsed.has("subclass"):
		parsed["subclass"] = ""
	if not (parsed.get("subclasses") is Dictionary):
		parsed["subclasses"] = {}
	var leg_sub := str(parsed.get("subclass", ""))
	var leg_hid := str(parsed.get("hero_id", ""))
	if leg_sub != "" and leg_hid != "" and not (parsed["subclasses"] as Dictionary).has(leg_hid):
		parsed["subclasses"][leg_hid] = leg_sub
	if not parsed.has("bonus_atk"):
		parsed["bonus_atk"] = 0
	if not parsed.has("bonus_ac"):
		parsed["bonus_ac"] = 0
	if not parsed.has("extra_attack"):
		parsed["extra_attack"] = false
	if not (parsed.get("shop_stock") is Dictionary):
		parsed["shop_stock"] = {}
	if not (parsed.get("relics") is Array):
		parsed["relics"] = []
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


static func get_hero_subclass(state: Dictionary, hid: String) -> String:
	var subs: Variant = state.get("subclasses", {})
	if subs is Dictionary and (subs as Dictionary).has(hid):
		return str(subs[hid])
	if str(state.get("hero_id", "")) == hid:
		return str(state.get("subclass", ""))
	return ""


static func set_hero_subclass(state: Dictionary, hid: String, sub_id: String) -> void:
	if not (state.get("subclasses") is Dictionary):
		state["subclasses"] = {}
	state["subclasses"][hid] = sub_id
	if str(state.get("hero_id", "")) == hid:
		state["subclass"] = sub_id


static func clear_save(path: String = SAVE_PATH) -> void:
	SafeFile.clear(path)
