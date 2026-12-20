class_name RuneUi
extends RefCounted

const SERIF := preload("res://assets/ui/fuente_serif.ttf")
const SANS := preload("res://assets/ui/fuente_sans.ttf")
const GOLD := Color(0.95, 0.78, 0.34)
const CREAM := Color(1, 0.95, 0.84)
const PANEL := Color(0.1, 0.08, 0.16, 0.97)
const DIM := Color(0.03, 0.02, 0.06, 0.72)
const BUTTON := Color(0.16, 0.14, 0.24)
const BLUE := Color(0.65, 0.78, 0.95)

static var large := false


static func reading_label(item: Label) -> void:
	var size := item.get_theme_font_size("font_size")
	item.set_meta("reading_size", size)
	item.add_to_group("reading_text")
	apply_size(item)


static func apply_size(item: Label) -> void:
	var size := int(item.get_meta("reading_size"))
	item.add_theme_font_size_override("font_size", roundi(size * 1.25) if large else size)


static func box(fill: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	return style


static func button_skin(item: Button, fill := BUTTON, border := GOLD, font_size := 20) -> void:
	item.add_theme_font_override("font", SERIF)
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", CREAM)
	item.add_theme_color_override("font_disabled_color", Color(0.68, 0.65, 0.72))
	var focus := box(Color.TRANSPARENT, CREAM, 14, 2)
	focus.draw_center = false
	item.add_theme_stylebox_override("focus", focus)
	item.add_theme_stylebox_override("normal", box(fill, border, 14, 2))
	item.add_theme_stylebox_override("hover", box(fill.lightened(0.13), border.lightened(0.16), 14, 2))
	item.add_theme_stylebox_override("pressed", box(fill.lightened(0.22), border, 14, 2))
	item.add_theme_stylebox_override("disabled", box(Color(0.12, 0.10, 0.16), Color(0.38, 0.33, 0.44), 14, 1))


static func label_text(text: String, font_size: int, color: Color, heading := false) -> Label:
	var item := Label.new()
	item.text = text
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_override("font", SERIF if heading else SANS)
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
	item.add_theme_constant_override("outline_size", 3 if heading else 2)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not heading and font_size <= 22:
		reading_label(item)
	return item


static func help_row(parent: VBoxContainer, icon: Texture2D, title: String, description: String) -> void:
	var panel := PanelContainer.new()
	var style := box(Color(0.14, 0.11, 0.22, 0.94), Color(0.45, 0.38, 0.56, 0.75), 12, 1)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(42, 42)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(label_text(title, 16, Color(1, 0.93, 0.68), true))
	words.add_child(label_text(description, 14, Color(0.9, 0.9, 0.92)))
