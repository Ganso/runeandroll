class_name Die3D
extends Control
# A die rolling in 3D inside the 2D arena (docs/GDD.md §9.3): its own SubViewport with the toon look of the
# characters, the silhouette outline in 2D on top. The result is decided before it rolls; the die only shows
# it. Until the faces carry their numbers, the number pops over the die when it stops.

signal stopped

const SIZE := 112.0
var _view: SubViewport
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _rect: TextureRect
var _number: Label
var _spin := Vector3.ZERO


func _ready() -> void:
	size = Vector2(SIZE, SIZE)
	pivot_offset = size / 2
	_view = SubViewport.new()
	_view.size = Vector2i(256, 256)
	_view.transparent_bg = true
	_view.own_world_3d = true
	add_child(_view)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 5.0)
	cam.fov = 34
	_view.add_child(cam)
	var root: Node = (load("res://assets/dados/d20.glb") as PackedScene).instantiate()
	_view.add_child(root)
	_mesh = _find_mesh(root)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/toon_dado.gdshader")
	_mesh.material_override = _mat
	_rect = TextureRect.new()
	_rect.texture = _view.get_texture()
	# Without this the rect keeps the viewport's 256 px and the die came out twice its size.
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.size = size
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	var outline := ShaderMaterial.new()
	outline.shader = load("res://shaders/contorno_silueta.gdshader")
	outline.set_shader_parameter("width", 7.0)
	_rect.material = outline
	add_child(_rect)
	_number = Label.new()
	_number.add_theme_font_size_override("font_size", 50)
	_number.add_theme_color_override("font_color", Color(1, 0.98, 0.92))
	_number.add_theme_constant_override("outline_size", 14)
	_number.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.size = size
	_number.pivot_offset = size / 2
	add_child(_number)
	modulate.a = 0.0


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _find_mesh(c)
		if m:
			return m
	return null


## Rolls and stops on `result`. Gold for 20s, cracked grey for 1s.
func roll(result: int, colour: Color, fx: Fx = null) -> void:
	_mat.set_shader_parameter("base_color", colour)
	_number.text = ""
	modulate = Color.WHITE
	scale = Vector2.ONE * 0.35
	_spin = Vector3(randf_range(14, 20), randf_range(10, 16), randf_range(-6, 6))
	var start := position
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Two small bounces while it spins down.
	tw.parallel().tween_method(func(t: float): position = start + Vector2(0, -abs(sin(t * PI * 2.0)) * 36 * (1.0 - t)), 0.0, 1.0, 0.6)
	tw.parallel().tween_method(func(t: float): _spin = _spin.normalized() * 18.0 * (1.0 - t), 0.0, 1.0, 0.6)
	await tw.finished
	position = start
	_spin = Vector3.ZERO
	_number.text = str(result)
	_number.scale = Vector2.ONE * 0.4
	var pop := create_tween()
	pop.tween_property(_number, "scale", Vector2.ONE * (1.25 if result == 20 else 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if result == 20:
		_mat.set_shader_parameter("base_color", Color(1.0, 0.84, 0.2))
		_number.add_theme_color_override("font_color", Color(1, 0.9, 0.35))
		if fx:
			fx.burst(global_position + size / 2, Color(1, 0.85, 0.3), 30, 380.0, 0.7)
	elif result == 1:
		_mat.set_shader_parameter("base_color", Color(0.55, 0.53, 0.58))
		_number.add_theme_color_override("font_color", Color(0.75, 0.72, 0.78))
	else:
		_number.add_theme_color_override("font_color", Color(1, 0.98, 0.92))
	stopped.emit()


func fade(after := 0.8) -> void:
	var tw := create_tween()
	tw.tween_interval(after)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)


func _process(delta: float) -> void:
	if _spin != Vector3.ZERO:
		_mesh.rotate_x(_spin.x * delta)
		_mesh.rotate_y(_spin.y * delta)
		_mesh.rotate_z(_spin.z * delta)
