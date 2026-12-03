class_name Die3D
extends Control
# A die rolling in 3D inside the 2D arena (docs/GDD.md §9.3): its own SubViewport with the toon look of the
# characters, the silhouette outline in 2D on top, and the numbers on its faces. The result is decided before
# it rolls; the die spins and then settles with that face towards the camera (docs/INTERFAZ.md §3.4).

signal stopped

const SIZE := 124.0
const SPIN_TIME := 0.42
const SETTLE_TIME := 0.24
var font: Font
var _view: SubViewport
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _rect: TextureRect
var _spin := Vector3.ZERO
var _faces := {}            # number -> {"n": normal, "u": up} in the mesh's own space
var _labels: Array[Label3D] = []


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
	_number_faces()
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
	modulate.a = 0.0


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _find_mesh(c)
		if m:
			return m
	return null


## The twenty big faces of whatever d20 mesh came from Blender (the bevel adds small ones): triangles grouped
## by normal, the twenty groups with most area. Opposite faces add up to 21, as on a real d20.
func _number_faces() -> void:
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(_mesh.mesh, 0)
	var groups := {}
	for f in mdt.get_face_count():
		var a := mdt.get_vertex(mdt.get_face_vertex(f, 0))
		var b := mdt.get_vertex(mdt.get_face_vertex(f, 1))
		var c := mdt.get_vertex(mdt.get_face_vertex(f, 2))
		var cr := (b - a).cross(c - a)
		var area := cr.length() * 0.5
		if area <= 0.0:
			continue
		var n := cr.normalized()
		# Godot's front faces wind clockwise, so this cross product can point inwards: on a convex die centred
		# on the origin the outward normal goes the same way as the face's centre (labels inside never showed).
		if n.dot((a + b + c) / 3.0) < 0.0:
			n = -n
		var k := Vector3i(roundi(n.x * 20), roundi(n.y * 20), roundi(n.z * 20))
		if not groups.has(k):
			groups[k] = {"area": 0.0, "n": Vector3.ZERO, "c": Vector3.ZERO, "far": a}
		var g: Dictionary = groups[k]
		g.area += area
		g.n += n * area
		g.c += (a + b + c) / 3.0 * area
	var big := groups.values()
	big.sort_custom(func(x, y): return x.area > y.area)
	big = big.slice(0, 20)
	var used := {}
	var next := 1
	for i in big.size():
		if used.has(i):
			continue
		var opp := -1
		var best := 1.0
		for j in big.size():
			if j != i and not used.has(j):
				var d: float = big[i].n.normalized().dot(big[j].n.normalized())
				if d < best:
					best = d
					opp = j
		used[i] = next
		if opp >= 0:
			used[opp] = 21 - next
		next += 1
	for i in big.size():
		var g: Dictionary = big[i]
		var n: Vector3 = g.n.normalized()
		var centre: Vector3 = g.c / g.area
		# A stable "up" on the face: towards the mesh's +Y projected on it (or +X when the face is flat to Y).
		var ref := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var up := (ref - n * n.dot(ref)).normalized()
		var number: int = used[i]
		_faces[number] = {"n": n, "u": up}
		var l := Label3D.new()
		l.text = str(number) + ("." if number == 6 or number == 9 else "")
		if font:
			l.font = font
		l.font_size = 76
		l.pixel_size = 0.0052
		l.outline_size = 10
		l.modulate = Color(1, 0.98, 0.92)
		l.outline_modulate = Color(0.12, 0.07, 0.05)
		l.shaded = false
		l.double_sided = false
		l.basis = Basis(up.cross(n), up, n)
		l.position = centre + n * 0.012
		_mesh.add_child(l)
		_labels.append(l)


## The rotation that puts face `number` towards the camera, upright.
func _settled(number: int) -> Quaternion:
	var f: Dictionary = _faces.get(number, _faces.get(20))
	var n: Vector3 = f.n
	var u: Vector3 = f.u
	return Basis(u.cross(n), u, n).transposed().get_rotation_quaternion()


## Rolls and stops on `result`. Gold for 20s, grey for 1s.
func roll(result: int, colour: Color, fx: Fx = null) -> void:
	_mat.set_shader_parameter("base_color", colour)
	modulate = Color.WHITE
	scale = Vector2.ONE * 0.35
	_spin = Vector3(randf_range(14, 20), randf_range(10, 16), randf_range(-6, 6))
	var start := position
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Two small bounces while it spins.
	tw.parallel().tween_method(func(t: float): position = start + Vector2(0, -absf(sin(t * PI * 2.0)) * 36 * (1.0 - t)), 0.0, 1.0, SPIN_TIME + SETTLE_TIME)
	await get_tree().create_timer(SPIN_TIME).timeout
	_spin = Vector3.ZERO
	var from := _mesh.quaternion
	var to := _settled(result)
	var settle := create_tween()
	settle.tween_method(func(t: float): _mesh.quaternion = from.slerp(to, t), 0.0, 1.0, SETTLE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await settle.finished
	position = start
	if result == 20:
		_mat.set_shader_parameter("base_color", Color(1.0, 0.84, 0.2))
		var pop := create_tween()
		pop.tween_property(self, "scale", Vector2.ONE * 1.25, 0.1)
		pop.tween_property(self, "scale", Vector2.ONE, 0.18)
		if fx:
			fx.burst(global_position + size / 2, Color(1, 0.85, 0.3), 30, 380.0, 0.7)
	elif result == 1:
		_mat.set_shader_parameter("base_color", Color(0.55, 0.53, 0.58))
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
