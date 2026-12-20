extends SceneTree
const Saves = preload("res://scripts/sim/partidas.gd")

func _initialize():
	if not OS.get_environment("XDG_DATA_HOME").contains("rr-nav-"):
		quit(1)
		return
	call_deferred("_run")


func _run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.intro_active = false
	g.sfx.set_muted(true)
	assert(g._prepare_story())
	assert(g._prepare_stage(70))
	assert(g._prepare_casual())
	assert(CasualSave.new().start(57) == OK)
	g.Storage._replace(g.LAST, JSON.stringify({"mode":"stage","index":55}))
	var data := Saves.snapshot()
	var code := Saves.encode(data)
	assert(not code.is_empty())
	var parsed := Saves.decode(code)
	assert(not parsed.is_empty())
	assert(Saves.install(parsed))
	assert(CasualSave.new().restore_board() != null)
	g._refresh_title()
	assert(g.resume_button.visible)
	g._resume_last()
	for i in 45:
		await process_frame
	assert(g.current_level_num == 55)
	var foe = g.enemies[0]
	foe.initiative = 0.9
	var pos: Vector2 = foe.position - Vector2(0,80)
	for lang in ["es","en"]:
		I18n.set_lang(lang,false)
		assert(I18n.pick("próxima jugada","next move") in g._describe_at(pos)[1])
		g.quiet_mode = false
		assert("≈" in g._describe_at(pos)[1])
		g.quiet_mode = true
	for i in 120:
		g._record_roll(str(i),"power" if i % 2 else "hurt roll")
	g._render_log("power")
	assert(g.journal.size() == 100 and g.journal_rows.get_child_count() == 51)
	g._confirm_reset_progress()
	assert(not g.resume_button.visible and not FileAccess.file_exists(Saves.BACKUP))
	print("Advanced saves, resume, log and reset OK")
	g.queue_free()
	await process_frame
	quit()
