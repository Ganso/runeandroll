extends SceneTree

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	var path := "user://test_casual_%d.json" % OS.get_process_id()
	var combat_before := FileAccess.get_file_as_bytes(CombatLevels.SAVE_PATH)
	var story_before := FileAccess.get_file_as_bytes(Expedition.SAVE_PATH)
	var save := CasualSave.new(path)
	check(save.start(1) == OK, "Start writes a playable attempt")
	var board := save.restore_board()
	var first := CasualBoard.from_level(CasualLevels.generate(1), CasualLevels.attempt_seed(1, 1))
	check(board.state_hash() == first.state_hash(), "First attempt uses the original seed")
	var resumed := CasualSave.new(path)
	check(resumed.load_error == OK and resumed.restore_board().state_hash() == board.state_hash(),
		"Reopen preserves board and RNG")
	var result := board.swap(Vector2i(4, 4), Vector2i(4, 5))
	check(result.ok and save.checkpoint(board) == OK, "Save a guided move")
	check(CasualSave.new(path).restore_board().state_hash() == board.state_hash(), "Resume after move")
	board.use_booster("pila", Vector2i.ZERO)
	check(save.checkpoint(board, "pila") == OK and save.progress.data.potenciadores.pila == 2,
		"Booster consumption is saved with the board")
	board.state = "ganado"
	board.score = 20000
	check(save.checkpoint(board, "", 1) == OK, "Save rewards and settled victory together")
	resumed = CasualSave.new(path)
	check(resumed.progress.stars_of(1) == 3 and resumed.progress.data.nivel == 2, "Victory survives reload")
	check(resumed.checkpoint(board, "", 1) != OK, "Victory cannot be paid twice")
	check(resumed.close_attempt() == OK and resumed.start(1) == OK, "Replay a cleared level")
	check(resumed.restore_board().state == "jugando", "New attempt is playable")

	var progress := CasualProgress.from({})
	var rng := RandomNumberGenerator.new()
	for i in 6:
		progress.lose(1, 0, {}, rng)
		var fails := i + 1
		check(progress.mercy_moves(1) == (5 if fails >= 5 else (3 if fails >= 3 else 0)), "Mercy moves")
	check(progress.can_skip(1), "Skip after six failures")
	progress.skip(1)
	check(progress.data.nivel == 2 and progress.stars_of(1) == 0, "Skip does not award stars")
	progress.data.caja = 19
	progress.win(2, 20000, [1, 2, 3], "normal", 0, {}, false, 1, rng)
	check(progress.data.cajas == 1 and progress.data.caja == 2, "A star box consumes twenty new stars")

	var invalid := FileAccess.open(path, FileAccess.WRITE)
	invalid.store_string('{"schema":1,"progress":{}}')
	invalid.close()
	var fallback := CasualSave.new(path)
	check(fallback.load_error == OK and fallback.progress.data.nivel == 2, "Recover a previous valid attempt")
	DirAccess.remove_absolute(path + ".bak")
	var corrupt := CasualSave.new(path)
	check(corrupt.load_error == ERR_FILE_CORRUPT and corrupt.start(1) != OK, "Preserve a corrupt save for recovery")
	check(FileAccess.get_file_as_string(path) == '{"schema":1,"progress":{}}', "Corrupt save remains intact")
	check(corrupt.reset() == OK, "Explicit reset can replace a corrupt save")
	var reset := CasualSave.new(path)
	check(reset.progress.data.nivel == 1 and reset.progress.data.en_curso.is_empty() and reset.progress.data.estrellas == "" and reset.progress.data.records.is_empty() and reset.progress.data.tutoriales.is_empty() and not reset.progress.data.visto,
		"Reset restores only fresh Casual progress")
	var unavailable := CasualSave.new(path.path_join("missing.json"))
	check(unavailable.start(1) != OK and unavailable.progress.data.en_curso.is_empty(), "Failed write preserves memory")
	check(FileAccess.get_file_as_bytes(CombatLevels.SAVE_PATH) == combat_before, "Combat save unchanged")
	check(FileAccess.get_file_as_bytes(Expedition.SAVE_PATH) == story_before, "Story save unchanged")
	CasualSave.SafeFile.clear(path)
	print("Casual save failures: ", failures)
	quit(1 if failures else 0)
