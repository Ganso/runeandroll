extends Node2D
# P0 proof of concept (docs/GDD.md §12): the combat screen with the pipeline's real character. Ulf from
# Blender frames with the silhouette outline drawn by a shader, a 3D d20 with the same look, and a loop
# that fakes the fight: three swords line up on the board, Ulf attacks and the die rolls; the enemy's
# initiative bar fills in a six-second round and he takes the hit. Nothing here decides anything: the real
# rules come in P1. The gems are provisional vector shapes.
#
#   godot --path . -- [--captura=<png> --segundos=<s>]

const W := 720
const H := 1280
const CELL := 80
const BOARD := Vector2(40, 64)
const ARENA_TOP := 784.0
const FPS := 12.0
const ROUND := 6.0
const KINDS := ["espada", "escudo", "pocion", "mana", "oro", "estrella"]
const ANIMS := {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false}
# Provisional strings: they move to textos/ with P1.
const TXT := {"enemigo": "Goblin", "pg": "PG", "mana": "Maná", "furia": "Furia · 4", "temerario": "Temerario",
		"impacto": "d20 (%d) + 5 = %d contra CA 15 → impacto", "fallo": "d20 (%d) + 5 = %d contra CA 15 → falla",
		"ataque_enemigo": "Goblin: d20 (%d) + 4 = %d contra CA 13 → impacto", "pie": "Rune & Roll · prueba de concepto P0"}

var rng := RandomNumberGenerator.new()
var hero: AnimatedSprite2D
var gems := {}
var die_view: SubViewport
var die: MeshInstance3D
var die_rect: TextureRect
var die_label: Label
var log_label: Label
var bar_fill: ColorRect
var enemy_hp := 7
var hp_label: Label
var initiative := 0.0
var busy := false
var next_attack := 2.2
var next_blink := 3.0
var capture_path := ""
var capture_at := 0.0
var clock := 0.0


func _ready() -> void:
	rng.seed = 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			capture_path = a.get_slice("=", 1)
		elif a.begins_with("--segundos="):
			capture_at = float(a.get_slice("=", 1))
	_build_backdrop()
	_build_board()
	_build_runes()
	_build_enemy()
	_build_hero()
	_build_die()
	log_label = _label("", Vector2(330, ARENA_TOP + 100), 19, Color(0.16, 0.12, 0.2))
	_label(TXT["pie"], Vector2(W - 330, H - 30), 16, Color(0.16, 0.12, 0.2, 0.6))


# --- Building ------------------------------------------------------------------------------------------

func _label(text: String, pos: Vector2, size: int, colour: Color, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.035, 0.065))
	add_child(l)
	return l


func _rect(pos: Vector2, size: Vector2, colour: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = colour
	add_child(r)
	return r


func _build_backdrop() -> void:
	_rect(Vector2.ZERO, Vector2(W, ARENA_TOP), Color(0.14, 0.11, 0.19))
	# The arena's placeholder backdrop: sky to meadow. The real one comes from the pipeline (§9.3).
	var g := Gradient.new()
	g.set_color(0, Color(0.78, 0.89, 0.93))
	g.set_color(1, Color(0.55, 0.74, 0.47))
	g.add_point(0.55, Color(0.83, 0.9, 0.78))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = tex
	sky.position = Vector2(0, ARENA_TOP)
	sky.size = Vector2(W, H - ARENA_TOP)
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(sky)
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 120, sin(a) * 22))
	shadow.polygon = pts
	shadow.color = Color(0.2, 0.25, 0.15, 0.35)
	shadow.position = Vector2(205, H - 32)
	add_child(shadow)


func _build_board() -> void:
	_rect(BOARD - Vector2(8, 8), Vector2(CELL * 8 + 16, CELL * 8 + 16), Color(0.23, 0.18, 0.29))
	for r in 8:
		for c in 8:
			var shade := 0.06 if (r + c) % 2 == 0 else 0.11
			_rect(BOARD + Vector2(c, r) * CELL, Vector2(CELL, CELL), Color(1, 1, 1, shade))
			var s := Sprite2D.new()
			var kind: String = KINDS[rng.randi() % KINDS.size()]
			if r == 7 and c >= 2 and c <= 4:
				kind = "espada"      # the row the loop "matches"
			s.texture = load("res://assets/gemas_provisionales/%s.svg" % kind)
			s.scale = Vector2.ONE * (CELL - 14) / 128.0
			s.position = BOARD + Vector2(c + 0.5, r + 0.5) * CELL
			add_child(s)
			gems[Vector2i(c, r)] = s
	_label("%s 14/14" % TXT["pg"], Vector2(40, 30), 20, Color(1, 0.6, 0.55), 4)
	_label("%s ◆◆◆◇◇" % TXT["mana"], Vector2(250, 30), 20, Color(0.75, 0.62, 1.0), 4)


func _build_runes() -> void:
	var x := 40.0
	for t in [TXT["furia"], TXT["temerario"]]:
		_rect(Vector2(x, 712), Vector2(160, 48), Color(0.54, 0.36, 0.84) if x < 100 else Color(0.36, 0.3, 0.43))
		_label(t, Vector2(x + 18, 722), 20, Color(1, 0.97, 0.9))
		x += 176


func _build_enemy() -> void:
	_label(TXT["enemigo"], Vector2(470, ARENA_TOP + 24), 24, Color(0.16, 0.12, 0.2))
	hp_label = _label("7/7", Vector2(640, ARENA_TOP + 24), 22, Color(0.16, 0.12, 0.2))
	_rect(Vector2(470, ARENA_TOP + 62), Vector2(220, 16), Color(1, 1, 1, 0.8))
	bar_fill = _rect(Vector2(470, ARENA_TOP + 62), Vector2(0, 16), Color(0.91, 0.69, 0.13))


func _build_hero() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in ANIMS:
		frames.add_animation(anim)
		frames.set_animation_speed(anim, FPS)
		frames.set_animation_loop(anim, ANIMS[anim])
		var i := 1
		while ResourceLoader.exists("res://assets/personajes/ulf/%s/%02d.png" % [anim, i]):
			frames.add_frame(anim, load("res://assets/personajes/ulf/%s/%02d.png" % [anim, i]))
			i += 1
	hero = AnimatedSprite2D.new()
	hero.sprite_frames = frames
	hero.centered = false
	hero.scale = Vector2.ONE * 0.62
	hero.position = Vector2(-40, H - 30 - 821 * 0.62)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/contorno_silueta.gdshader")
	mat.set_shader_parameter("width", 11.0)
	hero.material = mat
	add_child(hero)
	hero.animation_looped.connect(_on_hero_looped)
	hero.animation_finished.connect(_on_hero_finished)
	hero.play("reposo")


func _build_die() -> void:
	die_view = SubViewport.new()
	die_view.size = Vector2i(256, 256)
	die_view.transparent_bg = true
	die_view.own_world_3d = true
	add_child(die_view)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 5.0)
	cam.fov = 36
	die_view.add_child(cam)
	var scene: PackedScene = load("res://assets/dados/d20.glb")
	var root := scene.instantiate()
	die_view.add_child(root)
	die = _find_mesh(root)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_dado.gdshader")
	die.material_override = m
	die_rect = TextureRect.new()
	die_rect.texture = die_view.get_texture()
	die_rect.position = Vector2(400, ARENA_TOP + 150)
	die_rect.size = Vector2(120, 120)
	die_rect.pivot_offset = Vector2(60, 60)
	die_rect.stretch_mode = TextureRect.STRETCH_SCALE
	var outline := ShaderMaterial.new()
	outline.shader = load("res://shaders/contorno_silueta.gdshader")
	outline.set_shader_parameter("width", 7.0)
	die_rect.material = outline
	die_rect.modulate.a = 0.0
	add_child(die_rect)
	die_label = _label("", Vector2(440, ARENA_TOP + 182), 40, Color(0.16, 0.12, 0.2))
	die_label.add_theme_color_override("font_color", Color(1, 0.98, 0.9))
	die_label.add_theme_constant_override("outline_size", 12)
	die_label.add_theme_color_override("font_outline_color", Color(0.05, 0.035, 0.065))


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _find_mesh(c)
		if m:
			return m
	return null


# --- The fake fight --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	clock += delta
	if capture_path != "" and clock >= capture_at:
		get_viewport().get_texture().get_image().save_png(capture_path)
		capture_path = ""
		get_tree().quit()
	if not busy:
		initiative += delta / ROUND
		next_attack -= delta
		if next_attack <= 0.0:
			_hero_turn()
		elif initiative >= 1.0:
			_enemy_turn()
	bar_fill.size.x = 220.0 * clamp(initiative, 0.0, 1.0)
	if die_rect.modulate.a > 0.0:
		die.rotate_x(delta * die.get_meta("spin", 0.0))
		die.rotate_y(delta * die.get_meta("spin", 0.0) * 0.7)


func _hero_turn() -> void:
	busy = true
	var row: Array = []
	for c in range(2, 5):
		row.append(gems[Vector2i(c, 7)])
	var t := create_tween()
	for g in row:
		t.parallel().tween_property(g, "scale", g.scale * 1.35, 0.12)
	for g in row:
		t.parallel().tween_property(g, "modulate:a", 0.0, 0.18).set_delay(0.12)
	await t.finished
	hero.play("ataque")
	var roll := rng.randi_range(4, 20)
	await _roll_die(roll)
	var total := roll + 5
	log_label.text = TXT["impacto"] % [roll, total] if total >= 15 else TXT["fallo"] % [roll, total]
	if total >= 15:
		var dmg := rng.randi_range(4, 15)
		_popup(str(dmg), Vector2(600, ARENA_TOP + 150), Color(1, 0.85, 0.3))
		enemy_hp = max(0, enemy_hp - dmg)
		if enemy_hp == 0:
			enemy_hp = 7
		hp_label.text = "%d/7" % enemy_hp
	# The swords come back: in the real board they fall from above (P1).
	for g in row:
		g.modulate.a = 1.0
		g.scale = Vector2.ONE * (CELL - 14) / 128.0
	next_attack = rng.randf_range(2.2, 3.4)
	busy = false


func _enemy_turn() -> void:
	busy = true
	var roll := rng.randi_range(8, 18)
	await _roll_die(roll, Color(0.9, 0.42, 0.36))
	log_label.text = TXT["ataque_enemigo"] % [roll, roll + 4]
	hero.play("golpe")
	_popup("-4", Vector2(170, ARENA_TOP + 120), Color(1, 0.4, 0.35))
	var flash := create_tween()
	flash.tween_property(hero, "modulate", Color(1.6, 0.7, 0.7), 0.06)
	flash.tween_property(hero, "modulate", Color.WHITE, 0.25)
	initiative = 0.0
	busy = false


func _roll_die(result: int, colour := Color(0.96, 0.78, 0.24)) -> void:
	(die.material_override as ShaderMaterial).set_shader_parameter("base_color", colour)
	die.set_meta("spin", 16.0)
	die_label.text = ""
	die_rect.modulate.a = 1.0
	die_rect.scale = Vector2.ONE * 0.4
	var t := create_tween()
	t.tween_property(die_rect, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float): die.set_meta("spin", v), 16.0, 0.0, 0.45)
	await t.finished
	die_label.text = str(result)
	die_label.position = Vector2(460 - 12 * str(result).length(), ARENA_TOP + 182)
	var hide := create_tween()
	hide.tween_interval(0.9)
	hide.tween_property(die_rect, "modulate:a", 0.0, 0.25)
	hide.parallel().tween_property(die_label, "modulate:a", 0.0, 0.25)
	hide.tween_callback(func(): die_label.modulate.a = 1.0; die_label.text = "")


func _popup(text: String, pos: Vector2, colour: Color) -> void:
	var l := _label(text, pos, 52, colour, 12)
	var t := create_tween()
	t.tween_property(l, "position:y", pos.y - 70, 0.7).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	t.tween_callback(l.queue_free)


# --- Idle and blinks ----------------------------------------------------------------------------------------

func _on_hero_looped() -> void:
	if hero.animation != "reposo":
		return
	next_blink -= 16.0 / FPS
	if next_blink <= 0.0:
		next_blink = rng.randf_range(2.5, 5.0)
		hero.play("reposo_parpadeo")


func _on_hero_finished() -> void:
	hero.play("reposo")
