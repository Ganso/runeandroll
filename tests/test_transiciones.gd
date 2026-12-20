extends SceneTree
## Full taps plus Android back and background events in a disposable profile.

var failures := 0


func _initialize() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("rr-nav-"):
		print("SKIP: Use XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) to isolate navigation tests.")
		quit()
		return
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func settle() -> void:
	for frame in 7:
		await process_frame


func tap(x: float, y: float) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = Vector2(x, y)
		click.pressed = down
		root.push_input(click, true)
		await process_frame
	await settle()


func _run() -> void:
	I18n.set_lang("es")
	var marker := FileAccess.open("user://presentacion_menu.json", FileAccess.WRITE)
	marker.store_string('{"schema":1,"menu_intro_completed":true}')
	marker.close()
	var record := Expedition.new_run()
	Expedition.mark_dialogue_seen(record, "intro_historia")
	Expedition.save_state(record)
	var casual := CasualSave.new()
	casual.commit(func(progress): progress.data.visto = true)
	change_scene_to_file("res://main.tscn")
	await settle()
	var g = current_scene
	if g.intro_active:
		await tap(5, 5)
	check(is_instance_valid(g.news), "Returning player sees release notes")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()
	check(not is_instance_valid(g.news), "Back closes release notes")
	for y in [535, 625, 705]:
		await tap(350, y)
		check(g.selector_overlay.visible, "Mode leads to hero selector")
		g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(g.title_overlay.visible and not g.selector_overlay.visible, "Back returns to main menu")
	await tap(350, 625)
	await tap(160, 330)
	check(g.map_overlay.visible, "Story opens the map")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(g.title_overlay.visible and not g.map_overlay.visible, "Back closes map")
	await tap(350, 705)
	await tap(160, 330)
	check(g.levels_overlay.visible, "Stage list opens")
	await tap(150, 300)
	check(g.level_mode and not g.levels_overlay.visible, "First stage enters combat")
	g._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(g.pause_panel.visible, "Suspend opens pause")
	g._notification(NOTIFICATION_APPLICATION_RESUMED)
	await tap(280, 746)
	check(g.fast_combat, "Fast animations can be selected")
	await tap(280, 887)
	check(g.levels_overlay.visible, "Exit returns to stage list")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await tap(350, 445)
	var c = current_scene
	check(c != g, "Casual loads its own scene")
	if c != g:
		c._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await settle()
		check(current_scene != c, "Back leaves Casual")
		if current_scene != c:
			check(current_scene.fast_combat, "Speed persists across mode changes")
	print("Navigation failures: ", failures)
	quit(int(failures > 0))
