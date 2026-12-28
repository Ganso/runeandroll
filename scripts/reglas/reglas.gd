class_name Rules
extends RefCounted
## Pure, deterministic 5e-inspired combat rules for Rune & Roll (no SceneTree/Node dependencies).
## All randomness comes from the caller's RandomNumberGenerator so runs are 100% reproducible.

const SHIELD_COST := 3
const HEROES := {
	"ulf": {
		"name": "Ulf",
		"class_name": "Bárbaro",
		"hp": 22,
		"ac": 13,
		"attack_bonus": 4,
		"dmg_count": 1,
		"dmg_sides": 10,
		"dmg_bonus": 3,
		"hit_die": 12,
		"con_mod": 2,
		"max_mana": 10,
		"runes": [
			{"id": "furia", "name": "Furia", "cost": 3, "type": "active", "desc": "Tus dos próximos impactos de espada causan 2 puntos más de daño cada uno."},
			{"id": "temerario", "name": "Temerario", "cost": 0, "type": "toggle", "desc": "Mientras esté activo, tanto tú al atacar con espadas como tus enemigos tiraréis dos dados para acertar y usaréis el mejor."},
		],
	},
	"hildur": {
		"name": "Hildur",
		"class_name": "Paladina",
		"hp": 18,
		"ac": 16,
		"attack_bonus": 4,
		"dmg_count": 1,
		"dmg_sides": 6,
		"dmg_bonus": 0,
		"hit_die": 10,
		"con_mod": 2,
		"max_mana": 10,
		"runes": [
			{"id": "manos", "name": "Manos", "cost": 3, "type": "active", "desc": "Hildur recupera hasta 6 puntos de salud al instante."},
			{"id": "castigo", "name": "Castigo", "cost": 2, "type": "charge", "desc": "Une escudos para ganar Guardia. Cuando un enemigo la consuma, podrás usar este poder para devolverle entre 3 y 10 puntos de daño."},
		],
	},
	"theobald": {
		"name": "Theobald",
		"class_name": "Mago",
		"hp": 16,
		"ac": 13,
		"attack_bonus": 5,
		"dmg_count": 1,
		"dmg_sides": 4,
		"dmg_bonus": 0,
		"hit_die": 8,
		"con_mod": 2,
		"max_mana": 10,
		"runes": [
			{"id": "proyectil", "name": "Proyectil", "cost": 2, "type": "active", "desc": "Lanzas tres dardos que siempre aciertan. Cada uno causa entre 2 y 4 puntos de daño."},
			{"id": "escudo_arcano", "name": "Escudo", "cost": SHIELD_COST, "type": "reaction", "desc": "Puedes activar o desactivar Escudo. Si está activo y tienes 3 puntos de maná, los gasta para bloquear todo el daño del siguiente golpe, incluso si es crítico."},
		],
	},
	"elowen": {
		"name": "Elowen",
		"class_name": "Exploradora",
		"hp": 19,
		"ac": 15,
		"attack_bonus": 5,
		"dmg_count": 1,
		"dmg_sides": 6,
		"dmg_bonus": 1,
		"hit_die": 10,
		"con_mod": 2,
		"max_mana": 10,
		"runes": [
			{"id": "presa", "name": "Presa", "cost": 2, "type": "active", "desc": "Marca al enemigo elegido durante tus próximas tres jugadas. Cada golpe de espada que aciertes contra él causa entre 1 y 6 puntos de daño adicional. Puedes volver a marcar cuando termine el efecto."},
			{"id": "espinas", "name": "Espinas", "cost": 2, "type": "active", "desc": "Marca primero a un enemigo con Presa. Al activar Espinas, el contador de Presa vuelve a tres. Combina dos tipos distintos de gemas en jugadas seguidas para dispararle una flecha adicional. Si empiezas la secuencia en la última jugada, ganas otra para completarla."},
		],
	},
}


const LEVEL_XP := [0, 0, 240, 680, 1400, 2400, 3500, 4800, 6400]

const ENEMIES := {
	"goblin": {
		"name": "Goblin",
		"hp": 32,
		"ac": 13,
		"atk": 4,
		"dmg_sides": 4,
		"dmg_bonus": 1,
		"intent": "ataque",
		"xp": 50,
		"gold": 6,
		"scale": 0.90,
		"tint": Color(1.0, 1.0, 1.0),
	},
	"chaman": {
		"name": "Chamán",
		"hp": 36,
		"ac": 12,
		"atk": 4,
		"dmg_sides": 4,
		"dmg_bonus": 1,
		"intent": "escarcha",
		"xp": 60,
		"gold": 8,
		"scale": 0.88,
		"tint": Color(0.82, 0.9, 1.18),
	},
	"trampero": {
		"name": "Trampero",
		"hp": 34,
		"ac": 13,
		"atk": 4,
		"dmg_sides": 4,
		"dmg_bonus": 1,
		"intent": "telarana",
		"xp": 60,
		"gold": 8,
		"scale": 0.88,
		"tint": Color(1.06, 1.0, 0.8),
	},
	"artificiero": {
		"name": "Artificiero",
		"hp": 44,
		"ac": 13,
		"atk": 4,
		"dmg_sides": 4,
		"dmg_bonus": 1,
		"intent": "bomba",
		"xp": 70,
		"gold": 10,
		"scale": 0.92,
		"tint": Color(1.16, 0.88, 0.78),
	},
	"rasca": {
		"name": "Rasca (Jefe)",
		"hp": 92,
		"ac": 14,
		"atk": 5,
		"dmg_sides": 6,
		"dmg_bonus": 2,
		"intent": "bomba",
		"xp": 150,
		"gold": 40,
		"scale": 1.32,
		"tint": Color(1.22, 0.84, 0.7),
	},
	"esqueleto": {
		"name": "Esqueleto",
		"hp": 44,
		"ac": 13,
		"atk": 4,
		"dmg_sides": 6,
		"dmg_bonus": 1,
		"intent": "ataque",
		"xp": 65,
		"gold": 9,
		"scale": 1.24,
		"tint": Color(1.0, 1.0, 1.0),
		"revives": true,
	},
	"arana": {
		"name": "Araña gigante",
		"hp": 36,
		"ac": 13,
		"atk": 4,
		"dmg_sides": 4,
		"dmg_bonus": 2,
		"intent": "telarana",
		"xp": 60,
		"gold": 8,
		"scale": 0.96,
		"tint": Color(1.0, 1.0, 1.0),
	},
	"porter": {
		"name": "Porteador del río",
		"hp": 32,
		"ac": 12,
		"atk": 4,
		"dmg_sides": 4,
		"dmg_bonus": 2,
		"xp": 60,
		"gold": 9,
		"scale": 1.04,
		"intent": "basket",
		"tint": Color.WHITE,
	},
	"keeper": {
		"name": "Guardián del canal",
		"hp": 40,
		"ac": 13,
		"atk": 5,
		"dmg_sides": 6,
		"dmg_bonus": 1,
		"xp": 75,
		"gold": 12,
		"scale": 1.12,
		"intent": "gate",
		"tint": Color.WHITE,
	},
	"oracle": {
		"name":"Oráculo", "art":"cultista", "hp":44, "ac":12, "atk":5,
		"dmg_sides":6, "dmg_bonus":1, "xp":80, "gold":14, "scale":1.04,
		"intent":"spell", "tint":Color(0.62,1.35,0.7),
	},
	"diver": {
		"name":"Buzo lunar", "art":"keeper", "hp":49, "ac":12, "atk":5,
		"dmg_sides":6, "dmg_bonus":1, "xp":80, "gold":14, "scale":1.04,
		"intent":"spell", "tint":Color(0.78,0.68,1.48),
	},
	"eclipse": {
		"name":"Astrónomo", "art":"caballero_cripta", "hp":158, "ac":14, "atk":5,
		"dmg_sides":6, "dmg_bonus":1, "xp":80, "gold":14, "scale":1.24,
		"intent":"spell", "tint":Color(0.82,0.58,1.52),
	},
	"rook": {
		"name":"Torre", "art":"golem", "hp":25, "ac":12, "atk":5,
		"dmg_sides":6, "dmg_bonus":1, "xp":80, "gold":14, "scale":1.04,
		"intent":"spell", "tint":Color(1.36,0.72,0.52),
	},
	"bishop": {
		"name":"Alfil", "art":"esqueleto", "hp":27, "ac":12, "atk":5,
		"dmg_sides":6, "dmg_bonus":1, "xp":80, "gold":14, "scale":1.04,
		"intent":"spell", "tint":Color(0.58,1.26,1.35),
	},
	"queen": {
		"name":"Dama roja", "art":"morduk", "hp":86, "ac":14, "atk":5,
		"dmg_sides":6, "dmg_bonus":1, "xp":80, "gold":14, "scale":1.24,
		"intent":"spell", "tint":Color(1.55,0.54,0.7),
	},
	"weaver": {
		"name": "Tejedora de sal", "art": "cultista",
		"hp": 39, "ac": 12, "atk": 5, "dmg_sides": 6, "dmg_bonus": 1,
		"xp": 80, "gold": 14, "scale": 1.05, "intent": "spell", "tint": Color(0.52,0.94,1.35),
	},
	"scribe": {
		"name": "Escriba de brea", "art": "keeper",
		"hp": 44, "ac": 12, "atk": 5, "dmg_sides": 6, "dmg_bonus": 1,
		"xp": 80, "gold": 14, "scale": 1.05, "intent": "spell", "tint": Color(1.25,0.62,1.16),
	},
	"bell": {
		"name": "Campanero", "art": "caballero_cripta",
		"hp": 139, "ac": 14, "atk": 5, "dmg_sides": 6, "dmg_bonus": 1,
		"xp": 80, "gold": 14, "scale": 1.26, "intent": "spell", "tint": Color(1.38,0.85,0.45),
	},
	"wheel": {
		"name": "Autómata del molino",
		"hp": 136,
		"ac": 14,
		"atk": 6,
		"dmg_sides": 8,
		"dmg_bonus": 2,
		"xp": 255,
		"gold": 80,
		"scale": 1.3,
		"intent": "mill",
		"tint": Color.WHITE,
	},
	"golem": {
		"name": "Gólem rúnico",
		"hp": 48,
		"ac": 14,
		"atk": 4,
		"dmg_sides": 6,
		"dmg_bonus": 2,
		"intent": "ataque",
		"xp": 75,
		"gold": 12,
		"scale": 1.12,
		"tint": Color(1.0, 1.0, 1.0),
	},
	"cultista": {
		"name": "Cultista",
		"hp": 38,
		"ac": 13,
		"atk": 5,
		"dmg_sides": 4,
		"dmg_bonus": 2,
		"intent": "podredumbre",
		"xp": 70,
		"gold": 11,
		"scale": 1.32,
		"tint": Color(1.0, 1.0, 1.0),
	},
	"caballero_cripta": {
		"name": "Caballero Óseo",
		"hp": 108,
		"ac": 15,
		"atk": 6,
		"dmg_sides": 8,
		"dmg_bonus": 2,
		"intent": "ataque",
		"xp": 190,
		"gold": 55,
		"scale": 1.26,
		"tint": Color(1.0, 1.0, 1.0),
	},
	"morduk": {
		"name": "Morduk (Jefe)",
		"hp": 128,
		"ac": 15,
		"atk": 6,
		"dmg_sides": 8,
		"dmg_bonus": 3,
		"intent": "podredumbre",
		"xp": 240,
		"gold": 75,
		"scale": 1.34,
		"tint": Color(1.0, 1.0, 1.0),
	},
}


const SUBCLASSES := {
	"ulf": [
		{"id": "berserker", "name": "Berserker", "rune": {"id": "tajo_salvaje", "name": "Tajo", "cost": 3, "type": "active", "desc": "Prepara tu espada. El próximo impacto alcanza también a otro enemigo por la mitad del daño."}},
		{"id": "lobo", "name": "Guerrero Lobo", "rune": {"id": "aullido", "name": "Aliento", "cost": 3, "type": "active", "desc": "Recuperas hasta 4 puntos de salud. Puedes repetirlo mientras te falte salud y tengas 3 puntos de maná."}},
	],
	"hildur": [
		{"id": "vengadora", "name": "Vengadora", "rune": {"id": "luz_abrasadora", "name": "Luz", "cost": 3, "type": "active", "desc": "Cuando Castigo esté listo, activa Luz antes de responder. Tu respuesta causa 2 puntos más de daño."}},
		{"id": "protectora", "name": "Protectora", "rune": {"id": "egida", "name": "Égida", "cost": 3, "type": "active", "desc": "Elige una gema normal y conviértela en escudo. Podrás ver el resultado antes de confirmar."}},
	],
	"theobald": [
		{"id": "evocador", "name": "Evocador", "rune": {"id": "bola_fuego", "name": "Ascua", "cost": 3, "type": "active", "desc": "El marco naranja identifica la gema que marcas. Cuando la combines o la retires con un potenciador, una llama causará entre 3 y 8 puntos de daño a cada enemigo."}},
		{"id": "abjurador", "name": "Abjurador", "rune": {"id": "muro_arcano", "name": "Permutar", "cost": 3, "type": "active", "desc": "Elige dos gemas normales vecinas para intercambiarlas. Puedes preparar una jugada aunque aún no formes una línea."}},
	],
	"elowen": [
		{"id": "cazadora", "name": "Cazadora", "rune": {"id": "flecha_doble", "name": "Doble", "cost": 3, "type": "active", "desc": "Tras marcar una presa y activar Espinas, prepara una segunda flecha para su secuencia. Las dos alcanzarán a tu presa."}},
		{"id": "bosque", "name": "Guardián", "rune": {"id": "balsamo", "name": "Bálsamo", "cost": 3, "type": "active", "desc": "Tras marcar una presa y activar Espinas, prepara una cura de 3 puntos de salud. Se activa al completar una secuencia de Espinas que incluya pociones."}},
	],
}


const ULTIMATE_RUNES := {
	"ulf": {"id": "torbellino", "name": "Torbellino", "cost": 5, "type": "active", "desc": "Elige una espada con una gema normal a cada lado. Las dos se convertirán en espadas. Confirma la fila para atacar."},
	"hildur": {"id": "aura_solar", "name": "Aura solar", "cost": 5, "type": "active", "desc": "Cuando Castigo esté listo, activa Aura solar antes de responder. Los demás enemigos reciben la mitad del daño que devuelvas al agresor."},
	"theobald": {"id": "gran_bola_fuego", "name": "Bola Fuego", "cost": 5, "type": "active", "desc": "La explosión alcanza a todos los enemigos. Para calcular el daño, tira cuatro dados de seis caras y suma 2."},
	"elowen": {"id": "lluvia_flechas", "name": "Lluvia", "cost": 5, "type": "active", "desc": "Tras marcar una presa y activar Espinas, prepara tres flechas más para su secuencia. Se repartirán entre los enemigos que sigan en pie."},
}


const HEROES_EN := {
	"ulf": {
		"name": "Ulf",
		"class_name": "Barbarian",
		"runes": [
			{"name": "Rage", "desc": "Your next two sword hits each deal 2 extra damage."},
			{"name": "Reckless", "desc": "While this power is active, both your sword attacks and enemy attacks roll two dice to hit and use the better result."},
		],
	},
	"hildur": {
		"name": "Hildur",
		"class_name": "Paladin",
		"runes": [
			{"name": "Lay Hands", "desc": "Hildur immediately recovers up to 6 health."},
			{"name": "Smite", "desc": "Match shields to gain Guard. When an enemy consumes it, use this power to deal 3 to 10 damage back to that attacker."},
		],
	},
	"theobald": {
		"name": "Theobald",
		"class_name": "Wizard",
		"runes": [
			{"name": "Missile", "desc": "You fire three bolts that always hit. Each deals 2 to 4 damage."},
			{"name": "Shield", "desc": "You can turn Shield on or off. While active, it spends 3 mana per hit to block all damage, even from critical hits."},
		],
	},
	"elowen": {
		"name": "Elowen",
		"class_name": "Ranger",
		"runes": [
			{"name": "Mark", "desc": "Mark the chosen enemy for your next three moves. Each sword hit against that foe deals 1 to 6 extra damage. You can mark again when the effect ends."},
			{"name": "Thorns", "desc": "Mark an enemy first. Activating Thorns resets Mark to three moves. Match different gem types on consecutive moves to fire an extra arrow. If you start the sequence on the last move, you get one more to finish."},
		],
	},
}

const SUBCLASSES_EN := {
	"ulf": [
		{"name": "Berserker", "rune": {"name": "Cleave", "desc": "Prepare your sword. Your next hit strikes another enemy for half its damage."}},
		{"name": "Wolf Warrior", "rune": {"name": "Recover", "desc": "Recover up to 4 health. Use it again whenever you are hurt and have 3 mana."}},
	],
	"hildur": [
		{"name": "Avenger", "rune": {"name": "Light", "desc": "Once Smite is ready, activate Light to deal 2 extra damage when you strike back."}},
		{"name": "Protector", "rune": {"name": "Aegis", "desc": "Choose an ordinary gem to turn into a shield. You can see the result before confirming."}},
	],
	"theobald": [
		{"name": "Evoker", "rune": {"name": "Ember", "desc": "The orange frame follows your marked gem. When matched or cleared by a booster, it releases a flame that deals 3 to 8 damage to each enemy."}},
		{"name": "Abjurer", "rune": {"name": "Swap", "desc": "Choose two neighboring ordinary gems to swap. You can prepare a move even when it makes no match."}},
	],
	"elowen": [
		{"name": "Hunter", "rune": {"name": "Twin Shot", "desc": "Once you have marked a prey and activated Thorns, prepare a second arrow. Both arrows strike your prey."}},
		{"name": "Warden", "rune": {"name": "Balm", "desc": "Once you have marked a prey and activated Thorns, prepare a heal for 3 health. It triggers when a completed Thorns sequence includes potions."}},
	],
}

const ULTIMATE_RUNES_EN := {
	"ulf": {"name": "Whirlwind", "desc": "Choose a sword with an ordinary gem on either side. Both become swords. Confirm the row to attack."},
	"hildur": {"name": "Sun Aura", "desc": "Once Smite is ready, activate Sun Aura before striking back. Other enemies take half the damage you deal to the attacker."},
	"theobald": {"name": "Fireball", "desc": "The explosion hits every enemy. Roll four six-sided dice and add 2 to determine damage."},
	"elowen": {"name": "Volley", "desc": "Once you have marked a prey and activated Thorns, prepare three more arrows. They are shared among surviving enemies."},
}


static func get_hero(hero_id: String) -> Dictionary:
	var key := hero_id if HEROES.has(hero_id) else "ulf"
	var base: Dictionary = HEROES[key].duplicate(true)
	if I18n.is_en() and HEROES_EN.has(key):
		var tr: Dictionary = HEROES_EN[key]
		base["name"] = tr["name"]
		base["class_name"] = tr["class_name"]
		for i in mini(base["runes"].size(), tr["runes"].size()):
			base["runes"][i]["name"] = tr["runes"][i]["name"]
			base["runes"][i]["desc"] = tr["runes"][i]["desc"]
	return base


static func get_enemy(enemy_id: String) -> Dictionary:
	var key := enemy_id if ENEMIES.has(enemy_id) else "goblin"
	var base: Dictionary = ENEMIES[key].duplicate(true)
	base["name"] = I18n.t("foe_name_" + key)
	base["desc"] = I18n.t("foe_" + key)
	return base


static func get_subclasses(hero_id: String) -> Array:
	var key := hero_id if SUBCLASSES.has(hero_id) else "ulf"
	var base: Array = SUBCLASSES[key].duplicate(true)
	if I18n.is_en() and SUBCLASSES_EN.has(key):
		var tr: Array = SUBCLASSES_EN[key]
		for i in mini(base.size(), tr.size()):
			base[i]["name"] = tr[i]["name"]
			base[i]["rune"]["name"] = tr[i]["rune"]["name"]
			base[i]["rune"]["desc"] = tr[i]["rune"]["desc"]
	return base


static func get_ultimate_rune(hero_id: String, subclass: String = "") -> Dictionary:
	var variants := {
		"lobo": ["resistir", "Resistir", "Endure", 4, "Recibirás la mitad del daño del próximo ataque que te alcance.", "Take half damage from the next enemy attack that hits you."],
		"protectora": ["santuario", "Santuario", "Sanctuary", 0, "La primera vez que un enemigo consume tu Guardia en cada oleada, recuperas hasta 3 puntos de salud automáticamente.", "The first time an enemy consumes your Guard each wave, you automatically recover up to 3 health."],
		"abjurador": ["transmutar", "Transmutar", "Transmute", 4, "Elige una gema normal y el tipo que quieres darle. Puedes elegir cualquier tipo salvo maná.", "Choose an ordinary gem and the type it should become. You may choose any type except mana."],
		"bosque": ["paso_ligero", "Paso leve", "Light Step", 3, "Intercambia dos gemas vecinas sin formar una línea. Conservas la primera jugada de tu secuencia.", "Swap two neighboring gems without making a match. Your current sequence stays intact."]
	}
	if variants.has(subclass):
		var v: Array = variants[subclass]
		return {"id": v[0], "name": I18n.pick(v[1], v[2]), "cost": v[3], "type": "passive" if subclass == "protectora" else "active", "desc": I18n.pick(v[4], v[5])}
	var key := hero_id if ULTIMATE_RUNES.has(hero_id) else "ulf"
	var base: Dictionary = ULTIMATE_RUNES[key].duplicate(true)
	if I18n.is_en() and ULTIMATE_RUNES_EN.has(key):
		var tr: Dictionary = ULTIMATE_RUNES_EN[key]
		base["name"] = tr["name"]
		base["desc"] = tr["desc"]
	return base


static func level_for_xp(xp: int) -> int:
	var lvl := 1
	for i in range(2, LEVEL_XP.size()):
		if xp >= LEVEL_XP[i]:
			lvl = i
	return lvl


static func roll_d20(rng: RandomNumberGenerator, advantage: bool = false, disadvantage: bool = false) -> Dictionary:
	var a := rng.randi_range(1, 20)
	if advantage == disadvantage:
		return {"result": a, "rolls": [a], "natural_20": a == 20, "natural_1": a == 1}
	var b := rng.randi_range(1, 20)
	var chosen := maxi(a, b) if advantage else mini(a, b)
	return {"result": chosen, "rolls": [a, b], "natural_20": chosen == 20, "natural_1": chosen == 1}


static func roll_dice(rng: RandomNumberGenerator, count: int, sides: int) -> Dictionary:
	var total := 0
	var rolls: Array[int] = []
	for i in count:
		var r := rng.randi_range(1, sides)
		total += r
		rolls.append(r)
	return {"total": total, "rolls": rolls}


static func resolve_hero_attack(
	rng: RandomNumberGenerator,
	hero_id: String,
	target_ac: int,
	extra_gems: int = 0,
	opts: Dictionary = {}
) -> Dictionary:
	var h := get_hero(hero_id)
	var forced_crit: bool = opts.get("forced_crit", false)
	var advantage: bool = opts.get("advantage", false)
	var disadvantage: bool = opts.get("disadvantage", false)
	var furia: bool = opts.get("furia", false)
	var castigo: bool = opts.get("castigo", false)
	var presa: bool = opts.get("presa", false)
	var bonus_atk: int = int(opts.get("bonus_atk", 0))
	var bonus_dmg: int = int(opts.get("bonus_dmg", 0))

	var atk_bonus: int = int(h["attack_bonus"]) + bonus_atk
	var d20 := {"result": 20, "rolls": [20], "natural_20": true, "natural_1": false}
	var hit := true
	var crit := forced_crit
	var fumble := false
	if not forced_crit:
		d20 = roll_d20(rng, advantage, disadvantage)
		fumble = d20["natural_1"]
		crit = d20["natural_20"]
		hit = crit or (not fumble and d20["result"] + atk_bonus >= target_ac)

	var dmg := 0
	var dmg_parts: Array[String] = []
	if hit:
		var dice_mult := 2 if crit else 1
		var gem_bonus := mini(extra_gems, 3)
		var base_roll := roll_dice(rng, h["dmg_count"] * dice_mult, h["dmg_sides"])
		dmg = base_roll["total"] + h["dmg_bonus"] + bonus_dmg + gem_bonus
		dmg_parts.append("%dd%d (%d) + %d" % [h["dmg_count"] * dice_mult, h["dmg_sides"], base_roll["total"], int(h["dmg_bonus"]) + bonus_dmg])
		if gem_bonus > 0:
			dmg_parts.append(I18n.pick("+%d gemas", "+%d gems") % gem_bonus)
		if furia:
			dmg += 2
			dmg_parts.append(I18n.pick("+2 Furia", "+2 Rage"))
		if castigo:
			var smite_roll := roll_dice(rng, 1 * dice_mult, 8)
			dmg += smite_roll["total"]
			dmg_parts.append(I18n.pick("+%dd8 (%d) Castigo", "+%dd8 (%d) Smite") % [1 * dice_mult, smite_roll["total"]])
		if presa:
			var mark_roll := roll_dice(rng, 1 * dice_mult, 6)
			dmg += mark_roll["total"]
			dmg_parts.append(I18n.pick("+%dd6 (%d) Presa", "+%dd6 (%d) Mark") % [1 * dice_mult, mark_roll["total"]])

	var roll_txt := ""
	if forced_crit:
		roll_txt = I18n.pick("Crítico automático", "Auto critical")
	elif d20["rolls"].size() == 2:
		var tag := I18n.pick("ventaja", "advantage") if advantage else I18n.pick("desventaja", "disadvantage")
		roll_txt = I18n.pick("%s d20 (%d, %d) + %d = %d contra CA %d", "%s d20 (%d, %d) + %d = %d vs AC %d") % [tag, d20["rolls"][0], d20["rolls"][1], atk_bonus, d20["result"] + atk_bonus, target_ac]
	else:
		roll_txt = I18n.pick("d20 (%d) + %d = %d contra CA %d", "d20 (%d) + %d = %d vs AC %d") % [d20["result"], atk_bonus, d20["result"] + atk_bonus, target_ac]

	var outcome := I18n.pick("falla", "miss")
	if fumble:
		outcome = I18n.pick("pifia", "fumble")
	elif crit:
		outcome = I18n.pick("crítico · %d daño (%s)", "crit · %d dmg (%s)") % [dmg, " ".join(dmg_parts)]
	elif hit:
		outcome = I18n.pick("impacto · %d daño (%s)", "hit · %d dmg (%s)") % [dmg, " ".join(dmg_parts)]

	return {
		"hit": hit,
		"crit": crit,
		"fumble": fumble,
		"d20": d20["result"],
		"rolls": d20["rolls"],
		"damage": dmg,
		"formula": "%s: %s -> %s" % [h["name"], roll_txt, outcome],
	}


static func resolve_enemy_attack(
	rng: RandomNumberGenerator,
	enemy_name: String,
	enemy_atk: int,
	enemy_dmg_sides: int,
	enemy_dmg_bonus: int,
	hero_ac: int,
	opts: Dictionary = {}
) -> Dictionary:
	var advantage: bool = opts.get("advantage", false)
	var disadvantage: bool = opts.get("disadvantage", false)
	var resistance: bool = opts.get("resistance", false)
	var arcane_shield_ready: bool = opts.get("arcane_shield_ready", false)

	var d20 := roll_d20(rng, advantage, disadvantage)
	var total: int = int(d20["result"]) + enemy_atk
	var crit: bool = d20["natural_20"]
	var fumble: bool = d20["natural_1"]
	var hit: bool = crit or (not fumble and total >= hero_ac)
	var shielded := false

	if hit and arcane_shield_ready:
		hit = false
		shielded = true

	var dmg := 0
	if hit:
		var dr := roll_dice(rng, 2 if crit else 1, enemy_dmg_sides)
		dmg = (dr["total"] + enemy_dmg_bonus) * int(opts.get("damage_multiplier", 2))
		if resistance:
			dmg = maxi(1, dmg / 2)

	var roll_txt := ""
	if d20["rolls"].size() == 2:
		var tag := I18n.pick("ventaja", "advantage") if advantage else I18n.pick("desventaja", "disadvantage")
		roll_txt = I18n.pick("%s d20 (%d, %d) + %d = %d contra CA %d", "%s d20 (%d, %d) + %d = %d vs AC %d") % [tag, d20["rolls"][0], d20["rolls"][1], enemy_atk, total, hero_ac]
	else:
		roll_txt = I18n.pick("d20 (%d) + %d = %d contra CA %d", "d20 (%d) + %d = %d vs AC %d") % [d20["result"], enemy_atk, total, hero_ac]

	var outcome := I18n.pick("falla", "miss")
	if shielded:
		outcome = I18n.pick("Escudo bloquea el crítico y gasta %d puntos de maná.", "Shield blocks the critical hit and spends %d mana.") % SHIELD_COST if crit else I18n.pick("Escudo bloquea el golpe y gasta %d puntos de maná.", "Shield blocks the hit and spends %d mana.") % SHIELD_COST
	elif crit:
		outcome = I18n.pick("crítico · %d daño", "crit · %d dmg") % dmg
	elif hit:
		outcome = I18n.pick("impacto · %d daño%s", "hit · %d dmg%s") % [dmg, I18n.pick(" (resistido)", " (resisted)") if resistance else ""]

	return {
		"hit": hit,
		"crit": crit,
		"fumble": fumble,
		"shielded": shielded,
		"d20": d20["result"],
		"rolls": d20["rolls"],
		"damage": dmg,
		"formula": "%s: %s -> %s" % [enemy_name, roll_txt, outcome],
	}


static func resolve_heal(
	rng: RandomNumberGenerator,
	hero_id: String,
	extra_gems: int = 0,
	advantage: bool = false,
	crit: bool = false
) -> Dictionary:
	var h := get_hero(hero_id)
	var sides: int = h["hit_die"]
	var count := 2 if crit else 1
	var r1 := roll_dice(rng, count, sides)
	var best: Dictionary = r1
	if advantage and not crit:
		var r2 := roll_dice(rng, count, sides)
		if r2["total"] > r1["total"]:
			best = r2
	var capped_extra := mini(extra_gems, 2)
	var dice_heal := maxi(1, int(ceil(float(best["total"]) * 0.72)))
	var heal := maxi(1, dice_heal + h["con_mod"] + capped_extra)
	return {
		"heal": heal,
		"rolls": best["rolls"],
		"formula": I18n.pick("Poción: %d + %d%s = %d PG", "Potion: %d + %d%s = %d HP") % [
			dice_heal, h["con_mod"],
			(" +%d" % capped_extra if capped_extra > 0 else ""), heal
		],
	}


static func resolve_death_save(rng: RandomNumberGenerator) -> Dictionary:
	var r := rng.randi_range(1, 20)
	var success := r >= 10
	var successes := 0
	var failures := 0
	var revived := false
	if r == 20:
		revived = true
		successes = 1
	elif r == 1:
		failures = 2
	elif success:
		successes = 1
	else:
		failures = 1
	return {
		"roll": r,
		"success": success,
		"revived": revived,
		"successes": successes,
		"failures": failures,
		"formula": I18n.pick("Salvación contra muerte: d20 (%d) -> %s", "Death save: d20 (%d) -> %s") % [
			r, I18n.pick("¡20 natural! Se levanta con 1 PG", "Natural 20! Rises with 1 HP") if revived else (I18n.pick("éxito", "success") if success else (I18n.pick("pifia (2 fallos)", "fumble (2 fails)") if r == 1 else I18n.pick("fallo", "fail")))
		],
	}


static func resolve_bomb_damage(rng: RandomNumberGenerator, multiplier: int = 2) -> Dictionary:
	var r := roll_dice(rng, 1, 6)
	var total: int = (int(r["total"]) + 2) * multiplier
	return {
		"damage": total,
		"rolls": r["rolls"],
		"formula": I18n.pick("Bomba: ¡estalla! (1d6+2)x%d = %d daño", "Bomb: Boom! (1d6+2)x%d = %d dmg") % [multiplier, total],
	}
