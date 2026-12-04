extends SceneTree


func _init() -> void:
	var errs := BoardShapes.validate_all()
	if not errs.is_empty():
		for e in errs:
			push_error("FORMA ERROR: " + e)
		quit(1)
		return

	# Check wave shape rotation never repeats consecutively.
	var prev := ""
	for w in range(1, 15):
		var s := BoardShapes.pick_wave_shape(w, prev)
		if s == prev:
			push_error("Repeated consecutive shape at wave %d: %s" % [w, s])
			quit(1)
			return
		prev = s

	# Check column compaction across a hole in "hueco" (cols 3,4 have holes at y=3,4).
	var cells := BoardShapes.active_cells("hueco")
	var col3 := []
	for y in range(7, -1, -1):
		if cells.has(Vector2i(3, y)):
			col3.append(y)
	if col3 != [7, 6, 5, 2, 1, 0]:
		push_error("Unexpected active rows in col 3 of hueco: " + str(col3))
		quit(1)
		return

	print("ALL BOARD SHAPES & TUTORIAL TESTS PASSED (%d shapes, %d tutorial steps)" % [
		BoardShapes.shapes().size(), BoardShapes.tutorial_steps().size()
	])
	quit(0)
