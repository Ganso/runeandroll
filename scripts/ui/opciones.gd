extends CanvasLayer

signal selected(action: String)

var column: VBoxContainer
var sound: Sfx
var main_menu: bool
var page := ""
var warning: Label


func open(audio: Sfx, from_title: bool) -> void:
	layer = 90
	sound = audio
	main_menu = from_title
	var shade := ColorRect.new()
	shade.color = RuneUi.DIM
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := RuneUi.box(RuneUi.PANEL, RuneUi.GOLD, 22, 3)
	style.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size.x = 608
	center.add_child(panel)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	show_page("options")


func back() -> void:
	if page == "notices":
		show_page("credits")
	elif page == "options":
		_save()
		selected.emit("close")
	else:
		show_page("options" if page in ["shortcuts","saves","credits"] else ("saves" if page in ["share_save","read_save","preview_save"] else "shortcuts"))


func _button(key: String, action: Callable, border := RuneUi.BLUE) -> Button:
	var item := Button.new()
	item.text = I18n.t(key)
	item.custom_minimum_size.y = 64
	RuneUi.button_skin(item, RuneUi.BUTTON, border, 21)
	if key != "vibration":
		item.pressed.connect(sound.haptics.play.bind("tap"))
	item.pressed.connect(action)
	column.add_child(item)
	return item


func _volume(key: String) -> void:
	var row := HBoxContainer.new()
	column.add_child(row)
	var title := RuneUi.label_text(I18n.t(key), 22, RuneUi.CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var percent := RuneUi.label_text("", 22, RuneUi.GOLD)
	percent.custom_minimum_size.x = 90
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent)
	var slider := HSlider.new()
	slider.custom_minimum_size.y = 48
	slider.value = sound.preferences.get_value("options", key, 100)
	percent.text = "%d %%" % slider.value
	slider.add_theme_stylebox_override("slider", RuneUi.box(Color("#443858"), RuneUi.BLUE, 6, 1))
	slider.get_theme_stylebox("slider").set_content_margin_all(7)
	for state in ["grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(state, RuneUi.box(Color("#d9ac54"), RuneUi.GOLD, 6, 1))
	slider.drag_started.connect(func(): slider.set_meta("adjusting", true))
	slider.value_changed.connect(func(value):
		percent.text = "%d %%" % value
		sound.set_option(key, int(value))
		if not slider.has_meta("adjusting"):
			_save()
	)
	slider.drag_ended.connect(func(changed):
		slider.remove_meta("adjusting")
		_save()
		if changed and key == "effects":
			sound.play_swap()
	)
	column.add_child(slider)


func _save() -> void:
	warning.visible = sound.preferences.save(Sfx.PREF_PATH) != OK


func _toggle(key: String, default_value: bool) -> void:
	var item := _button(key, func():
		sound.set_option(key, not bool(sound.preferences.get_value("options", key, default_value)))
		show_page("options")
		_save()
	)
	item.text += " · " + I18n.t("option_on" if sound.preferences.get_value("options", key, default_value) else "option_off")


func _vibration() -> void:
	var modes := ["vibration_off", "vibration_soft", "vibration_normal"]
	var item := _button("vibration", func():
		sound.set_option("vibration", (int(sound.haptics.mode) + 1) % modes.size())
		show_page("options")
		_save()
		sound.haptics.play("hurt")
	)
	item.text += " · " + I18n.t(modes[sound.haptics.mode])


func show_page(target: String) -> void:
	page = target
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	var heading := RuneUi.label_text(I18n.t(target), 30, RuneUi.GOLD, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	if page == "options":
		_volume("music")
		_volume("effects")
		if sound.haptics.supported:
			_vibration()
		_toggle("flashes", true)
		_toggle("long_cues", false)
		_toggle("large_text", false)
		if main_menu:
			_button("option_language", func(): selected.emit("language"))
			_button("shortcuts", show_page.bind("shortcuts"), RuneUi.GOLD)
			_button("saves", show_page.bind("saves"))
			_button("credits", show_page.bind("credits"))
			_button("option_reset", func(): selected.emit("reset"), Color.SALMON)
	elif page == "credits":
		_credits()
	elif page == "notices":
		_notices()
	elif page == "saves":
		column.add_child(RuneUi.label_text(I18n.t("save_description"),21,RuneUi.CREAM))
		_button("share_save",show_page.bind("share_save"))
		_button("read_save",show_page.bind("read_save"))
		if FileAccess.file_exists(Saves.BACKUP):
			_button("undo_save",func(): _preview(FileAccess.get_file_as_string(Saves.BACKUP)))
	elif page in ["share_save","read_save"]:
		_code_field(page == "share_save")
	elif page == "preview_save":
		column.add_child(RuneUi.label_text(I18n.pick("Partida actual","Current save") + _summary(Saves.snapshot()),22,RuneUi.CREAM))
		column.add_child(RuneUi.label_text(I18n.pick("Partida entrante","Incoming save") + _summary(candidate),22,Color.PALE_GREEN))
		column.add_child(RuneUi.label_text(I18n.pick("Se sustituirán los tres modos. Guardaremos una copia de la partida actual.", "All three modes will be replaced. A backup of your current save will be kept."),21,RuneUi.CREAM))
		_button("install_save",_install,Color.SALMON)
	elif page == "shortcuts":
		column.add_child(RuneUi.label_text(I18n.t("shortcut_intro"), 20, RuneUi.CREAM))
		for key in ["story_3", "story_4", "story_5", "combat_55", "combat_70", "combat_80", "casual_57"]:
			_button(key, show_page.bind(key))
	else:
		column.add_child(RuneUi.label_text(I18n.t(page + "_detail"), 22, RuneUi.CREAM))
		_button("option_apply", func(): selected.emit(page), Color.PALE_GREEN)
	warning = RuneUi.label_text(I18n.t("option_error"), 19, Color.SALMON)
	warning.hide()
	column.add_child(warning)
	_button("option_back", back, RuneUi.GOLD)


const Saves = preload("res://scripts/sim/partidas.gd")
var candidate := {}


func _summary(data: Dictionary) -> String:
	if data.is_empty():
		return " —"
	return I18n.pick("\nHistoria · Capítulo %d, paso %d · %s\nCombate · Nivel %d   /   Casual · Nivel %d", "\nStory · Chapter %d, stop %d · %s\nCombat · Stage %d   /   Casual · Level %d") % [data.story.chapter,int(data.story.node_index)+1,Rules.get_hero(data.story.hero_id).name,data.stages.unlocked_until,data.casual.progress.nivel]


func _code_field(exporting: bool) -> void:
	var field := TextEdit.new()
	field.custom_minimum_size = Vector2(510,230)
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.editable = not exporting
	field.placeholder_text = I18n.t("paste_save")
	column.add_child(field)
	if exporting:
		field.text = Saves.encode(Saves.snapshot())
		if field.text.is_empty():
			column.add_child(RuneUi.label_text(I18n.t("option_error"),19,Color.SALMON))
			return
		_button("copy_save",func():
			field.grab_focus()
			field.select_all()
			field.copy()
			warning.text = I18n.pick("Si el portapapeles está bloqueado, copia el texto seleccionado.", "If clipboard access is blocked, copy the selected text.")
			warning.modulate = Color.WHITE
			warning.show()
		)
	else:
		_button("paste_save",func():
			field.grab_focus()
			field.select_all()
			field.paste()
		)
		_button("preview_save",func(): _preview(field.text))


func _preview(code: String) -> void:
	candidate = Saves.decode(code)
	if candidate.is_empty():
		warning.text = I18n.t("save_invalid")
		warning.show()
	else:
		show_page("preview_save")


func _install() -> void:
	if Saves.install(candidate):
		selected.emit("imported")
	else:
		warning.show()

func _credit_line(value: String, size: int, color: Color) -> void:
	var line := RuneUi.label_text(value, size, color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(line)


func _credits() -> void:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	_credit_line("Rune & Roll · " + version, 28, RuneUi.GOLD)
	_credit_line(I18n.t("credits_author"), 22, RuneUi.CREAM)
	_credit_line(I18n.t("credits_tools"), 22, RuneUi.CREAM)
	_credit_line(I18n.t("credits_source"), 22, RuneUi.GOLD)
	_credit_line("github.com/Ganso/runeandroll", 24, RuneUi.BLUE)
	_credit_line("v" + version + " · MIT", 22, RuneUi.CREAM)
	_button("notices", show_page.bind("notices"))


func _notices() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var notices := PackedStringArray([
		"Rune & Roll", FileAccess.get_file_as_string("res://LICENSE"),
		"DejaVu", FileAccess.get_file_as_string("res://assets/legal/DejaVu.txt"),
		"Godot Engine", Engine.get_license_text()
	])
	var text := RuneUi.label_text("\n\n".join(notices), 20, RuneUi.CREAM)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(text)
