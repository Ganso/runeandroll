class_name CasualSave
extends RefCounted

const PATH := "user://progreso_casual.json"
const VERSION := 1
const GENERATOR := 1

var progress := CasualProgress.from({})
var path: String
var load_error := OK


func _init(save_path := PATH) -> void:
	path = save_path
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not _valid(parsed):
		load_error = ERR_FILE_CORRUPT
		return
	progress = CasualProgress.from(parsed.progress)
	var run: Dictionary = progress.data.en_curso
	if not run.is_empty() and run.resultado.is_empty():
		var revised: Dictionary = CasualLevels.fixed().get(int(run.nivel), {})
		if revised.has("estrellas"):
			run.definicion.estrellas = revised.estrellas.duplicate()


# Publish memory only after the replacement file has been written.
func commit(edit: Callable) -> Error:
	if load_error != OK:
		return load_error
	var candidate := CasualProgress.from(progress.data.duplicate(true))
	edit.call(candidate)
	var payload := {"schema": VERSION, "generator": GENERATOR, "progress": candidate.data}
	if not _valid(payload):
		return ERR_INVALID_DATA
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(payload))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
		return error
	progress = candidate
	return OK


func reset() -> Error:
	var previous_error := load_error
	load_error = OK
	var error := commit(func(p: CasualProgress): p.data = CasualProgress.fresh())
	if error != OK:
		load_error = previous_error
	return error


func start(n: int) -> Error:
	if n < 1 or n > int(progress.data.nivel) or not progress.data.en_curso.is_empty():
		return ERR_INVALID_PARAMETER
	return commit(func(p: CasualProgress):
		var attempt := p.next_attempt(n)
		var definition := CasualLevels.generate(n)
		var board := CasualBoard.from_level(definition, CasualLevels.attempt_seed(n, attempt))
		board.add_moves(p.mercy_moves(n))
		var guide_done: bool = "guia_%d" % n in p.data.tutoriales
		if not guide_done and definition.get("guia", []).any(func(step): return step.has("potenciador")):
			p.data.potenciadores.martillo = maxi(1, int(p.data.potenciadores.martillo))
		p.data.visto = true
		p.data.en_curso = {"nivel": n, "intento": attempt, "definicion": definition,
			"tablero": board.to_dict(), "herramientas": false, "resultado": {},
			"guia_paso": definition.get("guia", []).size() if guide_done else 0, "guia_uid": 0})


func restore_board() -> CasualBoard:
	var current: Dictionary = progress.data.en_curso
	return null if current.is_empty() else CasualBoard.from_dict(current.tablero)


# Keep the settled board, inventory and result in the same transaction.
func checkpoint(board: CasualBoard, booster := "", moves_before_final := -1, tutorial := {}) -> Error:
	var current: Dictionary = progress.data.en_curso
	if board == null or current.is_empty() or not current.resultado.is_empty():
		return ERR_INVALID_PARAMETER
	if booster != "" and int(progress.data.potenciadores.get(booster, 0)) <= 0:
		return ERR_INVALID_PARAMETER
	if board.state == "ganado" and moves_before_final < 0:
		return ERR_INVALID_PARAMETER
	return commit(func(p: CasualProgress):
		var run: Dictionary = p.data.en_curso
		run.tablero = board.to_dict()
		if not tutorial.is_empty():
			run.guia_paso = tutorial.index
			run.guia_uid = tutorial.uid
			var key := "guia_%d" % int(run.nivel)
			if tutorial.index >= run.definicion.get("guia", []).size() and key not in p.data.tutoriales:
				p.data.tutoriales.append(key)
		if booster != "":
			p.use_booster(booster)
			run.herramientas = true
		var rng := RandomNumberGenerator.new()
		rng.seed = CasualLevels.attempt_seed(int(run.nivel), int(run.intento))
		if board.state == "ganado":
			run.resultado = p.win(int(run.nivel), board.score, run.definicion.estrellas,
				run.definicion.etiqueta, board.purse, board.level_stats, run.herramientas,
				moves_before_final, rng)
		elif board.state == "perdido":
			run.resultado = p.lose(int(run.nivel), board.purse, board.level_stats, rng))


func close_attempt() -> Error:
	return commit(func(p: CasualProgress): p.data.en_curso = {})


func _valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema") != VERSION or value.get("generator") != GENERATOR:
		return false
	var p: Variant = value.get("progress")
	if not p is Dictionary:
		return false
	var defaults := CasualProgress.fresh()
	for key in defaults:
		var expected: Variant = defaults[key]
		if not p.has(key):
			return false
		if expected is int:
			if not _number(p[key]) or p[key] < 0:
				return false
		elif typeof(p[key]) != typeof(expected):
			return false
	if p.nivel < 1:
		return false
	for id in CasualData.cfg().potenciadores.ids:
		var count: Variant = p.potenciadores.get(id)
		if not _number(count) or count < 0 or count > int(CasualData.cfg().potenciadores.tope):
			return false
	var run: Dictionary = p.en_curso
	if run.is_empty():
		return true
	if not _number(run.get("nivel")) or run.nivel < 1 or run.nivel > p.nivel or not _number(run.get("intento")) or run.intento < 0:
		return false
	if not run.get("definicion") is Dictionary or not run.definicion.get("estrellas") is Array or run.definicion.estrellas.size() != 3:
		return false
	if not run.get("resultado") is Dictionary or not run.get("herramientas") is bool:
		return false
	var board: Variant = run.get("tablero")
	if not board is Dictionary:
		return false
	for key in ["mask", "kind", "layers", "lock", "tile", "virus", "coin"]:
		var encoded: Variant = board.get(key)
		if not encoded is String or encoded.length() != CasualBoard.N:
			return false
	for key in ["colour", "uids"]:
		if not board.get(key) is Array or board[key].size() != CasualBoard.N:
			return false
		for number in board[key]:
			if not _number(number):
				return false
	if not board.get("rng") is Array or board.rng.size() != 2:
		return false
	for number in board.rng:
		if not number is String or not number.is_valid_int():
			return false
	for key in ["uid", "mov", "puntos", "colores"]:
		if not _number(board.get(key)) or board[key] < 0:
			return false
	if board.get("estado") not in ["jugando", "ganado", "perdido"]:
		return false
	return board.get("objetivos") is Array and board.get("gatitos") is Dictionary


func _number(value: Variant) -> bool:
	return (value is int or value is float) and value == floor(value)
