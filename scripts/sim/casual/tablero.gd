class_name CasualBoard
extends RefCounted
# Ported from Notrunner d7c689923e2c9f364e5edbbffd9956fe47b55416.
# Dulce Voltaje's board (docs/versiones/DULCE_VOLTAJE.md §4–5): pure, deterministic, no screen. A move
# (swap, tap on a special, booster) is resolved whole, at once, and returns the list of steps the view
# plays back (§5.3). Its only randomness is its own generator, saved with it (§5.4).

const W := 9
const H := 9
const N := 81
enum { EMPTY, CANDY, BOLT_H, BOLT_V, BUBBLE, PRISM, DRONE, KITTEN, GLASS, GLITCH }
const KIND_NAMES := ["vacio", "caramelo", "rayo_h", "rayo_v", "burbuja", "prisma", "dron", "gatito", "cristal", "glitch"]
const MAX_WAVES := 60

var rng := RandomNumberGenerator.new()
var mask := PackedByteArray()
var kind := PackedByteArray()
var colour := PackedInt32Array()
var layers := PackedByteArray()
var lock := PackedByteArray()
var tile := PackedByteArray()
var virus := PackedByteArray()
var coin := PackedByteArray()
var uid := PackedInt32Array()
var next_uid := 1
var colours := 6
var moves_left := 0
var score := 0
var goals: Array = []
var kittens := {"total": 0, "max": 1, "nacidos": 0, "llegados": 0, "sin_gatito": 0}
var purse := 0
var state := "jugando"
var lost_why := ""
var level_stats := {"oleada_max": 0, "especiales": 0, "combos": [], "glitch": 0, "gatitos": 0, "caramelos": 0}
var spawner := PackedInt32Array()
var exits := PackedInt32Array()
var below := PackedInt32Array()     # the next playable cell down the column, across gaps (-1: none)

var steps: Array = []
var _glitch_killed := false
var _kitten_this_settle := false
var _specials_this_move := 0


# --- Building ------------------------------------------------------------------------------------

static func from_level(def: Dictionary, attempt_seed: int) -> CasualBoard:
	var b := CasualBoard.new()
	b._setup(def, attempt_seed)
	return b


func _setup(def: Dictionary, attempt_seed: int) -> void:
	rng.seed = attempt_seed
	for arr in [mask, kind, layers, lock, tile, virus, coin]:
		arr.resize(N)
		arr.fill(0)
	colour.resize(N)
	colour.fill(-1)
	uid.resize(N)
	uid.fill(0)
	var rows: Array = CasualData.shapes()[String(def.get("forma", "cuadro9"))].filas
	for r in H:
		for c in W:
			mask[idx(c, r)] = 1 if rows[r][c] == "#" else 0
	colours = int(def.get("colores", 6))
	moves_left = int(def.get("movimientos", 20))
	for g in def.get("cristal", []):
		var i := idx(int(g[0]), int(g[1]))
		if mask[i]:
			kind[i] = GLASS
			layers[i] = int(g[2]) if g.size() > 2 else 1
			_give_uid(i)
	for g in def.get("glitch", []):
		var i := idx(int(g[0]), int(g[1]))
		if mask[i]:
			kind[i] = GLITCH
			_give_uid(i)
	for g in def.get("losas", []):
		var i := idx(int(g[0]), int(g[1]))
		if mask[i]:
			tile[i] = int(g[2]) if g.size() > 2 else 1
	_find_spawners_and_exits()
	var k: Dictionary = def.get("gatitos", {})
	kittens = {"total": int(k.get("total", 0)), "max": int(k.get("max", 1)), "nacidos": 0, "llegados": 0, "sin_gatito": 0}
	if kittens.total <= 0:
		exits.fill(-1)
	# Preset colours, then the random fill.
	var preset: Array = def.get("preset", [])
	for r in mini(preset.size(), H):
		for c in W:
			var ch := String(preset[r])[c]
			var i := idx(c, r)
			if mask[i] and kind[i] == EMPTY and "abcdef".contains(ch):
				_put(i, CANDY, "abcdef".find(ch))
	_fill_random()
	for g in def.get("candados", []):
		var i := idx(int(g[0]), int(g[1]))
		if kind[i] == CANDY:
			lock[i] = 1
	for g in def.get("virus", []):
		var i := idx(int(g[0]), int(g[1]))
		if kind[i] == CANDY:
			virus[i] = int(g[2]) if g.size() > 2 else 9
	if kittens.total > 0:
		# The first kitten starts in the top row, on a plain candy.
		var tops := []
		for c in W:
			if spawner[c] >= 0 and kind[spawner[c]] == CANDY and lock[spawner[c]] == 0:
				tops.append(spawner[c])
		if not tops.is_empty():
			var i: int = tops[rng.randi_range(0, tops.size() - 1)]
			_put(i, KITTEN, -1)
			kittens.nacidos = 1
	# One or two prize candies.
	var plain := _cells_where(func(i): return kind[i] == CANDY and lock[i] == 0 and virus[i] == 0)
	for n in rng.randi_range(1, 2):
		if not plain.is_empty():
			coin[plain[rng.randi_range(0, plain.size() - 1)]] = 1
	for g in def.get("objetivos", []):
		var gl: Dictionary = g.duplicate()
		gl["hecho"] = 0
		if gl.tipo == "encender":
			gl.n = _tiles_left()
		elif gl.tipo == "romper":
			gl.n = _blocks_left()
		goals.append(gl)


func _find_spawners_and_exits() -> void:
	spawner.resize(W)
	exits.resize(W)
	below.resize(N)
	below.fill(-1)
	for c in W:
		var last := -1
		for r in range(H - 1, -1, -1):
			var i := idx(c, r)
			if mask[i]:
				below[i] = last
				last = i
	for c in W:
		spawner[c] = -1
		exits[c] = -1
		for r in H:
			if mask[idx(c, r)]:
				spawner[c] = idx(c, r)
				break
		for r in range(H - 1, -1, -1):
			if mask[idx(c, r)]:
				exits[c] = idx(c, r)
				break


# Random colours for every empty playable cell, without lines; then at least three moves.
func _fill_random() -> void:
	var free := _cells_where(func(i): return mask[i] and kind[i] == EMPTY)
	if free.is_empty():
		return
	for attempt in 50:
		for i in free:
			var options := []
			for col in colours:
				if not _would_match(i, col):
					options.append(col)
			if options.is_empty():
				options = range(colours)
			_put(i, CANDY, options[rng.randi_range(0, options.size() - 1)])
		if valid_swaps().size() >= 3:
			return
		for i in free:
			kind[i] = EMPTY
			colour[i] = -1
			uid[i] = 0
	_shuffle(false)


# Would colour `col` at i make a line with the two on its left or above, or a square up-left?
func _would_match(i: int, col: int) -> bool:
	var c := i % W
	var r := i / W
	if c >= 2 and key(i - 1) == col and key(i - 2) == col:
		return true
	if r >= 2 and key(i - W) == col and key(i - 2 * W) == col:
		return true
	if c >= 1 and r >= 1 and key(i - 1) == col and key(i - W) == col and key(i - W - 1) == col:
		return true
	return false


# --- Small helpers -------------------------------------------------------------------------------

static func idx(c: int, r: int) -> int:
	return r * W + c


static func cell(i: int) -> Vector2i:
	return Vector2i(i % W, i / W)


static func inb(c: int, r: int) -> bool:
	return c >= 0 and r >= 0 and c < W and r < H


static func is_special(k: int) -> bool:
	return k >= BOLT_H and k <= DRONE


func movable(i: int) -> bool:
	return mask[i] == 1 and kind[i] >= CANDY and kind[i] <= KITTEN and lock[i] == 0


func can_fall(i: int) -> bool:
	return movable(i)


# The colour a piece lines up with, or -1.
func key(i: int) -> int:
	var k := kind[i]
	if k == CANDY or k == BOLT_H or k == BOLT_V or k == BUBBLE or k == DRONE:
		return colour[i]
	return -1


func _put(i: int, k: int, col: int) -> void:
	kind[i] = k
	colour[i] = col
	uid[i] = next_uid
	next_uid += 1


func _cells_where(f: Callable) -> Array:
	var out := []
	for i in N:
		if mask[i] and f.call(i):
			out.append(i)
	return out


func _empty_playable(i: int) -> bool:
	return mask[i] == 1 and kind[i] == EMPTY


func _tiles_left() -> int:
	var n := 0
	for i in N:
		n += tile[i]
	return n


func _blocks_left() -> int:
	var n := 0
	for i in N:
		if kind[i] == GLASS:
			n += layers[i]
		elif kind[i] == GLITCH:
			n += 1
	return n


func _wave_points(base: int, wave: int) -> int:
	return base * mini(wave, 10)


# --- Lines and groups (§4.3) ----------------------------------------------------------------------

# Groups of same-coloured lines and squares: [{cells, colour, runs: [[cells], horizontal], square}].
func find_groups() -> Array:
	var parent := PackedInt32Array()
	parent.resize(N)
	for i in N:
		parent[i] = i
	var inset := PackedByteArray()
	inset.resize(N)
	var runs := []
	var squares := []
	for r in H:
		var c := 0
		while c < W:
			var k := key(idx(c, r))
			var e := c + 1
			while e < W and k >= 0 and key(idx(e, r)) == k:
				e += 1
			if k >= 0 and e - c >= 3:
				var cells := []
				for x in range(c, e):
					cells.append(idx(x, r))
				runs.append([cells, true])
			c = e
	for c in W:
		var r := 0
		while r < H:
			var k := key(idx(c, r))
			var e := r + 1
			while e < H and k >= 0 and key(idx(c, e)) == k:
				e += 1
			if k >= 0 and e - r >= 3:
				var cells := []
				for y in range(r, e):
					cells.append(idx(c, y))
				runs.append([cells, false])
			r = e
	for r in H - 1:
		for c in W - 1:
			var i := idx(c, r)
			var k := key(i)
			if k >= 0 and key(i + 1) == k and key(i + W) == k and key(i + W + 1) == k:
				squares.append([i, i + 1, i + W, i + W + 1])
	for run in runs:
		var cells: Array = run[0]
		for j in cells.size():
			inset[cells[j]] = 1
			if j > 0:
				_union(parent, cells[0], cells[j])
	for sq in squares:
		for j in 4:
			inset[sq[j]] = 1
			if j > 0:
				_union(parent, sq[0], sq[j])
	var by_root := {}
	for i in N:
		if inset[i]:
			var root := _find(parent, i)
			if not by_root.has(root):
				by_root[root] = {"cells": [], "colour": key(i), "runs": [], "square": false}
			by_root[root].cells.append(i)
	for run in runs:
		by_root[_find(parent, run[0][0])].runs.append(run)
	for sq in squares:
		by_root[_find(parent, sq[0])].square = true
	var out := by_root.values()
	out.sort_custom(func(a, b): return a.cells.min() < b.cells.min())
	return out


static func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


static func _union(parent: PackedInt32Array, a: int, b: int) -> void:
	var ra := _find(parent, a)
	var rb := _find(parent, b)
	if ra != rb:
		parent[maxi(ra, rb)] = mini(ra, rb)


# Which special a group makes, and where (§4.3). Returns [kind or EMPTY, origin or -1].
func _classify(g: Dictionary, swap_cells: Array, landed: Dictionary) -> Array:
	var max_run := 0
	var max_cells: Array = []
	var max_h := true
	var has_h := false
	var has_v := false
	for run in g.runs:
		if run[0].size() > max_run:
			max_run = run[0].size()
			max_cells = run[0]
			max_h = run[1]
		if run[1]:
			has_h = true
		else:
			has_v = true
	var sp := EMPTY
	if max_run >= 5:
		sp = PRISM
	elif has_h and has_v:
		sp = BUBBLE
	elif max_run == 4:
		sp = BOLT_V if max_h else BOLT_H
	elif g.square:
		sp = DRONE
	if sp == EMPTY:
		return [EMPTY, -1]
	var order := []
	for s in swap_cells:
		if s in g.cells:
			order.append(s)
	var fell: Array = g.cells.filter(func(i): return landed.has(i))
	fell.sort_custom(func(a, b): return a / W > b / W or (a / W == b / W and a % W < b % W))
	order.append_array(fell)
	if sp == BUBBLE:
		for run in g.runs:
			if run[1]:
				for other in g.runs:
					if not other[1]:
						for i in run[0]:
							if i in other[0]:
								order.append(i)
	if not max_cells.is_empty():
		order.append(max_cells[max_cells.size() / 2])
	var sq_cells: Array = g.cells.duplicate()
	sq_cells.sort()
	order.append_array(sq_cells)
	for i in order:
		if lock[i] == 0 and not is_special(kind[i]):
			return [sp, i]
	return [EMPTY, -1]


# --- Moves -----------------------------------------------------------------------------------------

# Does the piece at i form a line or a square where it stands?
func _local_match(i: int) -> bool:
	var k := key(i)
	if k < 0:
		return false
	var c := i % W
	var r := i / W
	var n := 1
	var x := c - 1
	while x >= 0 and key(idx(x, r)) == k:
		n += 1
		x -= 1
	x = c + 1
	while x < W and key(idx(x, r)) == k:
		n += 1
		x += 1
	if n >= 3:
		return true
	n = 1
	var y := r - 1
	while y >= 0 and key(idx(c, y)) == k:
		n += 1
		y -= 1
	y = r + 1
	while y < H and key(idx(c, y)) == k:
		n += 1
		y += 1
	if n >= 3:
		return true
	for d in [[0, 0], [-1, 0], [0, -1], [-1, -1]]:
		var cc: int = c + d[0]
		var rr: int = r + d[1]
		if cc >= 0 and rr >= 0 and cc < W - 1 and rr < H - 1:
			var a := idx(cc, rr)
			if key(a) == k and key(a + 1) == k and key(a + W) == k and key(a + W + 1) == k:
				return true
	return false


func _combo_kind(i: int, j: int) -> String:
	var a := kind[i]
	var b := kind[j]
	if is_special(a) and is_special(b):
		return _combo_name(a, b)
	if a == PRISM and (b == CANDY):
		return "prisma_caramelo"
	if b == PRISM and (a == CANDY):
		return "prisma_caramelo"
	return ""


static func _family(k: int) -> String:
	match k:
		BOLT_H, BOLT_V:
			return "rayo"
		BUBBLE:
			return "burbuja"
		PRISM:
			return "prisma"
		DRONE:
			return "dron"
	return "caramelo"


static func _combo_name(a: int, b: int) -> String:
	var fa := _family(a)
	var fb := _family(b)
	var order := ["prisma", "burbuja", "rayo", "dron"]
	if order.find(fa) > order.find(fb):
		var t := fa
		fa = fb
		fb = t
	return fa + "_" + fb


func _swap_cells(i: int, j: int) -> void:
	for arr in [kind, layers, lock, virus, coin]:
		var t: int = arr[i]
		arr[i] = arr[j]
		arr[j] = t
	var tc := colour[i]
	colour[i] = colour[j]
	colour[j] = tc
	var tu := uid[i]
	uid[i] = uid[j]
	uid[j] = tu


# Every valid swap: [{a, b, combo}] (a < b).
func valid_swaps() -> Array:
	var out := []
	for i in N:
		if not movable(i):
			continue
		var c := i % W
		for j in ([i + 1] if c < W - 1 else []) + ([i + W] if i + W < N else []):
			if not movable(j):
				continue
			var combo := _combo_kind(i, j)
			if combo != "":
				out.append({"a": i, "b": j, "combo": combo})
				continue
			_swap_cells(i, j)
			var m := _local_match(i) or _local_match(j)
			_swap_cells(i, j)
			if m:
				out.append({"a": i, "b": j, "combo": ""})
	return out


func tappable() -> Array:
	return _cells_where(func(i): return is_special(kind[i]) and lock[i] == 0)


func has_move() -> bool:
	return not tappable().is_empty() or not valid_swaps().is_empty()


# The player swipes the piece at `a` onto `b`.
func swap(a: Vector2i, b: Vector2i) -> Dictionary:
	if state != "jugando" or not inb(a.x, a.y) or not inb(b.x, b.y) or absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return {"ok": false}
	var i := idx(a.x, a.y)
	var j := idx(b.x, b.y)
	if not movable(i) or not movable(j):
		return {"ok": false}
	var combo := _combo_kind(i, j)
	_swap_cells(i, j)
	if combo == "" and not (_local_match(i) or _local_match(j)):
		_swap_cells(i, j)
		return {"ok": false}
	_begin_move()
	moves_left -= 1
	steps.append({"t": "swap", "a": a, "b": b, "ua": uid[j], "ub": uid[i]})
	var queue := []
	if combo != "":
		queue.append({"combo": combo, "at": j, "other": i})
	_resolve([j, i], queue, [])
	_end_move()
	return {"ok": true, "steps": steps}


# A tap on a special fires it where it stands (one move).
func tap(c: Vector2i) -> Dictionary:
	if state != "jugando" or not inb(c.x, c.y):
		return {"ok": false}
	var i := idx(c.x, c.y)
	if not is_special(kind[i]) or lock[i] == 1:
		return {"ok": false}
	_begin_move()
	moves_left -= 1
	_resolve([], [{"at": i}], [])
	_end_move()
	return {"ok": true, "steps": steps}


# Boosters (§7.4): no move spent.
func use_booster(id: String, a: Vector2i, b := Vector2i(-1, -1)) -> Dictionary:
	if state != "jugando":
		return {"ok": false}
	match id:
		"martillo":
			if not inb(a.x, a.y) or mask[idx(a.x, a.y)] == 0 or kind[idx(a.x, a.y)] == EMPTY or kind[idx(a.x, a.y)] == KITTEN:
				return {"ok": false}
			_begin_move()
			var i := idx(a.x, a.y)
			if is_special(kind[i]) and lock[i] == 0:
				_resolve([], [{"at": i}], [])
			else:
				_resolve([], [], [i])
		"guante":
			if not inb(a.x, a.y) or not inb(b.x, b.y) or absi(a.x - b.x) + absi(a.y - b.y) != 1:
				return {"ok": false}
			var i := idx(a.x, a.y)
			var j := idx(b.x, b.y)
			if not movable(i) or not movable(j):
				return {"ok": false}
			_begin_move()
			var combo := _combo_kind(i, j)
			_swap_cells(i, j)
			steps.append({"t": "swap", "a": a, "b": b, "ua": uid[j], "ub": uid[i]})
			_resolve([j, i], [{"combo": combo, "at": j, "other": i}] if combo != "" else [], [])
		"remezcla":
			_begin_move()
			_shuffle(true)
		"pila":
			_begin_move()
			moves_left += 5
		_:
			return {"ok": false}
	_end_move(false)
	return {"ok": true, "steps": steps}


func add_moves(n: int) -> void:
	moves_left += n
	if state == "perdido" and lost_why == "movimientos":
		state = "jugando"
		lost_why = ""


func _begin_move() -> void:
	steps = []
	_glitch_killed = false
	_specials_this_move = 0


# --- Resolving (§4.4) -------------------------------------------------------------------------------

func _resolve(swap_cells: Array, queue: Array, forced_hits: Array) -> void:
	var landed := {}
	var wave := 0
	while true:
		wave += 1
		var groups := find_groups()
		if groups.is_empty() and queue.is_empty() and forced_hits.is_empty():
			break
		if wave > MAX_WAVES:
			break
		level_stats.oleada_max = maxi(level_stats.oleada_max, wave)
		var hits := {}            # cell → "linea" | "especial" | "potenciador"
		var origins := {}
		var creations := []
		for i in forced_hits:
			hits[i] = "potenciador"
		forced_hits = []
		for g in groups:
			var cls := _classify(g, swap_cells if wave == 1 else [], landed)
			var origin: int = cls[1]
			if origin >= 0:
				origins[origin] = true
				creations.append({"cell": origin, "kind": cls[0], "colour": g.colour, "cells": g.cells.duplicate()})
			for i in g.cells:
				if i != origin:
					hits[i] = "linea"
					if is_special(kind[i]) and lock[i] == 0:
						queue.append({"at": i})
		# Activations: each special once per wave; what they hit can fire others.
		var fired := {}
		while not queue.is_empty():
			var e: Dictionary = queue.pop_front()
			var area := _activate(e, fired, hits, origins)
			for i in area:
				if origins.has(i):
					continue
				if not hits.has(i):
					hits[i] = "especial"
				if is_special(kind[i]) and lock[i] == 0 and not fired.has(i):
					queue.append({"at": i})
		# Merges: the group slides into its origin (shown before the clear).
		for cr in creations:
			var uids := []
			for i in cr.cells:
				if i != cr.cell and uid[i] != 0:
					uids.append(uid[i])
			steps.append({"t": "merge", "into": cell(cr.cell), "uids": uids, "special": KIND_NAMES[cr.kind], "colour": cr.colour})
		_apply_hits(hits, wave)
		for cr in creations:
			var i: int = cr.cell
			_count_removed(i)
			_tile_hit(i, {})
			var old := uid[i]
			_put(i, cr.kind, cr.colour)
			coin[i] = 0
			virus[i] = 0
			steps.append({"t": "special_new", "c": cell(i), "uid": uid[i], "old": old, "kind": KIND_NAMES[cr.kind], "colour": cr.colour})
			score += CasualData.points({BOLT_H: "crea_rayo", BOLT_V: "crea_rayo", DRONE: "crea_dron", BUBBLE: "crea_burbuja", PRISM: "crea_prisma"}[cr.kind])
			level_stats.especiales += 1
			_specials_this_move += 1
		steps.append({"t": "score", "total": score, "wave": wave})
		landed = _settle()
		swap_cells = []
	steps.append({"t": "goals", "progress": goal_progress()})


# The cells a special hits. e: {at} (the special standing there) or {combo, at, other}.
func _activate(e: Dictionary, fired: Dictionary, hits: Dictionary, origins: Dictionary) -> Array:
	var at: int = e.at
	var c := at % W
	var r := at / W
	var area := []
	if e.has("combo") and String(e.combo) != "":
		var combo: String = e.combo
		var other: int = e.other
		fired[at] = true
		fired[other] = true
		area.append_array([at, other])
		level_stats.combos.append(combo)
		match combo:
			"rayo_rayo":
				area.append_array(_row(r) + _col(c))
			"burbuja_rayo":
				for d in [-1, 0, 1]:
					if inb(0, r + d):
						area.append_array(_row(r + d))
					if inb(c + d, 0):
						area.append_array(_col(c + d))
			"burbuja_burbuja":
				area.append_array(_square(c, r, 3, false))
			"dron_dron":
				area.append_array(_plus(c, r))
				var taken := hits.duplicate()
				for n in 3:
					var t := _drone_target(taken)
					if t >= 0:
						taken[t] = true
						area.append(t)
						steps.append({"t": "drone_fly", "from": cell(at), "to": cell(t)})
			"rayo_dron", "burbuja_dron":
				area.append_array(_plus(c, r))
				var t := _drone_target(hits)
				if t >= 0:
					steps.append({"t": "drone_fly", "from": cell(at), "to": cell(t)})
					var carried := kind[other] if _family(kind[other]) != "dron" else kind[at]
					area.append_array(_effect_cells(carried, t % W, t / W))
			"prisma_prisma":
				area.append_array(_cells_where(func(i): return mask[i] == 1))
			"prisma_caramelo":
				var col := colour[other] if kind[other] == CANDY else colour[at]
				area.append_array(_cells_where(func(i): return key(i) == col))
			"prisma_rayo", "prisma_burbuja", "prisma_dron":
				var sp_cell := other if kind[other] != PRISM else at
				var col := colour[sp_cell]
				var to_kind := kind[sp_cell]
				var targets := _cells_where(func(i): return kind[i] == CANDY and colour[i] == col and lock[i] == 0)
				var n := 0
				for i in targets:
					if to_kind == BOLT_H or to_kind == BOLT_V:
						kind[i] = BOLT_H if rng.randi_range(0, 1) == 0 else BOLT_V
					else:
						kind[i] = to_kind
					steps.append({"t": "convert", "c": cell(i), "uid": uid[i], "kind": KIND_NAMES[kind[i]]})
					n += 1
				area.append_array(targets)
		steps.append({"t": "activate", "kind": "combo_" + combo, "at": cell(at), "cells": area.map(func(i): return cell(i))})
		return area
	var k := kind[at]
	fired[at] = true
	area.append(at)
	match k:
		PRISM:
			var col := _most_common_colour()
			area.append_array(_cells_where(func(i): return key(i) == col))
		DRONE:
			area.append_array(_plus(c, r))
			var taken := hits.duplicate()
			for i in area:
				taken[i] = true
			var t := _drone_target(taken)
			if t >= 0:
				area.append(t)
				steps.append({"t": "drone_fly", "from": cell(at), "to": cell(t)})
		_:
			area.append_array(_effect_cells(k, c, r))
	steps.append({"t": "activate", "kind": KIND_NAMES[k], "at": cell(at), "colour": colour[at], "cells": area.map(func(i): return cell(i))})
	return area


func _effect_cells(k: int, c: int, r: int) -> Array:
	match k:
		BOLT_H:
			return _row(r)
		BOLT_V:
			return _col(c)
		BUBBLE:
			return _square(c, r, 2, true)
		DRONE:
			return _plus(c, r)
		PRISM:
			var col := _most_common_colour()
			return _cells_where(func(i): return key(i) == col)
	return [idx(c, r)]


func _row(r: int) -> Array:
	var out := []
	for c in W:
		if mask[idx(c, r)]:
			out.append(idx(c, r))
	return out


func _col(c: int) -> Array:
	var out := []
	for r in H:
		if mask[idx(c, r)]:
			out.append(idx(c, r))
	return out


func _square(c: int, r: int, rad: int, no_corners: bool) -> Array:
	var out := []
	for dr in range(-rad, rad + 1):
		for dc in range(-rad, rad + 1):
			if no_corners and absi(dr) == rad and absi(dc) == rad:
				continue
			if inb(c + dc, r + dr) and mask[idx(c + dc, r + dr)]:
				out.append(idx(c + dc, r + dr))
	return out


func _plus(c: int, r: int) -> Array:
	var out := []
	for d in [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]:
		if inb(c + d[0], r + d[1]) and mask[idx(c + d[0], r + d[1])]:
			out.append(idx(c + d[0], r + d[1]))
	return out


func _most_common_colour() -> int:
	var counts := []
	counts.resize(colours)
	counts.fill(0)
	for i in N:
		if kind[i] == CANDY and colour[i] >= 0 and colour[i] < colours:
			counts[colour[i]] += 1
	var best := 0
	for col in colours:
		if counts[col] > counts[best]:
			best = col
	return best


# Where a drone flies (§4.6), never to a cell in `taken`.
func _drone_target(taken: Dictionary) -> int:
	var tiers := [[], [], [], [], [], []]
	var wanted := {}
	for g in goals:
		if g.tipo == "recoger" and g.hecho < g.n:
			wanted[int(g.color)] = true
	for i in N:
		if not mask[i] or taken.has(i):
			continue
		var k := kind[i]
		if tile[i] > 0 and k >= CANDY and k <= DRONE:
			tiers[0].append(i)
		elif k == GLASS or k == GLITCH:
			tiers[1].append(i)
		elif virus[i] > 0:
			tiers[2].append(i)
		elif k == CANDY and wanted.has(colour[i]):
			tiers[3].append(i)
		elif i >= W and kind[i - W] == KITTEN and k >= CANDY and k <= DRONE:
			tiers[4].append(i)
		elif k == CANDY:
			tiers[5].append(i)
	for t in tiers:
		if not t.is_empty():
			if t == tiers[1]:
				var most := 0
				for i in t:
					most = maxi(most, layers[i] if kind[i] == GLASS else 1)
				t = t.filter(func(i): return (layers[i] if kind[i] == GLASS else 1) == most)
			return t[rng.randi_range(0, t.size() - 1)]
	return -1


# --- Hits (§4.5) -----------------------------------------------------------------------------------

func _apply_hits(hits: Dictionary, wave: int) -> void:
	var cleared := []
	var by_line := []
	var tiles_done := {}
	var damaged := {}
	var keys := hits.keys()
	keys.sort()
	for i in keys:
		var why: String = hits[i]
		if _hit(i, why, wave, cleared, tiles_done):
			if why == "linea":
				by_line.append(i)
		damaged[i] = true
	for i in by_line:
		var c: int = i % W
		var r: int = i / W
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			if not inb(c + d[0], r + d[1]):
				continue
			var j := idx(c + d[0], r + d[1])
			if (kind[j] == GLASS or kind[j] == GLITCH) and not damaged.has(j):
				damaged[j] = true
				_hit(j, "vecino", wave, cleared, tiles_done)
	if not cleared.is_empty():
		steps.append({"t": "clear", "wave": wave, "items": cleared})


# One hit on cell i. Returns true if a piece was removed (for the neighbours' damage).
func _hit(i: int, why: String, wave: int, cleared: Array, tiles_done: Dictionary) -> bool:
	var k := kind[i]
	if k == EMPTY or k == KITTEN or mask[i] == 0:
		return false
	if lock[i] == 1:
		lock[i] = 0
		score += CasualData.points("capa")
		steps.append({"t": "hit", "c": cell(i), "what": "candado", "left": 0})
		return false
	if k == GLASS:
		layers[i] -= 1
		score += CasualData.points("capa")
		steps.append({"t": "hit", "c": cell(i), "what": "cristal", "left": layers[i], "uid": uid[i]})
		if layers[i] == 0:
			kind[i] = EMPTY
			uid[i] = 0
			_tile_hit(i, tiles_done)
		return false
	if k == GLITCH:
		kind[i] = EMPTY
		uid[i] = 0
		_glitch_killed = true
		level_stats.glitch += 1
		score += CasualData.points("capa")
		steps.append({"t": "hit", "c": cell(i), "what": "glitch", "left": 0})
		_tile_hit(i, tiles_done)
		return false
	var pts := _wave_points(CasualData.points("linea") if why == "linea" else CasualData.points("especial"), wave)
	score += pts
	_count_removed(i)
	if virus[i] > 0:
		score += CasualData.points("virus")
		virus[i] = 0
	var had_coin := coin[i] == 1
	if had_coin:
		purse += 1
		coin[i] = 0
	cleared.append({"c": cell(i), "uid": uid[i], "colour": colour[i], "by": why, "coin": had_coin, "points": pts})
	_tile_hit(i, tiles_done)
	kind[i] = EMPTY
	colour[i] = -1
	uid[i] = 0
	return true


func _count_removed(i: int) -> void:
	level_stats.caramelos += 1
	for g in goals:
		if g.tipo == "recoger" and int(g.color) == colour[i]:
			g.hecho = mini(g.hecho + 1, g.n)


func _tile_hit(i: int, done: Dictionary) -> void:
	if tile[i] > 0 and not done.has(i):
		done[i] = true
		tile[i] -= 1
		score += CasualData.points("losa")
		steps.append({"t": "hit", "c": cell(i), "what": "losa", "left": tile[i]})


# --- Falling (§4.7) ----------------------------------------------------------------------------------

# Returns the cells where a piece landed (for the origin of the next wave's specials).
func _settle() -> Dictionary:
	var paths := {}
	var spawns := []
	var exits_done := []
	var landed := {}
	_kitten_this_settle = false
	for guard in 400:
		var moved := false
		for r in range(H - 2, -1, -1):
			for c in W:
				var i := idx(c, r)
				var j := below[i]
				# Pieces fall through gaps in their column (outside cells inside the board).
				if j >= 0 and can_fall(i) and _empty_playable(j):
					_move(i, j, paths, landed)
					moved = true
		for c in W:
			var s := spawner[c]
			if s >= 0 and kind[s] == EMPTY:
				_spawn(s, paths, spawns, landed)
				moved = true
		if not moved:
			for r in range(H - 2, -1, -1):
				for c in W:
					var i := idx(c, r)
					if not can_fall(i) or _empty_playable(i + W):
						continue
					for dc in [-1, 1]:
						if inb(c + dc, r + 1):
							var j := idx(c + dc, r + 1)
							if _empty_playable(j) and _starved(c + dc, r + 1):
								_move(i, j, paths, landed)
								moved = true
								break
					if moved:
						break
				if moved:
					break
		for c in W:
			var e := exits[c]
			if e >= 0 and kind[e] == KITTEN:
				exits_done.append({"uid": uid[e], "c": cell(e)})
				kind[e] = EMPTY
				uid[e] = 0
				kittens.llegados += 1
				level_stats.gatitos += 1
				score += CasualData.points("gatito")
				for g in goals:
					if g.tipo == "gatitos":
						g.hecho = mini(kittens.llegados, g.n)
				moved = true
		if not moved:
			break
	var moves := []
	for u in paths:
		if not spawns.any(func(s): return s.uid == u):
			moves.append({"uid": u, "path": paths[u]})
	for s in spawns:
		s["path"] = paths[s.uid]
	if not moves.is_empty() or not spawns.is_empty():
		steps.append({"t": "fall", "moves": moves, "spawns": spawns})
	for e in exits_done:
		steps.append({"t": "exit", "uid": e.uid, "c": e.c})
	return landed


func _move(i: int, j: int, paths: Dictionary, landed: Dictionary) -> void:
	var u := uid[i]
	if not paths.has(u):
		paths[u] = [cell(i)]
	paths[u].append(cell(j))
	_swap_cells(i, j)
	landed.erase(i)
	landed[j] = true


func _spawn(s: int, paths: Dictionary, spawns: Array, landed: Dictionary) -> void:
	var on_board := 0
	for i in N:
		if kind[i] == KITTEN:
			on_board += 1
	var k := CANDY
	var col := rng.randi_range(0, colours - 1)
	if kittens.total > 0 and not _kitten_this_settle and on_board < int(kittens.max) and kittens.nacidos < kittens.total \
			and (rng.randf() < 0.25 or (on_board == 0 and kittens.sin_gatito >= 3)):
		k = KITTEN
		col = -1
		kittens.nacidos += 1
		_kitten_this_settle = true
	_put(s, k, col)
	coin[s] = 1 if k == CANDY and rng.randi_range(1, 45) == 1 else 0
	var at := cell(s)
	paths[uid[s]] = [at - Vector2i(0, 1), at]
	spawns.append({"uid": uid[s], "col": at.x, "kind": KIND_NAMES[k], "colour": col, "coin": coin[s] == 1})
	landed[s] = true


# An empty cell nothing would ever fill straight down (§4.7).
func _starved(c: int, r: int) -> bool:
	for rr in range(r - 1, -1, -1):
		var j := idx(c, rr)
		if mask[j] == 0:
			continue
		var k := kind[j]
		if k == GLASS or k == GLITCH or (lock[j] == 1 and k != EMPTY):
			return true
		if can_fall(j):
			return false
		if j == spawner[c]:
			return false
	return true


# --- End of a move (§4.8–4.9) --------------------------------------------------------------------------

func _end_move(spent := true) -> void:
	_update_goals()
	if _specials_this_move >= 4:
		level_stats["fiesta"] = true
	if goals_done():
		state = "ganado"
		_final_voltage()
		steps.append({"t": "win"})
		return
	if spent:
		var glitches := _cells_where(func(i): return kind[i] == GLITCH)
		if not glitches.is_empty() and not _glitch_killed:
			_spread_glitch(glitches)
		var ticks := []
		var dead := false
		for i in N:
			if virus[i] > 0:
				virus[i] -= 1
				ticks.append([cell(i), virus[i]])
				if virus[i] == 0:
					dead = true
		if not ticks.is_empty():
			steps.append({"t": "virus_tick", "cells": ticks})
		var on_board := 0
		for i in N:
			if kind[i] == KITTEN:
				on_board += 1
		kittens.sin_gatito = 0 if on_board > 0 else kittens.sin_gatito + 1
		if dead:
			state = "perdido"
			lost_why = "virus"
			steps.append({"t": "lose", "why": lost_why})
			return
	_update_goals()
	if moves_left <= 0:
		state = "perdido"
		lost_why = "movimientos"
		steps.append({"t": "lose", "why": lost_why})
		return
	if not has_move():
		_shuffle(true)


func _spread_glitch(glitches: Array) -> void:
	var sources := []
	for g in glitches:
		var c: int = g % W
		var r: int = g / W
		var near := []
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			if inb(c + d[0], r + d[1]):
				var j := idx(c + d[0], r + d[1])
				if kind[j] == CANDY and lock[j] == 0 and virus[j] == 0:
					near.append(j)
		if not near.is_empty():
			sources.append([g, near])
	if sources.is_empty():
		return
	var s: Array = sources[rng.randi_range(0, sources.size() - 1)]
	var to: int = s[1][rng.randi_range(0, s[1].size() - 1)]
	var old := uid[to]
	_count_removed_none()
	kind[to] = GLITCH
	colour[to] = -1
	coin[to] = 0
	uid[to] = next_uid
	next_uid += 1
	steps.append({"t": "glitch_spread", "from": cell(s[0]), "to": cell(to), "uid": old, "new": uid[to]})


func _count_removed_none() -> void:
	pass


func _update_goals() -> void:
	for g in goals:
		match String(g.tipo):
			"encender":
				g.hecho = g.n - _tiles_left()
			"romper":
				g.n = maxi(g.n, _blocks_left() + g.hecho)
				g.hecho = g.n - _blocks_left()
			"puntos":
				g.hecho = mini(score, g.n)


func goal_progress() -> Array:
	_update_goals()
	return goals.map(func(g): return int(g.hecho))


func goals_done() -> bool:
	if goals.is_empty():
		return false
	for g in goals:
		match String(g.tipo):
			"encender":
				if _tiles_left() > 0:
					return false
			"romper":
				if _blocks_left() > 0:
					return false
			"puntos":
				if score < int(g.n):
					return false
			_:
				if int(g.hecho) < int(g.n):
					return false
	return true


func _final_voltage() -> void:
	var left := moves_left
	moves_left = 0
	for n in left:
		var plain := _cells_where(func(i): return kind[i] == CANDY and lock[i] == 0)
		if plain.is_empty():
			break
		var i: int = plain[rng.randi_range(0, plain.size() - 1)]
		kind[i] = BOLT_H if n % 2 == 0 else BOLT_V
		score += CasualData.points("voltaje")
		steps.append({"t": "final_bolt", "c": cell(i), "uid": uid[i], "kind": KIND_NAMES[kind[i]]})
	for loop in 30:
		var specials := tappable()
		if specials.is_empty() and find_groups().is_empty():
			break
		var queue := []
		for i in specials:
			queue.append({"at": i})
		_resolve([], queue, [])


# Shuffle (§4.8): plain candies trade places until there are no lines and at least one move.
func _shuffle(emit: bool) -> void:
	var cells := _cells_where(func(i): return kind[i] == CANDY and lock[i] == 0)
	var pieces := cells.map(func(i): return [uid[i], colour[i], coin[i], virus[i]])
	var ok := false
	for attempt in 100:
		_shuffle_array(pieces)
		for n in cells.size():
			var i: int = cells[n]
			uid[i] = pieces[n][0]
			colour[i] = pieces[n][1]
			coin[i] = pieces[n][2]
			virus[i] = pieces[n][3]
		if find_groups().is_empty() and has_move():
			ok = true
			break
	if not ok:
		for attempt in 100:
			for i in cells:
				colour[i] = -1
			for i in cells:
				var options := []
				for col in colours:
					if not _would_match_any(i, col):
						options.append(col)
				colour[i] = options[rng.randi_range(0, options.size() - 1)] if not options.is_empty() else rng.randi_range(0, colours - 1)
			if find_groups().is_empty() and has_move():
				break
	if emit:
		var moves := []
		for n in cells.size():
			var i: int = cells[n]
			moves.append({"uid": uid[i], "to": cell(i)})
		steps.append({"t": "shuffle", "moves": moves})


func _would_match_any(i: int, col: int) -> bool:
	var old := colour[i]
	colour[i] = col
	var m := _local_match(i)
	colour[i] = old
	return m


func _shuffle_array(a: Array) -> void:
	for n in range(a.size() - 1, 0, -1):
		var m := rng.randi_range(0, n)
		var t = a[n]
		a[n] = a[m]
		a[m] = t


# --- Saving (§5.6) ---------------------------------------------------------------------------------------

static func _s(a: PackedByteArray) -> String:
	var out := ""
	for v in a:
		out += String.num_int64(v, 36)
	return out


static func _b(s: String) -> PackedByteArray:
	var out := PackedByteArray()
	for ch in s:
		out.append(("0123456789abcdefghijklmnopqrstuvwxyz").find(ch))
	return out


func to_dict() -> Dictionary:
	return {"rng": [str(rng.seed), str(rng.state)], "uid": next_uid, "colores": colours, "mov": moves_left, "puntos": score,
		"estado": state, "motivo": lost_why, "mask": _s(mask), "kind": _s(kind), "colour": Array(colour), "layers": _s(layers),
		"lock": _s(lock), "tile": _s(tile), "virus": _s(virus), "coin": _s(coin), "uids": Array(uid), "objetivos": goals.duplicate(true),
		"gatitos": kittens.duplicate(), "bolsa": purse, "stats": level_stats.duplicate(true)}


static func from_dict(d: Dictionary) -> CasualBoard:
	var b := CasualBoard.new()
	b.rng.seed = int(String(d.rng[0]))
	b.rng.state = int(String(d.rng[1]))
	b.next_uid = int(d.uid)
	b.colours = int(d.colores)
	b.moves_left = int(d.mov)
	b.score = int(d.puntos)
	b.state = String(d.estado)
	b.lost_why = String(d.get("motivo", ""))
	b.mask = _b(d.mask)
	b.kind = _b(d.kind)
	b.layers = _b(d.layers)
	b.lock = _b(d.lock)
	b.tile = _b(d.tile)
	b.virus = _b(d.virus)
	b.coin = _b(d.coin)
	b.colour = PackedInt32Array(d.colour.map(func(v): return int(v)))
	b.uid = PackedInt32Array(d.uids.map(func(v): return int(v)))
	b.goals = d.objetivos.duplicate(true)
	for g in b.goals:
		for k in ["n", "hecho", "color"]:
			if g.has(k):
				g[k] = int(g[k])
	b.kittens = {}
	for k in d.gatitos:
		b.kittens[k] = int(d.gatitos[k])
	b.purse = int(d.get("bolsa", 0))
	b.level_stats = d.get("stats", {}).duplicate(true)
	b._find_spawners_and_exits()
	if int(b.kittens.get("total", 0)) <= 0:
		b.exits.fill(-1)
	b._repair_uids()
	return b


# Every piece its own uid: glass and glitch were all born with uid 0, so the view kept one of them and
# the others vanished from the board (usuario, 21-11-2026: «Lo mismo creo que pasa con los cristales […]
# No se ven!»). Boards saved before 0.17.11 get theirs here.
func _give_uid(i: int) -> void:
	uid[i] = next_uid
	next_uid += 1


func _repair_uids() -> void:
	var seen := {}
	for i in N:
		if mask[i] == 0 or kind[i] == EMPTY:
			continue
		if uid[i] == 0 or seen.has(uid[i]):
			_give_uid(i)
		seen[uid[i]] = true


func state_hash() -> int:
	return [mask, kind, colour, layers, lock, tile, virus, coin, uid, moves_left, score, state, rng.state].hash()
