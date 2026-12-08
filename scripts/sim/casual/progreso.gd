class_name CasualProgress
extends RefCounted
# Progress rules adapted from Notrunner d7c689923e2c9f364e5edbbffd9956fe47b55416.

var data := {}


static func fresh() -> Dictionary:
	var pots := {}
	for id in CasualData.cfg().potenciadores.ids:
		pots[id] = int(CasualData.cfg().potenciadores.regalo)
	return {"nivel": 1, "estrellas": "", "records": [], "fallos": {}, "intentos": {}, "potenciadores": pots,
		"premios_recogidos": 0, "caja": 0, "cajas": 0, "logros": [], "tutoriales": [], "visto": false,
		"stats": {"partidas": 0, "victorias": 0, "rayos": 0, "burbujas": 0, "prismas": 0, "drones": 0, "combos": 0,
			"caramelos": 0, "gatitos": 0, "glitch": 0, "mejor_oleada": 0, "tres": 0},
		"sesion": {"niveles": 0}, "en_curso": {}}


static func from(d: Dictionary) -> CasualProgress:
	var p := CasualProgress.new()
	p.data = fresh()
	for k in d:
		p.data[k] = d[k]
	for k in fresh().stats:
		if not p.data.stats.has(k):
			p.data.stats[k] = 0
	p.data.nivel = int(p.data.nivel)
	return p


func stars_of(n: int) -> int:
	var s: String = data.estrellas
	return int(s[n - 1]) if n - 1 < s.length() else 0


func beaten(n: int) -> bool:
	return n < int(data.nivel)


func total_stars() -> int:
	var t := 0
	for ch in String(data.estrellas):
		t += int(ch)
	return t


func record_of(n: int) -> int:
	return int(data.records[n - 1]) if n - 1 < data.records.size() else 0


func attempt(n: int) -> int:
	return int(data.intentos.get(str(n), 0))


func next_attempt(n: int) -> int:
	data.intentos[str(n)] = attempt(n) + 1
	return attempt(n)


func fails(n: int) -> int:
	return int(data.fallos.get(str(n), 0))


# Extra moves after failing (§7.5).
func mercy_moves(n: int) -> int:
	if beaten(n):
		return 0
	var f := fails(n)
	var h: Dictionary = CasualData.cfg().ayuda
	return int(h.mas5) if f >= 5 else (int(h.mas3) if f >= 3 else 0)


func can_skip(n: int) -> bool:
	return not beaten(n) and fails(n) >= int(CasualData.cfg().ayuda.saltar)


func skip(n: int) -> void:
	if can_skip(n):
		_set_stars(n, 0)
		data.nivel = maxi(int(data.nivel), n + 1)
		data.fallos.erase(str(n))


func _set_stars(n: int, s: int) -> void:
	var st: String = data.estrellas
	while st.length() < n:
		st += "0"
	st = st.substr(0, n - 1) + str(s) + st.substr(n)
	data.estrellas = st


static func stars_for(score: int, thresholds: Array) -> int:
	if score >= int(thresholds[2]):
		return 3
	if score >= int(thresholds[1]):
		return 2
	return 1


func win(n: int, score: int, thresholds: Array, tag: String, coins: int, stats: Dictionary,
		used_boosters: bool, moves_left_before_final: int, rng: RandomNumberGenerator) -> Dictionary:
	var stars := stars_for(score, thresholds)
	var old := stars_of(n)
	var first := not beaten(n)
	var out := {"estrellas": stars, "repetido": not first, "potenciadores": {},
		"caja": false, "logros": [], "nuevas": maxi(0, stars - old)}
	data.premios_recogidos = int(data.premios_recogidos) + coins
	if stars > old or first:
		_set_stars(n, maxi(stars, old))
	while data.records.size() < n:
		data.records.append(0)
	data.records[n - 1] = maxi(int(data.records[n - 1]), score)
	data.fallos.erase(str(n))
	if first:
		data.nivel = maxi(int(data.nivel), n + 1)
	# Episode end.
	if first and n % 15 == 0:
		_gift(out, 2, rng)
	data.caja = int(data.caja) + out.nuevas
	while int(data.caja) >= int(CasualData.cfg().caja.estrellas):
		data.caja = int(data.caja) - int(CasualData.cfg().caja.estrellas)
		data.cajas = int(data.cajas) + 1
		out.caja = true
		_gift(out, 2, rng)
	# Stats and achievements.
	var st: Dictionary = data.stats
	st.victorias = int(st.victorias) + 1
	st.partidas = int(st.partidas) + 1
	if stars == 3 and old < 3:
		st.tres = int(st.tres) + 1
	_add_stats(stats)
	data.sesion.niveles = int(data.sesion.niveles) + 1
	var conds := {
		"primera": true,
		"por_los_pelos": moves_left_before_final == 0,
		"perfeccion_30": int(st.tres) >= 30,
		"nivel_100": int(data.nivel) > 100,
		"sin_trampa": tag == "muy_dificil" and not used_boosters,
		"maraton": int(data.sesion.niveles) >= 25,
	}
	_check_achievements(conds, stats, out, rng)
	return out


func lose(n: int, coins: int, stats: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if not beaten(n):
		data.fallos[str(n)] = fails(n) + 1
	data.stats.partidas = int(data.stats.partidas) + 1
	data.premios_recogidos = int(data.premios_recogidos) + coins
	_add_stats(stats)
	var out := {"logros": [], "potenciadores": {}}
	_check_achievements({}, stats, out, rng)
	return out


func _add_stats(stats: Dictionary) -> void:
	var st: Dictionary = data.stats
	st.mejor_oleada = maxi(int(st.mejor_oleada), int(stats.get("oleada_max", 0)))
	st.caramelos = int(st.caramelos) + int(stats.get("caramelos", 0))
	st.gatitos = int(st.gatitos) + int(stats.get("gatitos", 0))
	st.glitch = int(st.glitch) + int(stats.get("glitch", 0))
	st.combos = int(st.combos) + stats.get("combos", []).size()


func _check_achievements(conds: Dictionary, stats: Dictionary, out: Dictionary, rng: RandomNumberGenerator) -> void:
	var combos: Array = stats.get("combos", [])
	var all := conds.duplicate()
	all["cascada_8"] = int(stats.get("oleada_max", 0)) >= 8
	all["dos_prismas"] = "prisma_prisma" in combos
	all["dos_burbujas"] = "burbuja_burbuja" in combos
	all["fiesta"] = bool(stats.get("fiesta", false))
	all["gatitos_50"] = int(data.stats.gatitos) >= 50
	all["antivirus"] = int(data.stats.glitch) >= 100
	for id in CasualData.cfg().logros:
		if all.get(id, false) and not id in data.logros:
			data.logros.append(id)
			out.logros.append(id)
			_gift(out, 2, rng)


func _gift(out: Dictionary, n: int, rng: RandomNumberGenerator) -> void:
	var w: Dictionary = CasualData.cfg().caja.pesos
	for j in n:
		var total := 0
		for k in w:
			total += int(w[k])
		var roll := rng.randi_range(1, total)
		for k in w:
			roll -= int(w[k])
			if roll <= 0:
				if int(data.potenciadores.get(k, 0)) < int(CasualData.cfg().potenciadores.tope):
					data.potenciadores[k] = int(data.potenciadores.get(k, 0)) + 1
					out.potenciadores[k] = int(out.potenciadores.get(k, 0)) + 1
				break


func use_booster(id: String) -> bool:
	if int(data.potenciadores.get(id, 0)) <= 0:
		return false
	data.potenciadores[id] = int(data.potenciadores[id]) - 1
	return true
