class_name Dialogues
extends RefCounted
## Story dialogue vignettes, hero-specific replies, and Cosme's retry lines.


static func hero_display_name(hero_id: String) -> String:
	match hero_id:
		"theobald":
			return I18n.pick("Teobaldo", "Theobald")
		"hildur":
			return "Hildur"
		"elowen":
			return "Elowen"
		_:
			return "Ulf"


static func _hero_intro_reply(hero_id: String) -> String:
	match hero_id:
		"hildur":
			return I18n.pick(
				"Devolveremos cada hoja al altar de Valdetrébol. En cuanto a los goblins: Mi escudo hará el resto.",
				"We will return every leaf to Clovervale's altar. As for the goblins: My shield will handle the rest."
			)
		"theobald":
			return I18n.pick(
				"Un dado de cristal por ojo... qué derroche de maná. Tranquila, Brunilda: Mi calva brilla más que su suerte.",
				"A crystal die for an eye... what a waste of mana. Relax, Brunhilde: My bald head shines brighter than their luck."
			)
		"elowen":
			return I18n.pick(
				"Si un bardo despistado y un orco con garrote me estorban en el sendero, acabaré antes de que anochezca.",
				"If a scatterbrained bard and a club-wielding orc block my trail, I will finish before nightfall."
			)
		_:
			return I18n.pick(
				"¡Ja! Un hobgoblin tramposo y un bardo con laúd desafinado. ¡Tráeme un jarro, Brunilda, que salimos ya!",
				"Ha! A cheating hobgoblin and a bard with an out-of-tune lute. Pour me a mug, Brunhilde, we ride out now!"
			)


static func _hero_rasca_reply(hero_id: String) -> String:
	match hero_id:
		"hildur":
			return I18n.pick(
				"Suelta esa hoja del trébol, Rasca. La suerte robada no detendrá un juramento.",
				"Drop that clover leaf, Scratch. Stolen luck cannot stop a sacred oath."
			)
		"theobald":
			return I18n.pick(
				"Bonito garrote, muchacho. Lástima que mis proyectiles mágicos no fallen nunca.",
				"Nice club, lad. Shame my magic missiles never miss."
			)
		"elowen":
			return I18n.pick(
				"Hablas demasiado alto para alguien al alcance de mi arco.",
				"You talk far too loudly for someone within range of my bow."
			)
		_:
			return I18n.pick(
				"¡Guarda ese palillo, Rasca! Mi hacha tiene muchas ganas de conocer tu casco.",
				"Put that toothpick away, Scratch! My axe is eager to meet your helm."
			)


static func scene(scene_id: String, hero_id: String) -> Array[Dictionary]:
	var hname := hero_display_name(hero_id)
	var hport := "retrato_%s.png" % (hero_id if hero_id in ["ulf", "hildur", "theobald", "elowen"] else "ulf")
	var mill_reply := ""
	if scene_id == "jefe_wheel":
		match hero_id:
			"hildur":
				mill_reply = I18n.pick("Poneos detrás de mí. El agua saldrá de golpe.", "Get behind me. All that water will rush out at once.")
			"theobald":
				mill_reply = I18n.pick("Si invierto el giro, puede que nos ahorremos el baño.", "If I reverse the spin, we might stay dry.")
			"elowen":
				mill_reply = I18n.pick("¿Veis esa tabla suelta? Por ahí podemos pasar.", "See that loose plank? We can slip through there.")
			_:
				mill_reply = I18n.pick("Yo la paro. Vosotros apartad los sacos.", "I'll stop it. You get the sacks out of the way.")

	if scene_id.begins_with("boat_"):
		var boat := int(scene_id.get_slice("_",1))
		var logbook := [
			["El segundo bote trae un cargamento de botas izquierdas. Espero que el tercero tenga las otras.", "The second boat is full of left boots. I hope the third has the others."],
			["El tercero traía un ciempiés. Las botas eran suyas.", "The third carried a centipede. Those were his boots."],
			["Hay una carta en el cuarto. La escribió el campanero. Pide que nadie toque la cuerda roja.", "A letter in the fourth. The bell keeper says nobody should touch the red rope."],
			["El quinto viene cargado de cuerda roja. Será mejor dejarlo atado por ahora.", "The fifth is loaded with red rope. We should probably leave it tied up."],
			["¡Medio puerto a salvo! He encontrado una llave de bronce bajo el banco de popa.", "Half the fleet is safe! I found a bronze key under the stern seat."],
			["La llave encaja en el séptimo bote. Dentro hay una campanita sin badajo.", "The key fits the seventh boat. Inside is a little bell with no clapper."],
			["El octavo trae un badajo de cristal. ¿Y si la torre solo intentaba llamar a su pequeña?", "The eighth brings a glass clapper. What if the tower was calling its little one?"],
			["El noveno venía vacío. He dejado la campanita a bordo y el agua se ha calmado.", "The ninth was empty. I left the little bell aboard and the water went still."],
			["Diez barcas. Dos sombras bajo el agua. Ambas se mueven cuando acerco el badajo.", "Ten boats. Two shadows underwater. Both move when I bring the clapper close."],
			["Once. La última está debajo de la torre. Tú distrae al campanero y yo haré sonar la pequeña.", "Eleven. The last is under the tower. Distract the keeper while I ring the little bell."]]
		if boat >= 2 and boat <= 11:
			return [{"speaker":"Zarza","role":"","portrait":"retrato_zarza.png","text": I18n.pick(logbook[boat-2][0],logbook[boat-2][1])}]
	match scene_id:
		"intro_cap5":
			return [
				{"speaker":"Zarza","role":"","portrait":"retrato_zarza.png","text":I18n.pick("Doce barcas en el puerto. Y doce lunas en el agua. Mira arriba. ¿Dónde están las estrellas?", "Twelve boats in port. Twelve moons in the water. Look up. Where are the stars?")},
				{"speaker":hname,"role":"","portrait":hport,"text":I18n.pick("En las redes. Trae un cuchillo y una barca. Vamos a devolverlas.", "Caught in the nets. Bring a knife and a boat. Let's set them free.")}]
		"jefe_eclipse":
			return [
				{"speaker":"Zarza","role":"","portrait":"retrato_zarza.png","text":I18n.pick("El astrónomo ató el cielo al fondo para que nadie volviera a perderse en el mar.", "The astronomer tied the sky to the seabed so no one would ever get lost at sea again.")},
				{"speaker":hname,"role":"","portrait":hport,"text":I18n.pick("¿Y cómo van a volver los que aún no ven la costa?", "How will those beyond sight of land ever find their way home?")}]
		"victoria_cap5":
			return [
				{"speaker":hname,"role":"","portrait":hport,"text":I18n.pick("Al cortar la última red se encendió el norte. Luego una luz diminuta contestó desde el horizonte.", "When the last net broke, the north lit up. Then a tiny light answered from the horizon.")},
				{"speaker":"Zarza","role":"","portrait":"retrato_zarza.png","text":I18n.pick("Cosme, baja del tejado. Pon otro plato. Acaba de llegar la barca trece.", "Cosmo, get off the roof. Set one more place. Boat thirteen just came in.")}]
		"intro_cap4":
			return [
				{"speaker": "Zarza", "role": "", "portrait": "retrato_zarza.png", "text": I18n.pick("Ha vuelto el agua. Pero cada campanada se lleva una barca. Ya van doce.", "The water is back. But every toll takes a boat. Twelve gone so far.")},
				{"speaker": hname, "role": "", "portrait": hport, "text": I18n.pick("Entonces nos queda una campanada para subir a la torre.", "Then we have one toll left to climb the tower.")}]
		"jefe_bell":
			return [{"speaker": "Zarza", "role": "", "portrait": "retrato_zarza.png", "text": I18n.pick("¡Las barcas están dentro de la campana! Cuando levante el mazo, mueve las espadas antes de que las atrape.", "The boats are inside the bell! When he raises his hammer, move your swords before he traps them.")}]
		"victoria_mareas":
			return [
				{"speaker": "Zarza", "role": "", "portrait": "retrato_zarza.png", "text": I18n.pick("Doce barcas en el puerto. ¿Oyes eso? Es la primera vez en años que se oyen las gaviotas.", "Twelve boats in port. Hear that? For the first time in years we can hear the gulls.")},
				{"speaker": hname, "role": "", "portrait": hport, "text": I18n.pick("Y a Cosme. Dice que le devolvamos la del tejado.", "And Cosmo. He wants the one from the roof back.")}]
		"victoria_cap4":
			return [{"speaker": I18n.pick("Cosme","Cosmo"), "role": "", "portrait": "retrato_cosme.png", "text": I18n.pick("¡Una barca en el tejado! Por fin puedo pescar desde la cama. Quedan once por sacar. Cada marea cambia el camino.", "A boat on the roof! At last I can fish from bed. Eleven more to free. Each tide changes the path.")}]
		"intro_cap3":
			return [
				{"speaker": I18n.pick("Cosme", "Cosmo"), "role": "", "portrait": "retrato_cosme.png", "text": I18n.pick("La suerte ha vuelto a Valdetrébol. La harina, por lo visto, sigue de viaje.", "Luck is back in Clovervale. The flour seems to be taking the scenic route.")},
				{"speaker": "Zarza", "role": "", "portrait": "retrato_zarza.png", "text": I18n.pick("Mira la rueda. ¡Está enviando el agua cuesta arriba! Vamos a seguir esos sacos.", "Look at the wheel. It's sending water uphill! Let's follow those sacks.")},
			]
		"c3_lock_intro":
			return [
				{"speaker": "Zarza", "role": "", "portrait": "retrato_zarza.png", "text": I18n.pick("Las compuertas del Bastión se quedaron cerradas. Si frenamos las ruedas pequeñas, podremos llegar al molino.", "The Bastion gates are stuck shut. Stop the little wheels and we can reach the mill.")},
			]
		"c3_fire_intro":
			return [
				{"speaker": "Ortiga", "role": "", "portrait": "retrato_ortiga.png", "text": I18n.pick("Guardé las últimas brasas. Siéntate un rato mientras se seca la ropa.", "I saved the last embers. Sit down while your clothes dry.")},
			]
		"jefe_wheel":
			return [
				{"speaker": I18n.pick("Cosme", "Cosmo"), "role": "", "portrait": "retrato_cosme.png", "text": I18n.pick("¡Ahí está el atasco! Esa rueda aún cree que tiene que llenar el foso de Morduk.", "There's the trouble! That wheel is still trying to fill Morduk's moat.")},
				{"speaker": hname, "role": "", "portrait": hport, "text": mill_reply},
			]
		"victoria_cap3":
			return [
				{"speaker": I18n.pick("Cosme", "Cosmo"), "role": "", "portrait": "retrato_cosme.png", "text": I18n.pick("¡El río vuelve a bajar! Ahora solo nos falta una mesa más grande.", "The river is running downhill again! Now we just need a bigger table.")},
			]
		"intro_historia":
			return [
				{
					"speaker": I18n.pick("Cosme", "Cosmo"),
					"role": I18n.pick("Bardo narrador", "Storyteller bard"),
					"portrait": "retrato_cosme.png",
					"text": I18n.pick(
						"¡Alto ahí! Soy Cosme, cronista oficial de la Posada del Último Dado. Si caes en combate, tranquilo: Yo vuelvo a cantar la estrofa desde el principio.",
						"Hold it! I am Cosmo, official chronicler of the Last Die Inn. If you fall in battle, worry not: I will sing the verse again from the top."
					),
				},
				{
					"speaker": I18n.pick("Brunilda", "Brunhilde"),
					"role": I18n.pick("Posadera", "Innkeeper"),
					"portrait": "retrato_brunilda.png",
					"text": I18n.pick(
						"Escucha bien: Morduk el Bizco arrancó el Trébol de Cuatro Hojas del valle y repartió sus hojas entre sus lugartenientes. Rasca esconde la primera en Musgoviejo.",
						"Listen close: Morduk the Squint tore the Four-Leaf Clover from the valley and split its leaves among his lieutenants. Scratch hides the first in Oldmoss."
					),
				},
				{
					"speaker": I18n.pick("Morduk el Bizco", "Morduk the Squint"),
					"role": I18n.pick("Señor hobgoblin", "Hobgoblin warlord"),
					"portrait": "retrato_morduk.png",
					"text": I18n.pick(
						"«La suerte de Valdetrébol ahora rueda en mis dados. Que venga quien quiera a reclamarla.»",
						"\"Clovervale's luck rolls in my dice now. Let whoever dares come claim it.\""
					),
				},
				{
					"speaker": hname,
					"role": I18n.pick("Héroe", "Hero"),
					"portrait": hport,
					"text": _hero_intro_reply(hero_id),
				},
			]
		"jefe_rasca":
			return [
				{
					"speaker": I18n.pick("Rasca", "Scratch"),
					"role": I18n.pick("Jefe de Musgoviejo", "Oldmoss Boss"),
					"portrait": "retrato_rasca.png",
					"text": I18n.pick(
						"¡Eh, tú! Esta hoja del trébol me da toda la suerte del bosque. Mis bombas y mi garrote te van a dejar plano.",
						"Hey, you! This clover leaf gives me all the luck in the woods. My bombs and my club will flatten you."
					),
				},
				{
					"speaker": hname,
					"role": I18n.pick("Héroe", "Hero"),
					"portrait": hport,
					"text": _hero_rasca_reply(hero_id),
				},
			]
		"victoria_cap1":
			return [
				{
					"speaker": I18n.pick("Cosme", "Cosmo"),
					"role": I18n.pick("Bardo narrador", "Storyteller bard"),
					"portrait": "retrato_cosme.png",
					"text": I18n.pick(
						"¡Magnífico! La primera hoja del trébol vuelve al valle. Ya tengo el estribillo perfecto para mi balada.",
						"Splendid! The first clover leaf returns to the valley. I already have the perfect chorus for my ballad."
					),
				},
				{
					"speaker": I18n.pick("Brunilda", "Brunhilde"),
					"role": I18n.pick("Posadera", "Innkeeper"),
					"portrait": "retrato_brunilda.png",
					"text": I18n.pick(
						"Bien peleado. Pero no bajes la guardia: Morduk el Bizco aún guarda el resto del trébol más allá del bosque.",
						"Well fought. Still, stay sharp: Morduk the Squint holds the rest of the clover beyond the woods."
					),
				},
			]
		"intro_cap2":
			return [
				{
					"speaker": I18n.pick("Tía Ortiga", "Aunt Nettle"),
					"role": I18n.pick("Herbolaria", "Herbalist"),
					"portrait": "retrato_ortiga.png",
					"text": I18n.pick(
						"Más allá de la cueva os esperan gólems de piedra y los cultistas de Morduk. Cuidado con sus gemas malditas.",
						"Beyond the cave, stone golems and Morduk's cultists await. Watch out for their cursed gems."
					),
				},
				{
					"speaker": hname,
					"role": I18n.pick("Héroe", "Hero"),
					"portrait": hport,
					"text": I18n.pick(
						"Nada nos detendrá hasta recuperar el trébol entero.",
						"Nothing will stop us until we recover the entire clover."
					),
				},
			]
		"jefe_cripta":
			return [
				{
					"speaker": I18n.pick("Caballero Óseo", "Bone Knight"),
					"role": I18n.pick("Guardián de la Cripta", "Crypt Guardian"),
					"portrait": "retrato_caballero_cripta.png",
					"text": I18n.pick(
						"«Ningún vivo cruza este altar con la segunda hoja del trébol.»",
						"\"No living soul crosses this altar with the second clover leaf.\""
					),
				},
			]
		"jefe_morduk":
			return [
				{
					"speaker": I18n.pick("Morduk el Bizco", "Morduk the Squint"),
					"role": I18n.pick("Señor del Bastión", "Bastion Warlord"),
					"portrait": "retrato_morduk.png",
					"text": I18n.pick(
						"¡Así que tumbaste a Rasca! Ven a probar mi cristal del destino y mis bombas del Bastión.",
						"So you felled Scratch! Come test my crystal of fate and my Bastion bombs."
					),
				},
				{
					"speaker": hname,
					"role": I18n.pick("Héroe", "Hero"),
					"portrait": hport,
					"text": _hero_rasca_reply(hero_id),
				},
			]
		"victoria_cap2":
			return [
				{
					"speaker": I18n.pick("Cosme", "Cosmo"),
					"role": I18n.pick("Bardo narrador", "Storyteller bard"),
					"portrait": "retrato_cosme.png",
					"text": I18n.pick(
						"¡Morduk derrotado! El Bastión cae y la suerte vuelve por fin a Valdetrébol.",
						"Morduk defeated! The Bastion falls and luck finally returns to Clovervale."
					),
				},
			]
		_:
			return []


static func cosme_retry_line(rng: RandomNumberGenerator) -> String:
	var lines := [
		I18n.pick("«¡Espera, espera! Así no rimaba la estrofa... Volvamos a empezar.»", "\"Wait, wait! That verse did not rhyme at all... Let us start over.\""),
		I18n.pick("«Se me ha saltado una cuerda del laúd en el peor momento. ¡Otra toma!»", "\"A lute string snapped right at the worst beat. Another take!\""),
		I18n.pick("«Esa parte queda mejor si la cantamos con más épica. ¿Repetimos?»", "\"That part sounds better sung with more bravado. Shall we try again?\""),
		I18n.pick("«Nadie creerá ese final tan feo. Afinemos los dados y vamos de nuevo.»", "\"Nobody would believe such an ugly ending. Tune the dice and roll again!\""),
	]
	return lines[rng.randi_range(0, lines.size() - 1)]
