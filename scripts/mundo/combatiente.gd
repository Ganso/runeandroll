class_name Combatant
extends Node2D
# One fighter on the arena (docs/INTERFAZ.md §3): the animated sprite from the Blender frames, the silhouette
# outline (gold when targeted), and for enemies the plate over the head: HP bar with its lagging ghost, the
# initiative ring around the intent icon. The node's position is the point between the feet on the ground.

signal impact     # the frame where the attack lands (the game times its number and spark on it)

const OUTLINE := preload("res://shaders/contorno_silueta.gdshader")
const INK := Color(0.05, 0.035, 0.065)
const GOLD := Color(1.0, 0.78, 0.2)

const FLOOR_REFLECTION := preload("res://shaders/reflejo_suelo.gdshader")

var sprite: AnimatedSprite2D
var _reflection: Sprite2D
var _reflection_surface := ""
var _reflection_contacts: Dictionary = {}
const REFLECTION_LIFT := 0.14
var feet := Vector2.ZERO        # feet point inside the frame (texels), from the idle frame's used rect
var body_height := 1.0          # idle figure height in texels
var hp := 7
var hp_max := 7
var initiative := 0.0
var intent := "ataque"         # the icon in assets/ui/intencion_<intent>.png
var is_enemy := false
var targeted := false
var impact_frame := {"ataque": 17}
var _impact_emitted := false
var plate_lift := 0.0
const PLATE_SIZE := Vector2(166, 50)     # the plate with its initiative ring, for the layout pass

var _plate: Control
var _hp_bar: ColorRect
var _hp_ghost: ColorRect
var _hp_text: Label
var _mark_badge: Label
var _ring: Control
var _intent_label: TextureRect
var _chevron: Control
var _mat: ShaderMaterial


func setup(folder: String, anims: Dictionary, height_px: float, enemy: bool, flip := false) -> void:
	_reflection_contacts.clear()
	if is_instance_valid(sprite):
		remove_child(sprite)
		sprite.queue_free()
		sprite = null
	if is_instance_valid(_plate):
		remove_child(_plate)
		_plate.queue_free()
		_plate = null
	is_enemy = enemy
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in anims:
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 24.0 if anim == "ataque" else 12.0)
		frames.set_animation_loop(anim, anims[anim])
		var i := 1
		while ResourceLoader.exists("%s/%s/%02d.png" % [folder, anim, i]):
			frames.add_frame(anim, load("%s/%s/%02d.png" % [folder, anim, i]))
			i += 1
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.flip_h = flip
	var first: Texture2D = frames.get_frame_texture("reposo", 0)
	var used := first.get_image().get_used_rect()
	body_height = used.size.y
	feet = Vector2(used.position.x + used.size.x * 0.5, used.end.y)
	if flip:
		feet.x = first.get_width() - feet.x
	var k := height_px / body_height
	sprite.scale = Vector2.ONE * k
	sprite.position = -feet * k
	_mat = ShaderMaterial.new()
	_mat.shader = OUTLINE
	_mat.set_shader_parameter("width", clamp(2.4 / k, 3.0, 11.0))
	_mat.set_shader_parameter("outline_color", INK)
	sprite.material = _mat
	add_child(sprite)
	sprite.frame_changed.connect(_on_frame)
	# Every one-shot goes back to the idle, except dying: the body stays down.
	sprite.animation_finished.connect(_on_finished)
	sprite.play("reposo")
	sprite.frame = randi() % sprite.sprite_frames.get_frame_count("reposo")
	if enemy:
		_build_plate(height_px)


func head_point() -> Vector2:
	return global_position + Vector2(0, -body_height * sprite.scale.y)


func chest_point() -> Vector2:
	return global_position + Vector2(0, -body_height * sprite.scale.y * 0.62)


func play(anim: String) -> void:
	_impact_emitted = false
	sprite.stop()
	sprite.play(anim)
	sprite.frame = 0


func _on_finished() -> void:
	if impact_frame.has(sprite.animation) and not _impact_emitted:
		_impact_emitted = true
		impact.emit()
	# Dying and celebrating hold their last frame; every other one-shot goes back to the idle.
	if sprite.animation != "muerte" and sprite.animation != "victoria":
		sprite.play("reposo")


func _on_frame() -> void:
	var target_f: int = impact_frame.get(sprite.animation, -1)
	if target_f >= 0 and not _impact_emitted and sprite.frame >= target_f:
		_impact_emitted = true
		impact.emit()


func flash(colour := Color(3, 3, 3)) -> void:
	if not Sfx.flashes_enabled:
		return
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", colour, 0.04)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.16)


func knockback(px: float) -> void:
	var base := sprite.position
	var tw := create_tween()
	tw.tween_property(sprite, "position", base + Vector2(px, 0), 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position", base, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The plate's top-left corner in the parent's coordinates (the arena): the layout pass decides it.
func place_plate(top_left: Vector2) -> void:
	if _plate:
		_plate.position = top_left - position


func default_plate() -> Vector2:
	return position + Vector2(-78, -body_height * sprite.scale.y - 70)


func set_targeted(on: bool) -> void:
	targeted = on
	_mat.set_shader_parameter("outline_color", GOLD if on else INK)
	if _chevron:
		_chevron.visible = on


func damage(amount: int) -> void:
	hp = max(0, hp - amount)
	_update_hp(true)


# --- Plate ------------------------------------------------------------------------------------------------

func _build_plate(height_px: float) -> void:
	_plate = Control.new()
	_plate.position = Vector2(-78, -height_px - 74)
	add_child(_plate)
	var back := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.1, 0.17, 0.88)
	sb.set_corner_radius_all(12)
	sb.border_color = Color(0.95, 0.86, 0.66, 0.9)
	sb.set_border_width_all(2)
	back.add_theme_stylebox_override("panel", sb)
	back.position = Vector2(0, 8)
	back.size = Vector2(116, 34)
	_plate.add_child(back)
	_hp_ghost = ColorRect.new()
	_hp_ghost.color = Color(1, 0.92, 0.75)
	_hp_ghost.position = Vector2(10, 16)
	_hp_ghost.size = Vector2(96, 12)
	_plate.add_child(_hp_ghost)
	_hp_bar = ColorRect.new()
	_hp_bar.color = Color(0.82, 0.2, 0.22)
	_hp_bar.position = Vector2(10, 16)
	_hp_bar.size = Vector2(96, 12)
	_plate.add_child(_hp_bar)
	_hp_text = Label.new()
	_hp_text.add_theme_font_size_override("font_size", 13)
	_hp_text.add_theme_color_override("font_color", Color(1, 1, 1))
	_hp_text.add_theme_constant_override("outline_size", 4)
	_hp_text.add_theme_color_override("font_outline_color", Color(0.2, 0.05, 0.06))
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.size = Vector2(96, 16)
	_hp_text.position = Vector2(10, 13)
	_plate.add_child(_hp_text)
	_mark_badge = Label.new()
	_mark_badge.add_theme_font_size_override("font_size", 14)
	_mark_badge.add_theme_color_override("font_color", Color(0.82, 1.0, 0.86))
	var mark_style := StyleBoxFlat.new()
	mark_style.bg_color = Color(0.07, 0.22, 0.16, 0.98)
	mark_style.border_color = Color(0.52, 0.92, 0.61)
	mark_style.set_border_width_all(1)
	mark_style.set_corner_radius_all(7)
	_mark_badge.add_theme_stylebox_override("normal", mark_style)
	_mark_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mark_badge.position = Vector2(5, 36)
	_mark_badge.size = Vector2(106, 19)
	_mark_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark_badge.hide()
	_plate.add_child(_mark_badge)
	_ring = Control.new()
	_ring.position = Vector2(138, 25)
	_ring.draw.connect(_draw_ring)
	_plate.add_child(_ring)
	# The intent icon sits inside the initiative ring (assets/ui/intencion_*.png).
	_intent_label = TextureRect.new()
	var intent_path := "res://assets/ui/intencion_%s.png" % intent
	if intent == "spell":
		intent_path = "res://assets/ui/intencion_%s.png" % get_meta("enemy_id","spell")
	_intent_label.texture = load(intent_path if ResourceLoader.exists(intent_path) else "res://assets/ui/intencion_ataque.png")
	_intent_label.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intent_label.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intent_label.size = Vector2(40, 40)
	_intent_label.position = Vector2(118, 5)
	_intent_label.pivot_offset = Vector2(20, 20)
	_plate.add_child(_intent_label)
	_chevron = Control.new()
	_chevron.position = Vector2(58, -10)
	_chevron.visible = false
	_chevron.draw.connect(_draw_chevron)
	_plate.add_child(_chevron)
	_update_hp(false)


func _draw_chevron() -> void:
	var pts := PackedVector2Array([Vector2(-12, -10), Vector2(12, -10), Vector2(0, 8)])
	_chevron.draw_colored_polygon(pts, GOLD)
	var closed := PackedVector2Array([pts[0], pts[1], pts[2], pts[0]])
	_chevron.draw_polyline(closed, INK, 3.0, true)


func _draw_ring() -> void:
	var r := 22.0
	_ring.draw_circle(Vector2.ZERO, r + 3, Color(0.13, 0.1, 0.17, 0.95))
	_ring.draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1, 1, 1, 0.18), 5.0, true)
	var hot := initiative >= 0.75
	var c := Color(0.96, 0.3, 0.25) if hot else Color(0.98, 0.78, 0.25)
	_ring.draw_arc(Vector2.ZERO, r, -PI / 2, -PI / 2 + TAU * clamp(initiative, 0.0, 1.0), 40, c, 5.0, true)


func set_mark_turns(turns: int) -> void:
	if not is_instance_valid(_mark_badge):
		return
	_mark_badge.text = I18n.pick("Presa · %d", "Mark · %d") % turns
	_mark_badge.visible = turns > 0


func set_river_protection(value: int) -> void:
	set_meta("river_guard", value)
	if is_instance_valid(_hp_text):
		_refresh_hp_text()


func _refresh_hp_text() -> void:
	var protection := int(get_meta("river_guard", 0))
	_hp_text.text = "%d/%d" % [hp, hp_max]
	if protection > 0:
		_hp_text.text += " · +%d" % protection
	_hp_text.add_theme_color_override("font_color", Color.WHEAT if protection > 0 else Color.WHITE)


func _update_hp(animate: bool) -> void:
	var w := 96.0 * float(hp) / hp_max
	_refresh_hp_text()
	_hp_bar.size.x = w
	if animate:
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(_hp_ghost, "size:x", w, 0.4).set_ease(Tween.EASE_OUT)
	else:
		_hp_ghost.size.x = w


func set_reflection_surface(surface: String) -> void:
	_reflection_surface = surface
	var shadow := get_meta("shadow", null) as Polygon2D if has_meta("shadow") else null
	if is_instance_valid(shadow):
		shadow.self_modulate.a = 1.0 if surface.is_empty() else 0.0
	if _reflection != null:
		_reflection.visible = not surface.is_empty()


func _update_reflection() -> void:
	if _reflection_surface.is_empty() or not is_instance_valid(sprite):
		return
	if _reflection == null:
		_reflection = Sprite2D.new()
		_reflection.centered = false
		var material := ShaderMaterial.new()
		material.shader = FLOOR_REFLECTION
		_reflection.material = material
		add_child(_reflection)
		move_child(_reflection, 0)
	var frames := sprite.sprite_frames
	var count := frames.get_frame_count(sprite.animation)
	_reflection.visible = count > 0
	if count == 0:
		return
	var frame := frames.get_frame_texture(sprite.animation, mini(sprite.frame, count - 1))
	if frame == null:
		_reflection.visible = false
		return
	_reflection.texture = frame
	_reflection.flip_h = sprite.flip_h
	var compression := 0.46 if _reflection_surface == "water" else 0.65
	_reflection.scale = Vector2(sprite.scale.x, sprite.scale.y * compression)
	var padding := REFLECTION_LIFT + 0.012
	_reflection.position = Vector2(sprite.position.x, 1.0 - padding * frame.get_height() * sprite.scale.y)
	var shader := _reflection.material as ShaderMaterial
	shader.set_shader_parameter("foot_uv", feet.y / frame.get_height())
	shader.set_shader_parameter("compression", compression)
	shader.set_shader_parameter("padding_uv", padding / compression)
	shader.set_shader_parameter("contacts", _contacts_for_frame(frame))
	shader.set_shader_parameter("wave_amplitude", 0.016 if _reflection_surface == "water" else 0.0)
	shader.set_shader_parameter("strength", 0.46 if _reflection_surface == "water" else 0.36)
	shader.set_shader_parameter("surface_tint", Color(0.54, 0.82, 0.83) if _reflection_surface == "water" else Color(0.67, 0.71, 0.84))


# Read and smooth the silhouette around the feet once per animation frame.
func _contacts_for_frame(frame: Texture2D) -> ImageTexture:
	var key := frame.get_instance_id()
	if _reflection_contacts.has(key):
		return _reflection_contacts[key]
	var image := frame.get_image()
	if image.is_compressed():
		image.decompress()
	var width := image.get_width()
	var height := image.get_height()
	var bottom := clampi(roundi(feet.y), 1, height)
	var limit := maxi(0, bottom - floori(height * REFLECTION_LIFT))
	var strip := Image.create_empty(width, 1, false, Image.FORMAT_RF)
	var profile := PackedFloat32Array()
	profile.resize(width)
	for x in width:
		profile[x] = float(bottom) / height
		for y in range(bottom - 1, limit - 1, -1):
			if image.get_pixel(x, y).a >= 0.55:
				profile[x] = (float(y) + 0.5) / height
				break
	# Extend each footprint into adjacent empty columns before smoothing.
	# Falling back to the lowest foot at every gap creates vertical seams.
	var left := -1
	for x in width:
		if profile[x] >= float(bottom) / height - 0.00001:
			continue
		var right := x
		if left < 0:
			for j in range(0, right):
				profile[j] = profile[right]
		elif right > left + 1:
			for j in range(left + 1, right):
				profile[j] = lerpf(profile[left], profile[right], float(j - left) / (right - left))
		left = right
	if left >= 0:
		for x in range(left + 1, width):
			profile[x] = profile[left]
	# Keep the lowest neighbouring sole, so an ankle at the inner edge
	# cannot be mistaken for a higher point of contact.
	var sole_profile := profile.duplicate()
	var sole_radius := maxi(2, roundi(width * 0.075))
	for x in width:
		for j in range(maxi(0, x - sole_radius), mini(width, x + sole_radius + 1)):
			sole_profile[x] = maxf(sole_profile[x], profile[j])
	profile = sole_profile
	var radius := maxi(2, roundi(width * 0.035))
	var sum := 0.0
	for offset in range(-radius, radius + 1):
		sum += profile[clampi(offset, 0, width - 1)]
	for x in width:
		strip.set_pixel(x, 0, Color(sum / (radius * 2 + 1), 0, 0, 1))
		sum += profile[mini(x + radius + 1, width - 1)]
		sum -= profile[maxi(x - radius, 0)]
	var texture := ImageTexture.create_from_image(strip)
	_reflection_contacts[key] = texture
	return texture


func _process(_delta: float) -> void:
	_update_reflection()
	if not is_enemy:
		return
	_ring.queue_redraw()
	# Over three quarters the intent icon throbs: it is about to act.
	var s := 1.0 + (0.12 * sin(Time.get_ticks_msec() * 0.018) if initiative >= 0.75 else 0.0)
	_intent_label.scale = Vector2.ONE * s
	if _chevron.visible:
		_chevron.position.y = -10 + 4 * sin(Time.get_ticks_msec() * 0.008)
	# The plate stays where the layout put it (place_plate): still plates read calmer than plates that
	# bob with every breath, and the layout keeps them apart.
