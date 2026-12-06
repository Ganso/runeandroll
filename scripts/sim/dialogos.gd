class_name Dialogues
extends RefCounted
## Story dialogue vignettes, hero-specific replies, and Cosme's retry lines.


static func hero_display_name(hero_id: String) -> String:
	match hero_id:
		"theobald":
			return "Teobaldo"
		"hildur":
			return "Hildur"
		"elowen":
			return "Elowen"
		_:
			return "Ulf"


static func _hero_intro_reply(hero_id: String) -> String:
	match hero_id:
		"hildur":
			return "Devolveremos cada hoja al altar de Valdetrébol. En cuanto a los goblins: Mi escudo hará el resto."
		"theobald":
			return "Un dado de cristal por ojo... qué derroche de maná. Tranquila, Brunilda: Mi calva brilla más que su suerte."
		"elowen":
			return "Si un bardo despistado y un orco con garrote me estorban en el sendero, acabaré antes de que anochezca."
		_:
			return "¡Ja! Un hobgoblin tramposo y un bardo con laúd desafinado. ¡Tráeme un jarro, Brunilda, que salimos ya!"


static func _hero_rasca_reply(hero_id: String) -> String:
	match hero_id:
		"hildur":
			return "Suelta esa hoja del trébol, Rasca. La suerte robada no detendrá un juramento."
		"theobald":
			return "Bonito garrote, muchacho. Lástima que mis proyectiles mágicos no fallen nunca."
		"elowen":
			return "Hablas demasiado alto para alguien al alcance de mi arco."
		_:
			return "¡Guarda ese palillo, Rasca! Mi hacha tiene muchas ganas de conocer tu casco."


static func scene(scene_id: String, hero_id: String) -> Array[Dictionary]:
	var hname := hero_display_name(hero_id)
	var hport := "retrato_%s.png" % (hero_id if hero_id in ["ulf", "hildur", "theobald", "elowen"] else "ulf")
	match scene_id:
		"intro_historia":
			return [
				{
					"speaker": "Cosme",
					"role": "Bardo narrador",
					"portrait": "retrato_cosme.png",
					"text": "¡Alto ahí! Soy Cosme, cronista oficial de la Posada del Último Dado. Si caes en combate, tranquilo: Yo vuelvo a cantar la estrofa desde el principio.",
				},
				{
					"speaker": "Brunilda",
					"role": "Posadera",
					"portrait": "retrato_brunilda.png",
					"text": "Escucha bien: Morduk el Bizco arrancó el Trébol de Cuatro Hojas del valle y repartió sus hojas entre sus lugartenientes. Rasca esconde la primera en Musgoviejo.",
				},
				{
					"speaker": "Morduk el Bizco",
					"role": "Señor hobgoblin",
					"portrait": "retrato_morduk.png",
					"text": "«La suerte de Valdetrébol ahora rueda en mis dados. Que venga quien quiera a reclamarla.»",
				},
				{
					"speaker": hname,
					"role": "Héroe",
					"portrait": hport,
					"text": _hero_intro_reply(hero_id),
				},
			]
		"jefe_rasca":
			return [
				{
					"speaker": "Rasca",
					"role": "Jefe de Musgoviejo",
					"portrait": "retrato_rasca.png",
					"text": "¡Eh, tú! Esta hoja del trébol me da toda la suerte del bosque. Mis bombas y mi garrote te van a dejar plano.",
				},
				{
					"speaker": hname,
					"role": "Héroe",
					"portrait": hport,
					"text": _hero_rasca_reply(hero_id),
				},
			]
		"victoria_cap1":
			return [
				{
					"speaker": "Cosme",
					"role": "Bardo narrador",
					"portrait": "retrato_cosme.png",
					"text": "¡Magnífico! La primera hoja del trébol vuelve al valle. Ya tengo el estribillo perfecto para mi balada.",
				},
				{
					"speaker": "Brunilda",
					"role": "Posadera",
					"portrait": "retrato_brunilda.png",
					"text": "Bien peleado. Pero no bajes la guardia: Morduk el Bizco aún guarda el resto del trébol más allá del bosque.",
				},
			]
		_:
			return []


static func cosme_retry_line(rng: RandomNumberGenerator) -> String:
	var lines := [
		"«¡Espera, espera! Así no rimaba la estrofa... Volvamos a empezar.»",
		"«Se me ha saltado una cuerda del laúd en el peor momento. ¡Otra toma!»",
		"«Esa parte queda mejor si la cantamos con más épica. ¿Repetimos?»",
		"«Nadie creerá ese final tan feo. Afinemos los dados y vamos de nuevo.»",
	]
	return lines[rng.randi_range(0, lines.size() - 1)]
