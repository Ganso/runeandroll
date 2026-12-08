extends SceneTree
# Dulce Voltaje's levels (CasualLevels, docs/versiones/DULCE_VOLTAJE.md §6, §14).
#   ~/bin/godot-4-fp --headless --path . --script tests/test_m3_niveles.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails < 30:
			print("FALLO: ", what)


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	ok(CasualData.shapes().size() >= 40, "40 formas")
	var cal: Dictionary = CasualData.cfg().calendario
	var types := {}
	for n in range(1, 801):
		var d := CasualLevels.generate(n)
		ok(CasualLevels.validate(d) == "", "nivel %d válido (%s)" % [n, CasualLevels.validate(d)])
		if n % 37 == 0:
			ok(JSON.stringify(CasualLevels.generate(n)) == JSON.stringify(d), "nivel %d determinista" % n)
		for g in d.objetivos:
			types[g.tipo] = int(types.get(g.tipo, 0)) + 1
			if g.tipo == "encender":
				ok(n >= int(cal.losa), "losas antes de tiempo en %d" % n)
			if g.tipo == "gatitos":
				ok(n >= int(cal.gatito), "gatitos antes de tiempo en %d" % n)
		if not d.get("glitch", []).is_empty():
			ok(n >= int(cal.glitch), "glitch antes de tiempo en %d" % n)
		if not d.get("virus", []).is_empty():
			ok(n >= int(cal.virus), "virus antes de tiempo en %d" % n)
		var intro := CasualLevels.introduces(n)
		if intro != "" and n > 10:
			ok(CasualLevels.tag(n) in ["respiro", "normal"] or d.etiqueta == "normal", "el nivel que estrena no es difícil (%d)" % n)
	print("  tipos de objetivo en 800 niveles: ", types)
	ok(CasualLevels.tag(25) == "dificil" and CasualLevels.tag(31) == "respiro" and CasualLevels.tag(45) == "muy_dificil", "etiquetas en su sitio")
	# The guided moves of the hand-made levels make the announced special.
	var expect := {1: -1, 3: CasualBoard.BOLT_V, 5: CasualBoard.BUBBLE, 7: CasualBoard.PRISM, 9: CasualBoard.DRONE}
	for n in expect:
		var d := CasualLevels.generate(n)
		var b := CasualBoard.from_level(d, CasualLevels.attempt_seed(n, 0))
		ok(b.find_groups().is_empty(), "nivel %d sin líneas hechas al empezar" % n)
		var step: Dictionary = d.guia[0]
		var r := b.swap(Vector2i(step.de[0], step.de[1]), Vector2i(step.a[0], step.a[1]))
		ok(r.ok, "la jugada guiada del nivel %d vale" % n)
		if expect[n] >= 0:
			ok(r.steps.any(func(s): return s.t == "special_new" and s.kind == CasualBoard.KIND_NAMES[expect[n]]), "el nivel %d crea su especial" % n)
	var blade_lesson := CasualLevels.generate(3)
	for attempt in range(1, 65):
		var b := CasualBoard.from_level(blade_lesson, CasualLevels.attempt_seed(3, attempt))
		var r := b.swap(Vector2i(3, 5), Vector2i(3, 6))
		ok(r.ok and r.steps.any(func(s): return s.t == "special_new" and s.c == Vector2i(3, 6) and s.kind == "rayo_v"),
			"el intercambio guiado crea un Filo en su destino, intento %d" % attempt)
	# Every shape can be filled.
	for k in CasualData.shapes():
		var b := CasualBoard.from_level({"forma": k, "colores": 6, "movimientos": 20, "objetivos": [{"tipo": "puntos", "n": 1000}]}, 1)
		var empty := 0
		for i in 81:
			if b.mask[i] and b.kind[i] == CasualBoard.EMPTY:
				empty += 1
		ok(empty == 0, "la forma %s se llena" % k)
	print("test_m3_niveles: %d comprobaciones, %d fallos (%d ms)" % [checks, fails, Time.get_ticks_msec() - t0])
	quit(1 if fails > 0 else 0)
