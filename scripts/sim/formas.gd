extends RefCounted
class_name BoardShapes
## Pure board shapes, preset decoding, wave rotation, and 5-step guided tutorial data.

const KINDS_ORDERED := ["espada", "escudo", "pocion", "mana", "estrella", "oro"]

static var _shapes := {}
static var _tutorial := []
static var _tutorial_intro := {}
static var _tutorial_lang := ""


static func shapes() -> Dictionary:
	if _shapes.is_empty():
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/formas.json"))
		parsed.erase("_doc")
		_shapes = parsed
	return _shapes


static func tutorial_steps() -> Array:
	var cur_lang := I18n.lang()
	if _tutorial.is_empty() or _tutorial_lang != cur_lang:
		var tpath := "res://data/tutorial_en.json" if cur_lang == "en" else "res://data/tutorial.json"
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(tpath))
		_tutorial = parsed.get("lista", [])
		_tutorial_intro = parsed.get("intro", {})
		_tutorial_lang = cur_lang
	return _tutorial.duplicate(true)


static func tutorial_intro() -> Dictionary:
	var cur_lang := I18n.lang()
	if _tutorial_intro.is_empty() or _tutorial_lang != cur_lang:
		tutorial_steps()
	return _tutorial_intro.duplicate(true)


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


static func shape_label(shape_id: String) -> String:
	match shape_id:
		"cuadro8": return I18n.pick("Clásico", "Classic")
		"esquinas": return I18n.pick("Esquinas", "Corners")
		"hueco": return I18n.pick("Hueco", "Hollow")
		"puente": return I18n.pick("Puente", "Bridge")
		"pilares": return I18n.pick("Pilares", "Pillars")
		"reloj": return I18n.pick("Reloj", "Hourglass")
		"escudo": return I18n.pick("Escudo", "Shield")
		"cruz": return I18n.pick("Cruz", "Cross")
		"mini5": return "5×5"
		"mini6x5": return "6×5"
		"mini6": return "6×6"
		"mini7": return "7×7"
		_: return shape_id.capitalize()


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


static func _find_grid_runs(grid: Dictionary) -> Array:
	var runs := []
	for r in 8:
		var c := 0
		while c < 8:
			if not grid.has(Vector2i(c, r)):
				c += 1
				continue
			var k: String = grid[Vector2i(c, r)]
			var end := c + 1
			while end < 8 and grid.has(Vector2i(end, r)) and grid[Vector2i(end, r)] == k:
				end += 1
			if end - c >= 3:
				var cells: Array[Vector2i] = []
				for x in range(c, end):
					cells.append(Vector2i(x, r))
				runs.append({"kind": k, "cells": cells, "dir": "h"})
			c = end
	for c in 8:
		var r := 0
		while r < 8:
			if not grid.has(Vector2i(c, r)):
				r += 1
				continue
			var k: String = grid[Vector2i(c, r)]
			var end := r + 1
			while end < 8 and grid.has(Vector2i(c, end)) and grid[Vector2i(c, end)] == k:
				end += 1
			if end - r >= 3:
				var cells: Array[Vector2i] = []
				for y in range(r, end):
					cells.append(Vector2i(c, y))
				runs.append({"kind": k, "cells": cells, "dir": "v"})
			r = end
	return runs


static func _collapse_grid(grid: Dictionary, active: Dictionary) -> Dictionary:
	var out := {}
	for x in 8:
		var active_ys: Array[int] = []
		for y in range(7, -1, -1):
			if active.has(Vector2i(x, y)):
				active_ys.append(y)
		var write_idx := 0
		for y in active_ys:
			var src := Vector2i(x, y)
			if grid.has(src):
				var dst := Vector2i(x, active_ys[write_idx])
				out[dst] = grid[src]
				write_idx += 1
	return out


static func validate_all() -> Array[String]:
	var errs: Array[String] = []
	for name in shapes().keys():
		var cells := active_cells(name)
		if cells.size() < 25:
			errs.append("Forma %s tiene menos de 25 casillas (%d)" % [name, cells.size()])
	var steps := tutorial_steps()
	if steps.size() != 8:
		errs.append("Tutorial debe tener 8 pasos (tiene %d)" % steps.size())
	for i in steps.size():
		var st: Dictionary = steps[i]
		if int(st.get("n", 0)) != i + 1:
			errs.append("Paso %d tiene n=%s (esperado %d)" % [i + 1, str(st.get("n")), i + 1])
		var shape_name := str(st.get("forma", ""))
		if not shapes().has(shape_name):
			errs.append("Paso %s usa forma inexistente: %s" % [str(st.get("n")), shape_name])
			continue
		var cells := active_cells(shape_name)
		var preset: Array = st.get("preset", [])
		var guia: Array = st.get("guia", [])
		for g_item in guia:
			if g_item.has("runa"):
				var r_slot := int(g_item["runa"])
				if r_slot < 0 or r_slot > 1:
					errs.append("Paso %s: runa fuera de rango (%d)" % [str(st.get("n")), r_slot])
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
		# Verify preset letters fit active cells and have zero initial matches.
		var grid := {}
		for y in mini(8, preset.size()):
			var row := str(preset[y])
			for x in mini(8, row.length()):
				var ch := row[x]
				if ch != ".":
					if not cells.has(Vector2i(x, y)):
						errs.append("Paso %s: preset (%d,%d) fuera de forma" % [str(st.get("n")), x, y])
					grid[Vector2i(x, y)] = ch
		if not _find_grid_runs(grid).is_empty():
			errs.append("Paso %s: el preset ya tiene grupos de 3+ antes de mover" % str(st.get("n")))
			continue
		var va: String = grid.get(p_de, "")
		var vb: String = grid.get(p_a, "")
		grid[p_de] = vb
		grid[p_a] = va
		var runs := _find_grid_runs(grid)
		if runs.is_empty():
			errs.append("Paso %s: el movimiento guiado no forma línea de 3+" % str(st.get("n")))
			continue
		var expected := str(st.get("espera", ""))
		if expected == "":
			continue
		var cleared := {}
		var h_cells := {}
		var v_cells := {}
		var spawn_cell := Vector2i(-1, -1)
		var max_len := 0
		for r in runs:
			var r_cells: Array = r["cells"]
			max_len = maxi(max_len, r_cells.size())
			for c in r_cells:
				cleared[c] = r["kind"]
				if r["dir"] == "h":
					h_cells[c] = r["kind"]
				else:
					v_cells[c] = r["kind"]
		var has_lt := false
		for c in h_cells:
			if v_cells.has(c) and h_cells[c] == v_cells[c]:
				has_lt = true
				spawn_cell = c
				break
		if expected == "match3":
			if max_len != 3 or has_lt:
				errs.append("Paso %s: se esperaba match3 simple" % str(st.get("n")))
		elif expected == "cascada":
			var after_clear := grid.duplicate()
			for c in cleared.keys():
				after_clear.erase(c)
			var dropped := _collapse_grid(after_clear, cells)
			if _find_grid_runs(dropped).is_empty():
				errs.append("Paso %s: se esperaba cascada tras el primer grupo pero no hay segundo grupo" % str(st.get("n")))
		elif expected in ["filo", "estallido", "destino"]:
			if expected == "filo" and (max_len != 4 or has_lt):
				errs.append("Paso %s: se esperaba línea de 4 para Filo" % str(st.get("n")))
			elif expected == "estallido" and not has_lt:
				errs.append("Paso %s: se esperaba intersección en L/T para Estallido" % str(st.get("n")))
			elif expected == "destino" and max_len < 5:
				errs.append("Paso %s: se esperaba línea de 5+ para Dado del Destino" % str(st.get("n")))
			if spawn_cell.x < 0:
				for r in runs:
					var r_cells: Array = r["cells"]
					if (expected == "destino" and r_cells.size() >= 5) or (expected == "filo" and r_cells.size() == 4):
						spawn_cell = p_a if r_cells.has(p_a) else r_cells[2 if expected == "destino" else 1]
						break
			var after_clear := grid.duplicate()
			for c in cleared.keys():
				if c != spawn_cell:
					after_clear.erase(c)
			var dropped := _collapse_grid(after_clear, cells)
			for r in _find_grid_runs(dropped):
				if r["cells"].has(spawn_cell):
					errs.append("Paso %s: cascada accidental consume el potenciador recién creado" % str(st.get("n")))
	return errs
