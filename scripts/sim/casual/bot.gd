class_name CasualBot
extends RefCounted
# Ported from Notrunner d7c689923e2c9f364e5edbbffd9956fe47b55416.
# A greedy player for Dulce Voltaje (docs/versiones/DULCE_VOLTAJE.md §6.9): local value of each move,
# no cascade simulation (cheap). Used for hints, --m3-bot, calibration and tests.

const SPECIAL_VALUE := {CasualBoard.PRISM: 600, CasualBoard.BUBBLE: 400, CasualBoard.BOLT_H: 300, CasualBoard.BOLT_V: 300, CasualBoard.DRONE: 250}


# {"swap": [a, b]} or {"tap": c} (Vector2i), or {} if there is nothing to do.
static func choose(b: CasualBoard, rng: RandomNumberGenerator) -> Dictionary:
	var best := {}
	var best_v := -INF  # A legal tap can have a negative score.
	for m in b.valid_swaps():
		var v := _value_swap(b, m) + rng.randf() * 5.0
		if v > best_v:
			best_v = v
			best = {"swap": [CasualBoard.cell(m.a), CasualBoard.cell(m.b)]}
	for i in b.tappable():
		var v := _value_tap(b, i) + rng.randf() * 5.0
		if v > best_v:
			best_v = v
			best = {"tap": CasualBoard.cell(i)}
	return best


static func play(b: CasualBoard, m: Dictionary) -> Dictionary:
	if m.has("swap"):
		return b.swap(m.swap[0], m.swap[1])
	if m.has("tap"):
		return b.tap(m.tap)
	return {"ok": false}


static func _value_swap(b: CasualBoard, m: Dictionary) -> float:
	if m.combo != "":
		return 900.0 + (600.0 if String(m.combo).begins_with("prisma") else 0.0)
	var i: int = m.a
	var j: int = m.b
	b._swap_cells(i, j)
	var v := 0.0
	for c in [i, j]:
		var line := _line_cells(b, c)
		if line.is_empty():
			continue
		v += 10.0 * line.size() + 2.0 * (c / CasualBoard.W)
		v += _goal_value(b, line)
		var h := 0
		var vv := 0
		for x in line:
			if x / CasualBoard.W == c / CasualBoard.W:
				h += 1
			if x % CasualBoard.W == c % CasualBoard.W:
				vv += 1
		if h >= 5 or vv >= 5:
			v += 600
		elif h >= 3 and vv >= 3:
			v += 400
		elif h == 4 or vv == 4:
			v += 300
	b._swap_cells(i, j)
	return v


static func _value_tap(b: CasualBoard, i: int) -> float:
	var area := b._effect_cells(b.kind[i], i % CasualBoard.W, i / CasualBoard.W)
	return 20.0 * area.size() + _goal_value(b, area) * 0.6 - 150.0


# The cells of the lines through c (after a hypothetical swap).
static func _line_cells(b: CasualBoard, c: int) -> Array:
	var k := b.key(c)
	if k < 0:
		return []
	var out := []
	var col := c % CasualBoard.W
	var row := c / CasualBoard.W
	var hor := [c]
	var x := col - 1
	while x >= 0 and b.key(CasualBoard.idx(x, row)) == k:
		hor.append(CasualBoard.idx(x, row))
		x -= 1
	x = col + 1
	while x < CasualBoard.W and b.key(CasualBoard.idx(x, row)) == k:
		hor.append(CasualBoard.idx(x, row))
		x += 1
	var ver := [c]
	var y := row - 1
	while y >= 0 and b.key(CasualBoard.idx(col, y)) == k:
		ver.append(CasualBoard.idx(col, y))
		y -= 1
	y = row + 1
	while y < CasualBoard.H and b.key(CasualBoard.idx(col, y)) == k:
		ver.append(CasualBoard.idx(col, y))
		y += 1
	if hor.size() >= 3:
		out.append_array(hor)
	if ver.size() >= 3:
		for v in ver:
			if not v in out:
				out.append(v)
	if out.is_empty() and b._local_match(c):
		out = [c]
	return out


static func _goal_value(b: CasualBoard, cells: Array) -> float:
	var v := 0.0
	for g in b.goals:
		if int(g.hecho) >= int(g.n) and g.tipo != "romper" and g.tipo != "encender":
			continue
		for c in cells:
			match String(g.tipo):
				"recoger":
					if b.colour[c] == int(g.color):
						v += 50
				"encender":
					v += 60 * b.tile[c]
				"romper":
					var col: int = c % CasualBoard.W
					var row: int = c / CasualBoard.W
					for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
						if CasualBoard.inb(col + d[0], row + d[1]):
							var j := CasualBoard.idx(col + d[0], row + d[1])
							if b.kind[j] == CasualBoard.GLASS or b.kind[j] == CasualBoard.GLITCH:
								v += 40
				"gatitos":
					if c >= CasualBoard.W and b.kind[c - CasualBoard.W] == CasualBoard.KITTEN:
						v += 30
	for c in cells:
		if b.virus[c] > 0 and b.virus[c] <= 3:
			v += 500
	return v
