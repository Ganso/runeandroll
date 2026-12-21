extends SceneTree

const Options = preload("res://scripts/ui/opciones.gd")
var failures := 0


func _initialize():
	call_deferred("_run")


func _check(condition: bool, message: String):
	if not condition:
		push_error(message)
		failures += 1


func _run():
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(720, 1280)
	var audio := Sfx.new()
	root.add_child(audio)
	audio.haptics.supported = true
	for lang in ["es", "en"]:
		I18n.set_lang(lang, false)
		var menu := Options.new()
		root.add_child(menu)
		menu.open(audio, true)
		for target in ["options", "credits", "notices"]:
			menu.show_page(target)
			for i in 4:
				await process_frame
			var rect: Rect2 = menu.column.get_parent().get_global_rect()
			_check(rect.position.y >= 0 and rect.end.y <= 1280, lang + " " + target + " height")
			_check(rect.position.x >= 0 and rect.end.x <= 720, lang + " " + target + " width")
			_check(menu.column.get_child(0).text == I18n.t(target), "Heading")
			if target == "credits":
				_check(menu.column.get_child(5).text == "github.com/Ganso/runeandroll", "Source")
			if target == "notices":
				var scroll := menu.column.get_child(1) as ScrollContainer
				var text: String = scroll.get_child(0).text
				for phrase in ["Javier Prieto", "Bitstream", "Godot Engine contributors"]:
					_check(text.contains(phrase), phrase)
				_check(scroll.get_v_scroll_bar().max_value > scroll.size.y, "Scroll")
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://" + lang + "_" + target + ".png")
		menu.back()
		_check(menu.page == "credits", "Back to credits")
		menu.back()
		_check(menu.page == "options", "Back to options")
		menu.queue_free()
		await process_frame
	audio.queue_free()
	await process_frame
	print("Credits failures: ", failures)
	quit(1 if failures else 0)
