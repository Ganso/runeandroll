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
	if page == "options":
		_save()
		selected.emit("close")
	else:
		show_page("options" if page == "shortcuts" else "shortcuts")


func _button(key: String, action: Callable, border := RuneUi.BLUE) -> Button:
	var item := Button.new()
	item.text = I18n.t(key)
	item.custom_minimum_size.y = 64
	RuneUi.button_skin(item, RuneUi.BUTTON, border, 21)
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
		_toggle("flashes", true)
		_toggle("long_cues", false)
		if main_menu:
			_button("option_language", func(): selected.emit("language"))
			_button("shortcuts", show_page.bind("shortcuts"), RuneUi.GOLD)
			_button("option_reset", func(): selected.emit("reset"), Color.SALMON)
	elif page == "shortcuts":
		column.add_child(RuneUi.label_text(I18n.t("shortcut_intro"), 20, RuneUi.CREAM))
		for key in ["story_3", "combat_55", "combat_70", "casual_57"]:
			_button(key, show_page.bind(key))
	else:
		column.add_child(RuneUi.label_text(I18n.t(page + "_detail"), 22, RuneUi.CREAM))
		_button("option_apply", func(): selected.emit(page), Color.PALE_GREEN)
	warning = RuneUi.label_text(I18n.t("option_error"), 19, Color.SALMON)
	warning.hide()
	column.add_child(warning)
	_button("option_back", back, RuneUi.GOLD)
