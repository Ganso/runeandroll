class_name RuneDialog
extends ColorRect

signal confirmed
signal canceled
signal custom_action(action: String)

var body: Label
var content: VBoxContainer
var actions: HBoxContainer
var primary: Button
var dialog_text: String:
	get: return body.text
	set(value): body.text = value
var ok_button_text: String:
	get: return primary.text
	set(value): primary.text = value


func build(heading: String, text: String, confirm: String, width := 632.0) -> void:
	color = RuneUi.DIM
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var style := RuneUi.box(RuneUi.PANEL, RuneUi.GOLD, 20, 3)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	content = VBoxContainer.new()
	content.custom_minimum_size.x = width - 48
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)
	var title := RuneUi.label_text(heading, 28, Color(1, 0.9, 0.56), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	body = RuneUi.label_text(text, 19, RuneUi.CREAM)
	body.custom_minimum_size.x = width - 48
	body.visible = text != ""
	content.add_child(body)
	actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	primary = make_button(confirm, Color(0.24, 0.18, 0.1, 0.98), RuneUi.GOLD)
	primary.pressed.connect(func(): confirmed.emit())
	primary.grab_focus.call_deferred()


func make_button(caption: String, fill: Color, border: Color) -> Button:
	var item := Button.new()
	item.text = caption
	item.custom_minimum_size = Vector2(154, 54)
	RuneUi.button_skin(item, fill, border)
	actions.add_child(item)
	return item


func add_cancel_button(caption: String) -> void:
	make_button(caption, RuneUi.BUTTON, RuneUi.BLUE).pressed.connect(func(): canceled.emit())


func add_button(caption: String, _right: bool, action: String) -> void:
	make_button(caption, RuneUi.BUTTON, RuneUi.BLUE).pressed.connect(func(): custom_action.emit(action))


func add_content(node: Control) -> void:
	content.add_child(node)
	content.move_child(node, actions.get_index())
