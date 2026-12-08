class_name CasualLevels
extends RefCounted
# Ported from Notrunner d7c689923e2c9f364e5edbbffd9956fe47b55416.
# Dulce Voltaje's levels (docs/versiones/DULCE_VOLTAJE.md §6): the first ten by hand
# (data/m3_niveles_fijos.json), then an endless generator. The same number always gives the same
# level: its own generator, seeded with the number.

const SEED_K := 1000003
const SEED_ADD := 17
const EPISODE := 15
const DISTRICTS := ["watson", "kabuki", "costa", "estatica"]

static var _fixed := {}
static var _calib := {}


static func fixed() -> Dictionary:
	if _fixed.is_empty():
		for l in JSON.parse_string(FileAccess.get_file_as_string("res://data/casual/m3_niveles_fijos.json")).lista:
			_fixed[int(l.n)] = l
	return _fixed


# Calibrated pace (tools/m3_calibrar.gd); data/m3.json's starting values if there is none yet.
static func pace() -> Dictionary:
	if _calib.is_empty():
		var cfg := CasualData.cfg()
		_calib = {"holgura": cfg.holgura.duplicate(), "ritmo": cfg.ritmo.duplicate(true)}
		if FileAccess.file_exists("res://data/casual/m3_calibracion.json"):
			var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/casual/m3_calibracion.json"))
			for k in ["holgura", "ritmo"]:
				if c.has(k):
					_calib[k] = c[k]
	return _calib


static func level_seed(n: int) -> int:
	return n * SEED_K + SEED_ADD


static func attempt_seed(n: int, attempt: int) -> int:
	return level_seed(n) * 31 + attempt


static func episode(n: int) -> int:
	return (n - 1) / EPISODE


static func district(n: int) -> String:
	return DISTRICTS[episode(n) % DISTRICTS.size()]


static func tag(n: int) -> String:
	if fixed().has(n):
		return String(fixed()[n].get("etiqueta", "normal"))
	var i := (n - 1) % EPISODE
	if i == 0:
		return "respiro"
	if i == 4 or i == 9:
		return "dificil"
	if i == 14:
		return "muy_dificil" if episode(n) >= 2 else "dificil"
	return "normal"


static func difficulty(n: int, t: String) -> float:
	var e := episode(n)
	var i := (n - 1) % EPISODE
	var off: float = {"respiro": -0.15, "normal": 0.0, "dificil": 0.12, "muy_dificil": 0.22}[t]
	return clampf(1.0 - exp(-e / 10.0) + 0.12 * i / 14.0 + off, 0.0, 1.2)


static func unlocked(n: int, what: String) -> bool:
	return n >= int(CasualData.cfg().calendario.get(what, 0))


static func introduces(n: int) -> String:
	for k in CasualData.cfg().calendario:
		if int(CasualData.cfg().calendario[k]) == n:
			return k
	return ""


static func generate(n: int) -> Dictionary:
	if fixed().has(n):
		var f: Dictionary = fixed()[n].duplicate(true)
		if not f.has("estrellas"):
			f["estrellas"] = _stars(f)
		return f
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed(n)
	for attempt in 10:
		var def := _make(n, rng)
		if validate(def).is_empty():
			return def
		rng.seed += 1
	var spare := {"n": n, "forma": "cuadro9", "colores": 6, "movimientos": 25, "etiqueta": "normal",
		"objetivos": [{"tipo": "recoger", "color": 0, "n": 25}, {"tipo": "recoger", "color": 2, "n": 25}]}
	spare["estrellas"] = _stars(spare)
	return spare


static func _make(n: int, rng: RandomNumberGenerator) -> Dictionary:
	var t := tag(n)
	var intro := introduces(n)
	if intro != "" and (t == "dificil" or t == "muy_dificil"):
		t = "normal"
	var d := difficulty(n, t) - (0.1 if intro != "" else 0.0)
	d = maxf(d, 0.0)
	var colours := 5 if d < 0.25 or t == "respiro" else 6
	var shape := _shape_pick(n)
	if n > 11 and shape == _shape_pick(n - 1):
		var names := _shape_names(n)
		shape = names[(names.find(shape) + 1) % names.size()]
	var cells := _cells(shape)
	var def := {"n": n, "forma": shape, "colores": colours, "etiqueta": t, "objetivos": [], "losas": [], "cristal": [],
		"candados": [], "glitch": [], "virus": [], "gatitos": {}}
	# Objective type.
	var kind := ""
	match intro:
		"losa", "dobles":
			kind = "encender"
		"cristal", "cristal3":
			kind = "romper"
		"gatito":
			kind = "gatitos"
	if kind == "":
		var weights: Dictionary = CasualData.cfg().pesos
		var opts := []
		for k in weights:
			var ok := true
			match k:
				"encender":
					ok = unlocked(n, "losa")
				"romper":
					ok = unlocked(n, "cristal")
				"gatitos":
					ok = unlocked(n, "gatito")
				"mixto":
					ok = unlocked(n, "dobles")
			if ok:
				opts.append(k)
		var total := 0
		for k in opts:
			total += int(weights[k])
		var roll := rng.randi_range(1, total)
		for k in opts:
			roll -= int(weights[k])
			if roll <= 0:
				kind = k
				break
	var parts := [kind]
	if kind == "mixto":
		var pool := ["recoger", "encender", "romper", "gatitos"].filter(func(k): return k != "gatitos" or unlocked(n, "gatito"))
		var a: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(a)
		parts = [a, pool[rng.randi_range(0, pool.size() - 1)]]
	var scale := 0.6 if parts.size() > 1 else 1.0
	var moves := 0.0
	var pace_ := pace()
	var ci := 0 if colours == 6 else 1
	var used := {}
	for p in parts:
		match p:
			"recoger":
				var k := (rng.randi_range(1, 2) if d < 0.3 else rng.randi_range(2, 3))
				var cols := range(colours)
				_shuffle(cols, rng)
				var per := int(round((15 + 25 * d) * scale))
				for j in k:
					def.objetivos.append({"tipo": "recoger", "color": cols[j], "n": per})
				moves += per * k / (float(pace_.ritmo.recoger[ci]) * k)
			"encender":
				var target := int(round(cells.size() * (0.35 + 0.5 * d) * scale))
				var pat := _pattern(cells, target, rng, {})
				var doubles := maxf(0.0, d - 0.3) * 0.6 if unlocked(n, "dobles") else 0.0
				var layers_total := 0
				for c in pat:
					var l := 2 if rng.randf() < doubles else 1
					def.losas.append([c.x, c.y, l])
					used[c] = true
					layers_total += l
				def.objetivos.append({"tipo": "encender"})
				moves += layers_total / float(pace_.ritmo.encender[ci])
			"romper":
				var target := int(round(cells.size() * (0.12 + 0.25 * d) * scale))
				var tops := _tops(cells)
				var pat := _pattern(cells.filter(func(c): return not tops.has(c) and not used.has(c)), target, rng, {})
				var total_layers := 0
				for c in pat:
					var l := 1
					if unlocked(n, "dobles") and rng.randf() < d * 0.5:
						l = 2
					if unlocked(n, "cristal3") and rng.randf() < maxf(0.0, d - 0.6) * 0.5:
						l = 3
					def.cristal.append([c.x, c.y, l])
					used[c] = true
					total_layers += l
				def.objetivos.append({"tipo": "romper"})
				moves += total_layers / float(pace_.ritmo.romper[ci])
			"gatitos":
				var total := 2 + int(floor(3 * d * scale))
				def.gatitos = {"total": total, "max": 1 if d < 0.5 else 2}
				def.objetivos.append({"tipo": "gatitos", "n": total})
				moves += total * 9 / float(pace_.ritmo.gatitos[ci])
			"puntos":
				var mv := 18 + int(round(8 * d))
				var target := int(round(mv * float(pace_.ritmo.ppm[ci]) * 0.45 / 500.0)) * 500
				def.objetivos.append({"tipo": "puntos", "n": target})
				moves += mv / float(pace_.holgura[t])
	# Extra obstacles.
	var free := cells.filter(func(c): return not used.has(c))
	if unlocked(n, "candado"):
		var k := int(round(cells.size() * 0.08 * d))
		for j in k:
			if free.is_empty():
				break
			var c: Vector2i = free[rng.randi_range(0, free.size() - 1)]
			free.erase(c)
			def.candados.append([c.x, c.y])
	if unlocked(n, "glitch") and rng.randf() < 0.35:
		var tops := _tops(cells)
		for j in 2 + int(round(2 * d)):
			var cand := free.filter(func(c): return not tops.has(c))
			if cand.is_empty():
				break
			var c: Vector2i = cand[rng.randi_range(0, cand.size() - 1)]
			free.erase(c)
			def.glitch.append([c.x, c.y])
	if unlocked(n, "virus") and def.gatitos.is_empty() and rng.randf() < 0.2:
		for j in rng.randi_range(1, 3):
			if free.is_empty():
				break
			var c: Vector2i = free[rng.randi_range(0, free.size() - 1)]
			free.erase(c)
			def.virus.append([c.x, c.y, maxi(7, 10 - int(round(3 * d)))])
	# More work than 45 moves can hold: the work shrinks to fit, not only the moves (before, past
	# the cap the slack stopped mattering and late levels drifted far below their win rate).
	var want := moves * float(pace_.holgura[t])
	if want > 45.0:
		_trim(def, rng, 45.0 / want)
	def["movimientos"] = clampi(int(round(want)), 12, 45)
	if parts == ["puntos"]:
		def.movimientos = clampi(18 + int(round(8 * d)), 12, 45)
	def["estrellas"] = _stars(def)
	return def


static func _trim(def: Dictionary, rng: RandomNumberGenerator, f: float) -> void:
	for g in def.objetivos:
		if g.tipo == "recoger":
			g.n = maxi(5, int(round(int(g.n) * f)))
		elif g.tipo == "gatitos":
			g.n = maxi(1, int(round(int(g.n) * f)))
			def.gatitos.total = g.n
	for key in ["losas", "cristal"]:
		var a: Array = def[key]
		if a.is_empty():
			continue
		var keep := maxi(1, int(round(a.size() * f)))
		_shuffle(a, rng)
		def[key] = a.slice(0, keep)


static func _stars(def: Dictionary) -> Array:
	var ppm: float = pace().ritmo.ppm[0 if int(def.get("colores", 6)) == 6 else 1]
	var mv := int(def.get("movimientos", 20))
	for g in def.objetivos:
		if g.tipo == "puntos":
			var m := int(g.n)
			return [m, _r500(m * 1.25, m), _r500(m * 1.6, _r500(m * 1.25, m))]
	var s2 := _r500(mv * ppm * 0.55, 0)
	return [0, s2, _r500(mv * ppm * 0.85, s2)]


static func _r500(v: float, above: int) -> int:
	var r := int(round(v / 500.0)) * 500
	return maxi(r, above + 500)


static func _cells(shape: String) -> Array:
	var rows: Array = CasualData.shapes()[shape].filas
	var out := []
	for r in 9:
		for c in 9:
			if rows[r][c] == "#":
				out.append(Vector2i(c, r))
	return out


static func _tops(cells: Array) -> Dictionary:
	var t := {}
	for c in 9:
		for r in 9:
			if Vector2i(c, r) in cells:
				t[Vector2i(c, r)] = true
				break
	return t


static func _shape_names(n: int) -> Array:
	var d := difficulty(n, tag(n))
	var names := CasualData.shapes().keys().filter(func(k): return int(CasualData.shapes()[k].min_nivel) <= n and (d >= 0.2 or _cells(k).size() >= 70))
	names.sort()
	return names


# The shape of level n, from its own small generator: cheap, so the next level can avoid it.
static func _shape_pick(n: int) -> String:
	if fixed().has(n):
		return String(fixed()[n].forma)
	var r := RandomNumberGenerator.new()
	r.seed = level_seed(n) + 5
	var names := _shape_names(n)
	return names[r.randi_range(0, names.size() - 1)]


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


# A symmetric set of cells among `cells` with about `target` of them (§6.5, step 5).
static func _pattern(cells: Array, target: int, rng: RandomNumberGenerator, _used: Dictionary) -> Array:
	if target <= 0 or cells.is_empty():
		return []
	var cands := {}
	var bottom := []
	for k in [2, 3, 4]:
		cands["banda_%d" % k] = cells.filter(func(c): return c.y >= 9 - k)
	cands["marco"] = cells.filter(func(c): return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d): return not (c + d) in cells))
	for k in [1, 2, 3]:
		cands["centro_%d" % k] = cells.filter(func(c): return maxi(absi(c.x - 4), absi(c.y - 4)) <= k)
	cands["ajedrez"] = cells.filter(func(c): return (c.x + c.y) % 2 == 0)
	cands["columnas"] = cells.filter(func(c): return c.x in [0, 2, 6, 8])
	cands["esquinas"] = cells.filter(func(c): return (c.x <= 2 or c.x >= 6) and (c.y <= 2 or c.y >= 6))
	cands["aspa"] = cells.filter(func(c): return c.x == c.y or c.x == 8 - c.y or absi(c.x - c.y) == 1 or absi(c.x + c.y - 8) == 1)
	cands["abajo_mitad"] = cells.filter(func(c): return c.y >= 4)
	var keys := cands.keys()
	keys.sort()
	var best: Array = []
	var best_d := 1 << 30
	for k in keys:
		var p: Array = cands[k]
		if p.is_empty():
			continue
		var dd := absi(p.size() - target) * 10 + rng.randi_range(0, 9)
		if dd < best_d:
			best_d = dd
			best = p
	return best


# What is wrong with a level, or "" (§6.8).
static func validate(def: Dictionary) -> String:
	if not CasualData.shapes().has(String(def.forma)):
		return "forma"
	var cells := _cells(String(def.forma))
	var mv := int(def.get("movimientos", 0))
	if mv < 12 or mv > 45:
		return "movimientos"
	if def.objetivos.is_empty() or def.objetivos.size() > 3:
		return "objetivos"
	for g in def.objetivos:
		if g.tipo == "recoger" and int(g.color) >= int(def.colores):
			return "color"
	for t in def.get("losas", []):
		if not Vector2i(t[0], t[1]) in cells:
			return "losa"
	for g in def.objetivos:
		if g.tipo == "encender" and def.get("losas", []).is_empty():
			return "sin losas"
		if g.tipo == "romper" and def.get("cristal", []).is_empty():
			return "sin cristal"
	var b := CasualBoard.from_level(def, attempt_seed(int(def.n), 0))
	if b.valid_swaps().size() < 3:
		return "pocas jugadas"
	var st: Array = def.get("estrellas", [0, 1, 2])
	if not (st[1] > st[0] and st[2] > st[1]):
		return "estrellas"
	return ""
