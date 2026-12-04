extends RefCounted
class_name BoardShapes
## Pure board shapes, preset decoding, wave rotation, and 5-step guided tutorial data.

const KINDS_ORDERED := ["espada", "escudo", "pocion", "mana", "estrella", "oro"]

static var _shapes := {}
static var _tutorial := []


static func shapes() -> Dictionary:
	if _shapes.is_empty():
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/formas.json"))
		parsed.erase("_doc")
		_shapes = parsed
	return _shapes


static func tutorial_steps() -> Array:
	if _tutorial.is_empty():
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial.json"))
		_tutorial = parsed.get("lista", [])
	return _tutorial.duplicate(true)


static func tutorial_step(step_num: int) -> Dictionary:
	for st in tutorial_steps():
		if int(st.get("n", 0)) == step_num:
			return st
	return {}


static func letter_to_kind(ch: String) -> String:
	match ch:
		"a":
			return "espada"
		"b":
			return "escudo"
		"c":
			return "pocion"
		"d":
			return "mana"
		"e":
			return "estrella"
		"f":
			return "oro"
	return ""


static func active_cells(shape_name: String) -> Dictionary:
	var all := shapes()
	var s: Dictionary = all.get(shape_name, all.get("cuadro8", {}))
	var rows: Array = s.get("filas", [])
	var out := {}
	for y in mini(8, rows.size()):
		var line := str(rows[y])
		for x in mini(8, line.length()):
			if line[x] == "#":
				out[Vector2i(x, y)] = true
	return out


static func bounds(shape_name: String) -> Rect2i:
	var cells := active_cells(shape_name)
	if cells.is_empty():
		return Rect2i(0, 0, 8, 8)
	var min_x := 8
	var min_y := 8
	var max_x := -1
	var max_y := -1
	for c: Vector2i in cells.keys():
		min_x = mini(min_x, c.x)
		min_y = mini(min_y, c.y)
		max_x = maxi(max_x, c.x)
		max_y = maxi(max_y, c.y)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func campaign_shapes() -> Array[String]:
	var out: Array[String] = []
	for k in shapes().keys():
		if not bool(shapes()[k].get("solo_fijos", false)):
			out.append(str(k))
	out.sort()
	return out


static func pick_wave_shape(wave: int, prev_shape: String = "") -> String:
	if wave <= 1 and prev_shape == "":
		return "cuadro8"
	var pool := campaign_shapes()
	if pool.is_empty():
		return "cuadro8"
	var idx := (wave - 1) % pool.size()
	var chosen := pool[idx]
	if chosen == prev_shape and pool.size() > 1:
		chosen = pool[(idx + 1) % pool.size()]
	return chosen


static func validate_all() -> Array[String]:
	var errs: Array[String] = []
	for name in shapes().keys():
		var cells := active_cells(name)
		if cells.size() < 25:
			errs.append("Forma %s tiene menos de 25 casillas (%d)" % [name, cells.size()])
	var steps := tutorial_steps()
	if steps.size() != 5:
		errs.append("Tutorial debe tener 5 pasos (tiene %d)" % steps.size())
	for st in steps:
		var shape_name := str(st.get("forma", ""))
		if not shapes().has(shape_name):
			errs.append("Paso %s usa forma inexistente: %s" % [str(st.get("n")), shape_name])
			continue
		var cells := active_cells(shape_name)
		var preset: Array = st.get("preset", [])
		var guia: Array = st.get("guia", [])
		if guia.is_empty():
			continue
		var first: Dictionary = guia[0]
		if not (first.has("de") and first.has("a")):
			continue
		var p_de := Vector2i(int(first["de"][0]), int(first["de"][1]))
		var p_a := Vector2i(int(first["a"][0]), int(first["a"][1]))
		if not cells.has(p_de) or not cells.has(p_a):
			errs.append("Paso %s: casillas guía fuera de la forma %s" % [str(st.get("n")), shape_name])
		if absi(p_de.x - p_a.x) + absi(p_de.y - p_a.y) != 1:
			errs.append("Paso %s: de->a no son adyacentes" % str(st.get("n")))
		# Verify preset letters fit active cells and swapping p_de <-> p_a produces a 3+ match.
		var grid := {}
		for y in mini(8, preset.size()):
			var row := str(preset[y])
			for x in mini(8, row.length()):
				var ch := row[x]
				if ch != ".":
					if not cells.has(Vector2i(x, y)):
						errs.append("Paso %s: preset (%d,%d) fuera de forma" % [str(st.get("n")), x, y])
					grid[Vector2i(x, y)] = ch
		var va: String = grid.get(p_de, "")
		var vb: String = grid.get(p_a, "")
		grid[p_de] = vb
		grid[p_a] = va
		var has_match := false
		for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var run := 1
			var cur: Vector2i = p_a + dir
			while grid.get(cur, "") == va and va != "":
				run += 1
				cur += dir
			cur = p_a - dir
			while grid.get(cur, "") == va and va != "":
				run += 1
				cur -= dir
			if run >= 3:
				has_match = true
		if not has_match:
			errs.append("Paso %s: el movimiento guiado no forma línea de 3+" % str(st.get("n")))
	return errs
