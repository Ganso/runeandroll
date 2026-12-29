extends SceneTree
# Dulce Voltaje's board engine (CasualBoard, docs/versiones/DULCE_VOLTAJE.md §4, §14).
#   ~/bin/godot-4-fp --headless --path . --script tests/test_m3_tablero.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FALLO: ", what)


# A board from 9 strings: a–f candies, # glass, g glitch, k kitten, . outside, space empty.
# Upper case A–F: locked candy. Special overrides as [col, row, kind].
func board(rows: Array, specials := [], seed := 7) -> CasualBoard:
	var b := CasualBoard.new()
	b.rng.seed = seed
	for arr in [b.mask, b.kind, b.layers, b.lock, b.tile, b.virus, b.coin]:
		arr.resize(81)
		arr.fill(0)
	b.colour.resize(81)
	b.colour.fill(-1)
	b.uid.resize(81)
	b.uid.fill(0)
	b.colours = 6
	b.moves_left = 20
	for r in 9:
		var row: String = rows[r] if r < rows.size() else "         "
		for c in 9:
			var ch := row[c]
			var i := CasualBoard.idx(c, r)
			if ch == ".":
				continue
			b.mask[i] = 1
			if "abcdef".contains(ch):
				b._put(i, CasualBoard.CANDY, "abcdef".find(ch))
			elif "ABCDEF".contains(ch):
				b._put(i, CasualBoard.CANDY, "ABCDEF".find(ch))
				b.lock[i] = 1
			elif ch == "#":
				b._put(i, CasualBoard.GLASS, -1)
				b.layers[i] = 1
			elif ch == "g":
				b._put(i, CasualBoard.GLITCH, -1)
			elif ch == "k":
				b._put(i, CasualBoard.KITTEN, -1)
	for s in specials:
		b.kind[CasualBoard.idx(s[0], s[1])] = s[2]
	b._find_spawners_and_exits()
	b.exits.fill(-1)
	b.goals = [{"tipo": "puntos", "n": 999999, "hecho": 0}]
	return b


# A filler with no lines: rows of a repeating pattern of 6 colours shifted per row.
func filler(r: int) -> String:
	var s := ""
	for c in 9:
		s += "abcdef"[(c + r * 2) % 6]
	return s


func full(overrides: Dictionary) -> Array:
	var rows := []
	for r in 9:
		var row := filler(r)
		if overrides.has(r):
			var o: String = overrides[r]
			var chars := row.split("")
			for c in 9:
				if o[c] != "?":
					chars[c] = o[c]
			row = "".join(chars)
		rows.append(row)
	return rows


func _initialize() -> void:
	# The filler itself has no lines.
	var b0 := board(full({}))
	ok(b0.find_groups().is_empty(), "el relleno de prueba no trae líneas")
	var lone := board(full({}), [[4, 4, CasualBoard.DRONE]])
	ok(lone.valid_swaps().is_empty(), "solo se puede tocar el dron")
	var hint := CasualBot.choose(lone, RandomNumberGenerator.new())
	ok(hint.get("tap") == Vector2i(4, 4), "la pista muestra el dron aunque su valor sea negativo")
	ok(CasualBot.choose(b0, RandomNumberGenerator.new()).is_empty(), "sin jugadas no hay pista")
	_patterns()
	_activations()
	_gravity()
	_blockers()
	_play_many()
	_save_load()
	print("test_m3_tablero: %d comprobaciones, %d fallos" % [checks, fails])
	quit(1 if fails > 0 else 0)


func classify(rows: Array, swap := []) -> Array:
	var b := board(rows)
	var out := []
	for g in b.find_groups():
		out.append(b._classify(g, swap, {})[0])
	return out


func _patterns() -> void:
	var z := "?????????"
	ok(classify(full({4: "aaa" + z.substr(3)})).size() >= 1, "tres en línea hacen grupo")
	ok(classify(full({4: "aaaab" + z.substr(5)})).has(CasualBoard.BOLT_V), "4 en horizontal: rayo vertical")
	var v4 := {}
	for r in [2, 3, 4, 5]:
		v4[r] = "a" + z.substr(1)
	v4[6] = "b" + z.substr(1)
	ok(classify(full(v4)).has(CasualBoard.BOLT_H), "4 en vertical: rayo horizontal")
	ok(classify(full({4: "aaaaa" + z.substr(5)})).has(CasualBoard.PRISM), "5 en línea: prisma")
	ok(classify(full({2: "a" + z.substr(1), 3: "a" + z.substr(1), 4: "aaa" + z.substr(3)})).has(CasualBoard.BUBBLE), "L: burbuja")
	ok(classify(full({2: "?a" + z.substr(2), 3: "?a" + z.substr(2), 4: "aaa" + z.substr(3)})).has(CasualBoard.BUBBLE), "T: burbuja")
	ok(classify(full({3: "aa" + z.substr(2), 4: "aa" + z.substr(2)})).has(CasualBoard.DRONE), "cuadrado: dron")
	ok(classify(full({4: "aaaaa" + z.substr(5), 3: "a" + z.substr(1), 2: "a" + z.substr(1)})).has(CasualBoard.PRISM), "prisma manda sobre burbuja")
	# A locked candy still lines up.
	ok(classify(full({4: "aAa" + z.substr(3)})).size() >= 1, "el caramelo con candado forma línea")
	# Origin: the swapped cell.
	var b := board(full({4: "aaaab" + z.substr(5)}))
	var g: Dictionary = b.find_groups().filter(func(x): return x.colour == 0)[0]
	ok(b._classify(g, [CasualBoard.idx(2, 4)], {})[1] == CasualBoard.idx(2, 4), "el especial nace donde llegó el dedo")


func _activations() -> void:
	var b := board(full({}), [[4, 4, CasualBoard.BOLT_H]])
	var area := b._effect_cells(CasualBoard.BOLT_H, 4, 4)
	ok(area.size() == 9 and area.all(func(i): return i / 9 == 4), "rayo horizontal: su fila")
	ok(b._effect_cells(CasualBoard.BOLT_V, 4, 4).size() == 9, "rayo vertical: su columna")
	ok(b._effect_cells(CasualBoard.BUBBLE, 4, 4).size() == 21, "burbuja: 21 casillas")
	ok(b._effect_cells(CasualBoard.BUBBLE, 0, 0).size() == 8, "burbuja en la esquina")
	# Tapping a bolt clears its row and refills.
	var moves0 := b.moves_left
	var res := b.tap(Vector2i(4, 4))
	ok(res.ok and b.moves_left == moves0 - 1, "tocar un especial gasta un movimiento")
	ok(res.steps.any(func(s): return s.t == "activate"), "paso de activación")
	_invariants(b, "tras tocar un rayo")
	# Combos.
	for pair in [[CasualBoard.BOLT_H, CasualBoard.BOLT_V, "rayo_rayo"], [CasualBoard.BUBBLE, CasualBoard.BOLT_H, "burbuja_rayo"],
			[CasualBoard.BUBBLE, CasualBoard.BUBBLE, "burbuja_burbuja"], [CasualBoard.DRONE, CasualBoard.DRONE, "dron_dron"],
			[CasualBoard.BOLT_V, CasualBoard.DRONE, "rayo_dron"], [CasualBoard.BUBBLE, CasualBoard.DRONE, "burbuja_dron"],
			[CasualBoard.PRISM, CasualBoard.PRISM, "prisma_prisma"], [CasualBoard.PRISM, CasualBoard.BOLT_H, "prisma_rayo"],
			[CasualBoard.PRISM, CasualBoard.BUBBLE, "prisma_burbuja"], [CasualBoard.PRISM, CasualBoard.DRONE, "prisma_dron"]]:
		var bc := board(full({}), [[4, 4, pair[0]], [5, 4, pair[1]]])
		ok(bc._combo_kind(CasualBoard.idx(4, 4), CasualBoard.idx(5, 4)) == pair[2], "combinación " + pair[2])
		var r := bc.swap(Vector2i(4, 4), Vector2i(5, 4))
		ok(r.ok, "la combinación %s es jugada" % pair[2])
		ok(r.steps.any(func(s): return s.t == "activate" and String(s.kind) == "combo_" + pair[2]), "se activa " + pair[2])
		_invariants(bc, "tras " + pair[2])
	var bp := board(full({}), [[4, 4, CasualBoard.PRISM]])
	var col: int = bp.colour[CasualBoard.idx(5, 4)]
	var before := bp._cells_where(func(i): return bp.key(i) == col).size()
	var rp := bp.swap(Vector2i(4, 4), Vector2i(5, 4))
	var cleared := 0
	for s in rp.steps:
		if s.t == "clear" and s.wave == 1:
			cleared += s.items.filter(func(it): return it.colour == col).size()
	ok(rp.ok and cleared >= before, "prisma + caramelo: todos los de su color")
	# Invalid swap.
	var bi := board(full({}))
	ok(not bi.swap(Vector2i(0, 0), Vector2i(1, 0)).ok and bi.moves_left == 20, "cambio sin línea: no vale ni gasta")


func _gravity() -> void:
	# Hole shape: cells under the hole get filled diagonally.
	var rows := full({})
	for r in [2, 3, 4]:
		var chars: Array = rows[r].split("")
		for c in [3, 4, 5]:
			chars[c] = "."
		rows[r] = "".join(chars)
	var b := board(rows)
	for c in [3, 4, 5]:
		b.kind[CasualBoard.idx(c, 5)] = CasualBoard.EMPTY
		b.uid[CasualBoard.idx(c, 5)] = 0
		b.colour[CasualBoard.idx(c, 5)] = -1
	b._settle()
	ok([3, 4, 5].all(func(c): return b.kind[CasualBoard.idx(c, 5)] != CasualBoard.EMPTY), "bajo el hueco se rellena en diagonal")
	_invariants(b, "gravedad con hueco", false)
	# A locked candy holds its column.
	var bl := board(full({3: "????A????"}))
	bl.kind[CasualBoard.idx(4, 6)] = CasualBoard.EMPTY
	bl.uid[CasualBoard.idx(4, 6)] = 0
	var lu: int = bl.uid[CasualBoard.idx(4, 3)]
	bl._settle()
	ok(bl.uid[CasualBoard.idx(4, 3)] == lu, "el caramelo con candado no cae")
	ok(bl.kind[CasualBoard.idx(4, 6)] != CasualBoard.EMPTY, "la casilla vacía bajo el candado se llena")
	# Kittens leave at the bottom.
	var bk := board(full({7: "????k????"}))
	bk._find_spawners_and_exits()
	bk.kittens = {"total": 1, "max": 1, "nacidos": 1, "llegados": 0, "sin_gatito": 0}
	bk.kind[CasualBoard.idx(4, 8)] = CasualBoard.EMPTY
	bk.uid[CasualBoard.idx(4, 8)] = 0
	bk._settle()
	ok(bk.kittens.llegados == 1, "el gatito llega abajo y se va")
	_invariants(bk, "tras salir un gatito")


func _blockers() -> void:
	var z := "?????????"
	# Glass with three layers next to lines loses one per wave at most.
	var b := board(full({}))
	var g := CasualBoard.idx(4, 4)
	b.kind[g] = CasualBoard.GLASS
	b.layers[g] = 3
	b.colour[g] = -1
	var hits := {CasualBoard.idx(3, 4): "linea", CasualBoard.idx(5, 4): "linea", CasualBoard.idx(4, 3): "linea"}
	b._apply_hits(hits, 1)
	ok(b.layers[g] == 2, "una capa por oleada aunque haya tres líneas al lado")
	# Lock: the hit takes the lock, the candy stays.
	var bl := board(full({4: "????A????"}))
	var li := CasualBoard.idx(4, 4)
	bl._apply_hits({li: "linea"}, 1)
	ok(bl.lock[li] == 0 and bl.kind[li] == CasualBoard.CANDY, "el golpe quita el candado y deja el caramelo")
	# Glitch grows only if none was destroyed.
	var bg := board(full({4: "????g????"}))
	bg._begin_move()
	bg._glitch_killed = false
	var n0 := bg._cells_where(func(i): return bg.kind[i] == CasualBoard.GLITCH).size()
	bg._end_move()
	ok(bg._cells_where(func(i): return bg.kind[i] == CasualBoard.GLITCH).size() == n0 + 1, "el glitch crece si no se rompe ninguno")
	var bg2 := board(full({4: "????g????"}))
	bg2._begin_move()
	bg2._glitch_killed = true
	bg2._end_move()
	ok(bg2._cells_where(func(i): return bg2.kind[i] == CasualBoard.GLITCH).size() == 1, "no crece si se rompió uno")
	# Virus to 0 loses.
	var bv := board(full({}))
	bv.virus[CasualBoard.idx(2, 2)] = 1
	bv._begin_move()
	bv._end_move()
	ok(bv.state == "perdido" and bv.lost_why == "virus", "un virus a 0 pierde el nivel")
	# Tiles.
	var bt := board(full({}))
	bt.tile[CasualBoard.idx(1, 1)] = 2
	bt._apply_hits({CasualBoard.idx(1, 1): "linea"}, 1)
	ok(bt.tile[CasualBoard.idx(1, 1)] == 1, "losa doble: una capa por golpe")
	# Win with moves left: final voltage turns them into bolts.
	var bw := board(full({}))
	bw.goals = [{"tipo": "puntos", "n": 1, "hecho": 0}]
	bw.score = 5
	bw.moves_left = 4
	bw._begin_move()
	bw._end_move()
	ok(bw.state == "ganado" and bw.steps.filter(func(s): return s.t == "final_bolt").size() == 4, "Voltaje final: un rayo por movimiento")
	ok(bw.score >= 5 + 4 * 300, "Voltaje final suma puntos")
	# Shuffle when there is no move.
	var rows := []
	for r in 9:
		rows.append("abcabcabc".substr(r % 3) + "abcabcabc".substr(0, r % 3))
	var bs := board(rows)
	bs.colours = 3
	if not bs.has_move():
		bs._begin_move()
		bs._end_move()
		ok(bs.has_move() and bs.find_groups().is_empty(), "sin jugadas: se baraja")


# Many bot moves on generated-like boards: the invariants always hold, and it is deterministic.
func _play_many() -> void:
	var t0 := Time.get_ticks_msec()
	var worst := 0
	var total_moves := 0
	for lvl in 12:
		var def := {"forma": ["cuadro9", "hueco", "corazon", "rombo", "columnas", "copa"][lvl % 6], "colores": 5 + lvl % 2, "movimientos": 40,
			"objetivos": [{"tipo": "puntos", "n": 99999999}],
			"cristal": [[1, 5, 2], [7, 5, 3]] if lvl % 3 == 0 else [], "glitch": [[4, 6]] if lvl % 4 == 1 else [],
			"losas": bottom_tiles() if lvl % 2 == 0 else [], "candados": [[2, 3], [6, 3]],
			"gatitos": {"total": 3, "max": 1} if lvl % 5 == 2 else {}}
		var b := CasualBoard.from_level(def, 1000 + lvl)
		_invariants(b, "al empezar el nivel de prueba %d" % lvl)
		var rng := RandomNumberGenerator.new()
		rng.seed = lvl
		while b.state == "jugando":
			var m := CasualBot.choose(b, rng)
			if m.is_empty():
				ok(false, "sin jugada y sin barajar (nivel %d)" % lvl)
				break
			var s := Time.get_ticks_usec()
			var r := CasualBot.play(b, m)
			worst = maxi(worst, Time.get_ticks_usec() - s)
			ok(r.ok, "el bot hace jugadas válidas")
			total_moves += 1
			_invariants(b, "nivel %d, jugada %d" % [lvl, total_moves])
			if fails > 20:
				return
	print("  %d jugadas del bot en %d ms; la peor, %.1f ms" % [total_moves, Time.get_ticks_msec() - t0, worst / 1000.0])
	# Determinism.
	var h := []
	for rep in 2:
		var b := CasualBoard.from_level({"forma": "cuadro9", "colores": 6, "movimientos": 15, "objetivos": [{"tipo": "puntos", "n": 99999999}]}, 42)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		while b.state == "jugando":
			CasualBot.play(b, CasualBot.choose(b, rng))
		h.append(b.state_hash())
	ok(h[0] == h[1], "mismo nivel, intento y jugadas: mismo resultado")


func bottom_tiles() -> Array:
	var out := []
	for c in 9:
		out.append([c, 8, 1 + c % 2])
	return out


func _save_load() -> void:
	var def := {"forma": "corazon", "colores": 6, "movimientos": 30, "objetivos": [{"tipo": "recoger", "color": 2, "n": 30}],
		"cristal": [[2, 4, 2]], "losas": [[1, 3, 1]], "virus": [[6, 1, 12]]}
	var a := CasualBoard.from_level(def, 99)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for n in 6:
		CasualBot.play(a, CasualBot.choose(a, rng))
	var b := CasualBoard.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	ok(b.state_hash() == a.state_hash(), "guardar y cargar: mismo tablero")
	var r1 := RandomNumberGenerator.new()
	r1.seed = 8
	var r2 := RandomNumberGenerator.new()
	r2.seed = 8
	for n in 6:
		if a.state != "jugando":
			break
		CasualBot.play(a, CasualBot.choose(a, r1))
		CasualBot.play(b, CasualBot.choose(b, r2))
	ok(b.state_hash() == a.state_hash(), "y sigue igual tras más jugadas")
	# A board saved before 0.17.11, its glass with uid 0: it loads with a uid for each piece.
	var old := CasualBoard.from_level({"forma": "cuadro9", "colores": 6, "movimientos": 20, "objetivos": [{"tipo": "romper", "n": 3}],
		"cristal": [[0, 8, 1], [1, 8, 1], [2, 8, 2]], "glitch": [[4, 4]]}, 7)
	var d: Dictionary = JSON.parse_string(JSON.stringify(old.to_dict()))
	for c in [72, 73, 74, 40]:
		d.uids[c] = 0
	_invariants(CasualBoard.from_dict(d), "al cargar un tablero antiguo", false)


func _invariants(b: CasualBoard, where: String, need_move := true) -> void:
	var seen := {}
	var empty := 0
	for i in 81:
		if b.mask[i] == 0:
			continue
		if b.kind[i] == CasualBoard.EMPTY:
			empty += 1
		else:
			# Every piece its own uid, glass and glitch too (0.17.11: they all had 0 and only one was drawn).
			if b.uid[i] == 0 or seen.has(b.uid[i]):
				ok(false, "uid repetido o nulo (%s) %s" % [CasualBoard.KIND_NAMES[b.kind[i]], where])
			seen[b.uid[i]] = true
	# An empty cell is fine only if gravity cannot fill it (under a lock or glass across a gap).
	if empty > 0:
		var copy := CasualBoard.from_dict(b.to_dict())
		var h0 := copy.state_hash()
		copy._settle()
		if copy.state_hash() == h0:
			empty = 0
	ok(empty == 0, "sin casillas vacías que se puedan llenar " + where)
	if empty > 0 and fails < 3:
		for r in 9:
			var line := ""
			for c in 9:
				var i := CasualBoard.idx(c, r)
				line += "." if b.mask[i] == 0 else ("_" if b.kind[i] == 0 else str(b.kind[i]))
			print("    ", line)
	if b.state == "jugando":
		ok(b.find_groups().is_empty(), "sin líneas hechas " + where)
		ok(not need_move or b.has_move(), "con jugada " + where)
	ok(b.moves_left >= 0, "movimientos no negativos " + where)
