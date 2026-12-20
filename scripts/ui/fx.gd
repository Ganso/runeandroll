class_name Fx
extends Node2D
# The juice of the combat screen (docs/INTERFAZ.md §4): motes that fly from the board to the arena, sparks,
# floating numbers, exclamations, shake and hit-stop. A fixed pool of sprites, reused oldest-first, as
# Dulce Voltaje's M3Fx. Nothing here decides anything: it only shows what the fight already resolved.

const POOL := 300
static func save_read_time() -> float:
	return 5.0 if Sfx.long_cues else 3.0

var _pool: Array[Sprite2D] = []
var _next := 0
var _glow: Texture2D
var _shake_target: Node2D
var _shake_left := 0.0
var _shake_power := 0.0
var _shake_base := Vector2.ZERO
var flashes := true          # the «Destellos» switch: off, no shake and no screen flash
var font: Font               # numbers and shouts (set by the screen; the default font if null)


func _ready() -> void:
	# A soft round glow: the one shape every mote, spark and halo is made of.
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.85))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_glow = t
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in POOL:
		var s := Sprite2D.new()
		s.texture = _glow
		s.material = add
		s.visible = false
		add_child(s)
		_pool.append(s)


func _take() -> Sprite2D:
	var s := _pool[_next]
	_next = (_next + 1) % POOL
	if s.has_meta("tween"):
		var old: Tween = s.get_meta("tween")
		if old and old.is_valid():
			old.kill()
	s.visible = true
	s.modulate = Color.WHITE
	s.scale = Vector2.ONE
	s.rotation = 0.0
	return s


static func bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return u * u * a + 2.0 * u * t * c + t * t * b


## Motes of a gem's colour from `from` to `to`, on curved paths; `on_arrive` runs once, when the first lands.
func motes(from: Vector2, to: Vector2, colour: Color, count := 8, on_arrive := Callable()) -> void:
	var arrived := [false]
	for i in count:
		var s := _take()
		s.modulate = colour * Color(1.4, 1.4, 1.4, 1)
		s.scale = Vector2.ONE * randf_range(0.32, 0.5)
		var start := from + Vector2(randf_range(-26, 26), randf_range(-26, 26))
		var ctrl := (start + to) * 0.5 + Vector2(randf_range(-220, 220), randf_range(-260, -60))
		var dur := randf_range(0.38, 0.58)
		s.position = start
		var tw := create_tween()
		s.set_meta("tween", tw)
		tw.tween_interval(i * 0.025)
		var step := func(t: float) -> void:
			s.position = bezier(start, ctrl, to, t)
			s.scale = Vector2.ONE * lerpf(0.5, 0.22, t)
		tw.tween_method(step, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			s.visible = false
			if not arrived[0]:
				arrived[0] = true
				burst(to, colour, 10, 140.0)
				if on_arrive.is_valid():
					on_arrive.call())


## A ring of sparks bursting from a point.
func burst(at: Vector2, colour: Color, count := 14, speed := 260.0, size := 0.45) -> void:
	for i in count:
		var s := _take()
		s.position = at
		s.modulate = colour * Color(1.5, 1.5, 1.5, 1)
		s.scale = Vector2.ONE * randf_range(size * 0.5, size)
		var dir := Vector2.from_angle(randf() * TAU) * randf_range(speed * 0.4, speed)
		var life := randf_range(0.25, 0.5)
		var tw := create_tween()
		s.set_meta("tween", tw)
		tw.set_parallel(true)
		tw.tween_property(s, "position", at + dir * life + Vector2(0, 120 * life * life), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(s, "modulate:a", 0.0, life).set_delay(life * 0.4)
		tw.tween_property(s, "scale", Vector2.ONE * 0.05, life)
		tw.chain().tween_callback(func(): s.visible = false)


## A slash: a fan of stretched sparks along an arc over the target.
func slash(at: Vector2, colour := Color(1, 0.95, 0.75), crit := false) -> void:
	var n := 18 if crit else 11
	for i in n:
		var s := _take()
		var a := lerpf(-2.4, -0.6, float(i) / (n - 1))
		var r := 70.0 if crit else 52.0
		s.position = at + Vector2.from_angle(a) * r
		s.rotation = a + PI / 2
		s.scale = Vector2(0.18, 0.9 if crit else 0.65)
		s.modulate = colour * Color(1.6, 1.6, 1.6, 1)
		var tw := create_tween()
		s.set_meta("tween", tw)
		tw.tween_interval(i * 0.008)
		tw.tween_property(s, "modulate:a", 0.0, 0.22)
		tw.tween_callback(func(): s.visible = false)


## A floating number (damage, healing) that pops and jumps in an arc.
func number(text: String, at: Vector2, colour: Color, big := false, label := "") -> void:
	var l := Label.new()
	l.text = text
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 78 if big else 54)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_constant_override("outline_size", 16)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 100)
	l.pivot_offset = Vector2(120, 50)
	l.position = at - Vector2(120, 50)
	l.scale = Vector2.ONE * 0.3
	add_child(l)
	var side := randf_range(-60, 60)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * (1.25 if big else 1.1), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.parallel().tween_method(func(t: float): l.position = at - Vector2(120, 50) + Vector2(side * t, -120 * t + 90 * t * t), 0.0, 1.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)
	if label != "":
		var tag := Label.new()
		tag.text = label
		tag.add_theme_font_size_override("font_size", 28)
		tag.add_theme_color_override("font_color", colour)
		tag.add_theme_constant_override("outline_size", 10)
		tag.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
		tag.position = at + Vector2(-70, -110)
		add_child(tag)
		var t2 := create_tween()
		t2.tween_interval(0.7)
		t2.tween_property(tag, "modulate:a", 0.0, 0.3)
		t2.tween_callback(tag.queue_free)


## A shout over the board for big cascades and crits.
func exclaim(text: String, at: Vector2, colours: Array) -> void:
	var l := Label.new()
	l.text = text
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_constant_override("outline_size", 18)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(600, 100)
	l.pivot_offset = Vector2(300, 50)
	l.position = at - Vector2(300, 50)
	l.scale = Vector2.ONE * 0.5
	add_child(l)
	burst(at, colours[0], 24, 420.0, 0.7)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.1, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	# The colour cycles through the gems' colours, as Dulce Voltaje's shouts do.
	tw.parallel().tween_method(func(t: float): l.add_theme_color_override("font_color", colours[int(t * 9) % colours.size()]), 0.0, 1.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


## Confetti over an area: little pieces in the gems' colours that tumble down swaying (Dulce Voltaje §9.3).
func confetti(area: Rect2, count: int, colours: Array) -> void:
	for i in count:
		var s := _take()
		s.modulate = colours[i % colours.size()] * Color(1.3, 1.3, 1.3, 1)
		s.scale = Vector2(randf_range(0.12, 0.18), randf_range(0.22, 0.34))
		var x0 := area.position.x + randf() * area.size.x
		var y0 := area.position.y - randf_range(0, 120)
		var fall := area.size.y * randf_range(0.7, 1.0)
		var phase := randf() * TAU
		var life := randf_range(2.0, 2.8)
		s.position = Vector2(x0, y0)
		var step := func(t: float) -> void:
			s.position = Vector2(x0 + sin(t * 9.0 + phase) * 26.0, y0 + fall * t)
			s.rotation = t * 12.0 + phase
		var tw := create_tween()
		s.set_meta("tween", tw)
		tw.tween_interval(randf() * 0.4)
		tw.tween_method(step, 0.0, 1.0, life)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.4).set_delay(life - 0.4)
		tw.tween_callback(func(): s.visible = false)


func shake(target: Node2D, power: float, time := 0.25) -> void:
	if not flashes or not Sfx.flashes_enabled:
		return
	if _shake_left <= 0.0:
		_shake_base = target.position
	_shake_target = target
	_shake_power = max(_shake_power if _shake_left > 0.0 else 0.0, power)
	_shake_left = time


func _process(delta: float) -> void:
	if _shake_left > 0.0 and _shake_target:
		_shake_left -= delta
		var p := _shake_power * clampf(_shake_left / 0.25, 0.0, 1.0)
		_shake_target.position = _shake_base + Vector2(randf_range(-p, p), randf_range(-p, p))
		if _shake_left <= 0.0:
			_shake_target.position = _shake_base


## Hit-stop: the sprites freeze for a few hundredths, which is what makes a blow feel heavy.
func hit_stop(sprites: Array, time := 0.06) -> void:
	for s in sprites:
		s.speed_scale = 0.0
	await get_tree().create_timer(time, true, false, true).timeout
	for s in sprites:
		if is_instance_valid(s):
			s.speed_scale = 1.0


var _combat_cues: Dictionary = {}


func clear_combat_cue(key: String) -> void:
	var cue: Label = _combat_cues.get(key)
	_combat_cues.erase(key)
	if is_instance_valid(cue):
		cue.hide()
		cue.queue_free()


## A short, named action cue stays near its recipient while the HP number moves.
func combat_cue(text: String, at: Vector2, colour: Color, key := "") -> void:
	if not key.is_empty():
		clear_combat_cue(key)
	var cue := Label.new()
	cue.text = text
	if font:
		cue.add_theme_font_override("font", font)
	cue.add_theme_font_size_override("font_size", 20)
	cue.add_theme_color_override("font_color", colour)
	cue.add_theme_constant_override("outline_size", 7)
	cue.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
	cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var viewport_width := get_viewport_rect().size.x
	var width := minf(420.0, viewport_width - 16.0)
	cue.clip_text = true
	cue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cue.max_lines_visible = 2
	cue.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	cue.size = Vector2(width, 66.0)
	if key == "death_save":
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(0.1, 0.065, 0.13, 0.97)
		frame.border_color = colour
		frame.set_border_width_all(3)
		frame.set_corner_radius_all(12)
		frame.set_content_margin_all(7)
		cue.add_theme_stylebox_override("normal", frame)
		cue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cue.size.y = 82
	cue.position = Vector2(clampf(at.x - width * 0.5, 8.0, viewport_width - width - 8.0), at.y)
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cue)
	if not key.is_empty():
		_combat_cues[key] = cue
		cue.tree_exiting.connect(func():
			if _combat_cues.get(key) == cue:
				_combat_cues.erase(key)
		)
	var tween := cue.create_tween().set_ignore_time_scale(true)
	tween.tween_interval(save_read_time() if key == "death_save" else (3.0 if Sfx.long_cues else 1.8))
	tween.tween_property(cue, "modulate:a", 0.0, 0.28)
	tween.tween_callback(cue.queue_free)


## Draws a thin path from the source to the actual recipient.
func combat_trace(from: Vector2, to: Vector2, colour: Color) -> void:
	var line := Line2D.new()
	line.width = 5.0
	line.default_color = colour
	line.antialiased = true
	line.points = PackedVector2Array([from, from])
	add_child(line)
	var tween := create_tween()
	tween.tween_method(func(t: float): line.set_point_position(1, from.lerp(to, t)), 0.0, 1.0, 0.16)
	tween.tween_property(line, "modulate:a", 0.0, 0.18)
	tween.tween_callback(line.queue_free)
