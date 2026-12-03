extends Node2D
# The combat screen mock-up, second pass (docs/INTERFAZ.md): the real layout with enemy slots, header, rune
# strip and the effects catalogue. The fight is faked (P1 brings the rules and the real board): gems line up
# on their own, motes fly to where each action happens, Ulf strikes on his impact frame, enemies act when
# their initiative ring closes. Everything that looks like a rule here is a placeholder.
#
#   godot --path . -- [--enemigos=1..4] [--captura=<png> --segundos=<s>] [--semilla=<n>]

const W := 720.0
const SHINE := preload("res://shaders/brillo_gema.gdshader")
const POWER := preload("res://shaders/potenciador.gdshader")
const RUNES := {"furia": "res://assets/ui/runa_furia.png", "temerario": "res://assets/ui/runa_temerario.png", "vacia": "res://assets/ui/runa_vacia.png"}
const HEADER := 96.0
const CELL := 80.0
const BOARD_Y := 112.0
const BOARD_X := 40.0
const RUNES_Y := 770.0
const ARENA_Y := 862.0
const ROUND := 6.0
const KINDS := ["espada", "escudo", "pocion", "mana", "oro", "estrella"]
const COLOURS := {"espada": Color(0.92, 0.3, 0.25), "escudo": Color(0.3, 0.55, 0.95), "pocion": Color(0.3, 0.82, 0.42),
		"mana": Color(0.62, 0.4, 0.95), "oro": Color(1.0, 0.78, 0.2), "estrella": Color(0.95, 0.95, 1.0)}
const WEIGHTS := {"espada": 5, "escudo": 2, "pocion": 2, "mana": 2, "oro": 1, "estrella": 1}
# Enemy slots by count: (x fraction of the width, row: 0 front, 1 back). docs/INTERFAZ.md §3.2.
const SLOTS := {1: [[0.70, 0]], 2: [[0.62, 0], [0.86, 1]], 3: [[0.58, 0], [0.84, 0], [0.72, 1]],
		4: [[0.56, 0], [0.81, 0], [0.68, 1], [0.91, 1]]}
const HERO_MAX := 380.0     # on tall phones the hero stops growing: at 62 % of a 20:9 arena he filled it
# Provisional strings: they move to textos/ with P1.
const TXT := {"impacto": "Espada: d20 (%d) + 5 = %d contra CA 15 → impacto", "fallo": "Espada: d20 (%d) + 5 = %d contra CA 15 → falla",
		"critico": "Espada: d20 (20) → ¡crítico natural!", "enemigo": "Goblin: d20 (%d) + 4 = %d contra CA 13 → impacto",
		"cura": "Poción: 1d12 (%d) + 2 = %d PG", "guardia": "Escudo: guardia (%d cargas)", "falla_txt": "falla",
		"exclamaciones": ["¡Bien!", "¡Brutal!", "¡Imparable!"], "furia": "Furia", "temerario": "Temerario",
		"vacia": "·", "pie": "Rune & Roll · maqueta del combate", "victoria": "¡Victoria!", "furia_grito": "¡Furia!", "filo": "Filo: crítico automático, 2d12 (%d) + 3 + %d espadas = %d"}

var rng := RandomNumberGenerator.new()
var H := 1280.0
var fx: Fx
var arena: Node2D
var hero: Combatant
var enemies: Array[Combatant] = []
var target := 0
var dice: Die3D
var gems := {}
var gem_tex := {}
var log_label: Label
const HERO_HP := {"ulf": 14, "hildur": 12, "theobald": 8, "elowen": 11}
const HERO_ORDER := ["ulf", "hildur", "theobald", "elowen"]
var hero_id := "ulf"
var hp := 14
var hp_max := 14
var auto_play := false
var selected := Vector2i(-1, -1)
var sel_box: Panel
var drag_from := Vector2i(-1, -1)
var drag_start := Vector2.ZERO
var portrait_rect: TextureRect
var auto_label: Label
var hero_h := 320.0
var mana := 1
var gold := 37
var guard := 0
var hp_bar: ColorRect
var hp_ghost: ColorRect
var hp_text: Label
var mana_pips: Array[ColorRect] = []
var gold_label: Label
var rune_panels: Array[Panel] = []
var guard_bubble: Sprite2D
var busy := false
var next_move := 1.6
var clock := 0.0
var capture_path := ""
var capture_at := 0.0
var n_enemies := 3
var next_shine := 1.0
var serif: SystemFont           # numbers, shouts and names: a bold serif reads as a storybook
var rune_icons: Array[TextureRect] = []
var furia_left := 0             # attacks left with Furia's +2
var aura: Sprite2D
var celebrating := false
var filo := Vector2i(-1, -1)     # the board cell holding a Filo, waiting to be fired
var last_cells: Array[Vector2i] = []   # the cells of the line being resolved: a crit lights them up


func _ready() -> void:
	var seed := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			capture_path = a.get_slice("=", 1)
		elif a.begins_with("--segundos="):
			capture_at = float(a.get_slice("=", 1))
		elif a.begins_with("--enemigos="):
			n_enemies = clampi(int(a.get_slice("=", 1)), 1, 4)
		elif a.begins_with("--semilla="):
			seed = int(a.get_slice("=", 1))
		elif a.begins_with("--heroe="):
			var candidate := a.get_slice("=", 1).to_lower()
			if HERO_HP.has(candidate):
				hero_id = candidate
	hp_max = HERO_HP[hero_id]
	hp = hp_max
	auto_play = capture_path != ""
	rng.seed = seed
	seed(seed)
	H = get_viewport_rect().size.y
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif"])
	serif.font_weight = 800
	for k in KINDS:
		var real := "res://assets/gemas/%s.png" % k
		gem_tex[k] = load(real) if ResourceLoader.exists(real) else load("res://assets/gemas_provisionales/%s.svg" % k)
	_build_backdrop()
	arena = Node2D.new()
	add_child(arena)
	_build_arena()
	_build_board()
	_build_runes()
	_build_header()
	fx = Fx.new()
	fx.font = serif
	add_child(fx)
	# The bloom pass, over everything: a copy of the screen and a full-screen rect that adds the halo.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var bloom := ColorRect.new()
	bloom.size = Vector2(W, H)
	bloom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/brillo_pantalla.gdshader")
	bloom.material = bm
	add_child(bloom)


# --- Building -----------------------------------------------------------------------------------------------

func _label(parent: Node, text: String, pos: Vector2, size: int, colour: Color, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.07))
	parent.add_child(l)
	return l


func _panel(parent: Node, pos: Vector2, size: Vector2, bg: Color, border: Color, radius := 14, width := 3) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = size
	parent.add_child(p)
	return p


func _build_backdrop() -> void:
	# Top half: a deep plum, with the location's colour bleeding in from the arena.
	var g := Gradient.new()
	g.set_color(0, Color(0.13, 0.1, 0.18))
	g.set_color(1, Color(0.2, 0.17, 0.2))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = t
	r.size = Vector2(W, ARENA_Y)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(r)


func _build_arena() -> void:
	var bg_path := "res://assets/fondos/arena_musgoviejo.png"
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://assets/fondos/musgoviejo.png"
	if ResourceLoader.exists(bg_path):
		# The arena backdrop covers the arena, anchored to its bottom: the meadow in the lower part of the
		# picture is always under the fighters' feet, on 16:9 and 20:9 alike (usuario, 03-12-2026: everyone on
		# grass; before, Ulf stood on a tree's roots and the back row seemed to float). A clipping box keeps
		# it out of the board.
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(-20, ARENA_Y - 10)
		clip.size = Vector2(W + 40, H - ARENA_Y + 20)
		arena.add_child(clip)
		var tex: Texture2D = load(bg_path)
		var k := maxf(clip.size.x / tex.get_width(), clip.size.y / tex.get_height())
		var bg := TextureRect.new()
		bg.texture = tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.size = Vector2(tex.get_width(), tex.get_height()) * k
		bg.position = Vector2((clip.size.x - bg.size.x) * 0.5, clip.size.y - bg.size.y)
		clip.add_child(bg)
	else:
		var g := Gradient.new()
		g.set_color(0, Color(0.78, 0.89, 0.93))
		g.set_color(1, Color(0.5, 0.7, 0.42))
		g.add_point(0.5, Color(0.82, 0.9, 0.76))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_to = Vector2(0, 1)
		var r := TextureRect.new()
		r.texture = t
		r.position = Vector2(0, ARENA_Y)
		r.size = Vector2(W, H - ARENA_Y)
		r.stretch_mode = TextureRect.STRETCH_SCALE
		arena.add_child(r)
	var A := H - ARENA_Y
	var ground := H - 56.0
	hero_h = minf(A * 0.62, HERO_MAX)
	_shadow(Vector2(205, ground), hero_h * 0.42)
	hero = Combatant.new()
	arena.add_child(hero)
	hero.position = Vector2(205, ground)
	hero.setup("res://assets/personajes/%s" % hero_id, {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false, "victoria": false}, hero_h, false)
	hero.sprite.animation_looped.connect(_on_hero_looped)
	var gob := "res://assets/personajes/goblin"
	var have_goblin := ResourceLoader.exists(gob + "/reposo/01.png")
	var slots: Array = SLOTS[n_enemies]
	var order := range(slots.size())
	order.sort_custom(func(a, b): return slots[a][1] > slots[b][1])     # back row first: drawn behind
	enemies.resize(slots.size())
	for i in order:
		var row: int = slots[i][1]
		var k := 0.88 if row == 1 else 1.0
		var e := Combatant.new()
		var pos := Vector2(W * slots[i][0], ground - 64.0 * row)
		_shadow(pos, hero_h * 0.3 * k)
		arena.add_child(e)
		e.position = pos
		var h := hero_h * 0.62 * k
		e.intent = ["ataque", "escarcha", "telarana", "bomba"][i % 4]
		if have_goblin:
			e.setup(gob, {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false, "muerte": false}, h, true)
			e.impact_frame = {"ataque": 5}
			e.sprite.animation_looped.connect(_on_enemy_looped.bind(e))
		else:
			# Until the goblin comes out of the pipeline: Ulf, turned and tinted, holds the slot.
			e.setup("res://assets/personajes/ulf", {"reposo": true, "ataque": false, "golpe": false}, h, true, true)
			e.sprite.self_modulate = Color(0.55, 0.85, 0.45)
		e.initiative = rng.randf_range(0.0, 0.6)
		# Back-row plates go higher, so they never sit on the front row's.
		e.plate_lift = 46.0 * row
		enemies[i] = e
	enemies[0].set_targeted(true)
	_layout_plates()
	dice = Die3D.new()
	dice.font = serif
	arena.add_child(dice)
	dice.position = Vector2(318, ARENA_Y + A * 0.36)
	# The log ribbon at the top edge of the arena.
	var rib := _panel(arena, Vector2(14, ARENA_Y + 10), Vector2(W - 28, 40), Color(0.98, 0.94, 0.84, 0.88), Color(0.45, 0.33, 0.22), 10, 2)
	log_label = _label(rib, "", Vector2(14, 7), 19, Color(0.22, 0.15, 0.12))
	_label(arena, TXT["pie"], Vector2(W - 290, H - 28), 15, Color(1, 1, 1, 0.55))
	guard_bubble = Sprite2D.new()
	var bg2 := Gradient.new()
	bg2.set_color(0, Color(0.45, 0.7, 1.0, 0.0))
	bg2.set_color(1, Color(0.6, 0.85, 1.0, 0.0))
	bg2.add_point(0.82, Color(0.55, 0.8, 1.0, 0.12))
	bg2.add_point(0.94, Color(0.8, 0.93, 1.0, 0.75))
	var bt := GradientTexture2D.new()
	bt.gradient = bg2
	bt.fill = GradientTexture2D.FILL_RADIAL
	bt.fill_from = Vector2(0.5, 0.5)
	bt.fill_to = Vector2(1.0, 0.5)
	bt.width = 256
	bt.height = 256
	guard_bubble.texture = bt
	guard_bubble.scale = Vector2.ONE * hero_h / 230.0
	guard_bubble.position = Vector2(205, ground - hero_h * 0.5)
	guard_bubble.visible = false
	arena.add_child(guard_bubble)


func _layout_plates() -> void:
	# Plates over the heads, but inside the screen, under the log ribbon and never on top of each other
	# (docs/INTERFAZ.md §3.3): the 16:9 study had the back row's plates under the ribbon and the fourth one
	# cut at the right edge.
	var top := ARENA_Y + 58.0
	var placed: Array[Rect2] = []
	var order := enemies.duplicate()
	order.sort_custom(func(a, b): return a.position.y > b.position.y)      # front row first
	for e in order:
		var p: Vector2 = e.default_plate()
		p.x = clampf(p.x, 8.0, W - 8.0 - Combatant.PLATE_SIZE.x)
		p.y = maxf(p.y, top)
		var r := Rect2(p, Combatant.PLATE_SIZE)
		var tries := 0
		var ups := 0
		while tries < 12 and placed.any(func(o: Rect2): return o.grow(4).intersects(r)):
			# Up first, two steps at most (a plate far above its owner reads as someone else's), then
			# sideways towards the free side.
			if ups < 2 and r.position.y - 26 >= top:
				ups += 1
				r.position.y -= 26
			else:
				r.position.x = clampf(r.position.x + (40.0 if r.get_center().x > W * 0.7 else -40.0), 8.0, W - 8.0 - r.size.x)
			tries += 1
		placed.append(r)
		e.place_plate(r.position)


func _shadow(at: Vector2, rx: float) -> void:
	var s := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(Vector2(cos(a) * rx, sin(a) * rx * 0.18))
	s.polygon = pts
	s.color = Color(0.1, 0.14, 0.06, 0.35)
	s.position = at + Vector2(0, -4)
	arena.add_child(s)


func _build_board() -> void:
	_panel(self, Vector2(BOARD_X - 6, BOARD_Y - 6), Vector2(CELL * 8 + 12, CELL * 8 + 12), Color(0.16, 0.12, 0.2, 0.96), Color(0, 0, 0, 0), 10, 0)
	for r in 8:
		for c in 8:
			var cell := ColorRect.new()
			cell.position = Vector2(BOARD_X + c * CELL, BOARD_Y + r * CELL)
			cell.size = Vector2(CELL, CELL)
			cell.color = Color(1, 1, 1, 0.07 if (r + c) % 2 == 0 else 0.12)
			add_child(cell)
	for r in 8:
		for c in 8:
			var kind := _random_kind()
			while (c >= 2 and gems[Vector2i(c - 1, r)].get_meta("kind") == kind and gems[Vector2i(c - 2, r)].get_meta("kind") == kind) \
					or (r >= 2 and gems[Vector2i(c, r - 1)].get_meta("kind") == kind and gems[Vector2i(c, r - 2)].get_meta("kind") == kind):
				kind = _random_kind()
			_new_gem(Vector2i(c, r), kind, false)
	sel_box = _panel(self, Vector2.ZERO, Vector2(CELL - 6, CELL - 6), Color(1, 0.9, 0.4, 0.14), Color(1, 0.88, 0.35), 10, 3)
	sel_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_box.visible = false
	# The carved oak frame over the board's edge (assets/ui/marco_tablero.png, a nine-patch).
	var frame := NinePatchRect.new()
	frame.texture = load("res://assets/ui/marco_tablero.png")
	frame.patch_margin_left = 54
	frame.patch_margin_right = 54
	frame.patch_margin_top = 54
	frame.patch_margin_bottom = 54
	frame.draw_center = false
	var k := 0.72
	frame.scale = Vector2.ONE * k
	frame.position = Vector2(BOARD_X - 28, BOARD_Y - 28)
	frame.size = (Vector2(CELL * 8, CELL * 8) + Vector2(56, 56)) / k
	add_child(frame)


func _random_kind() -> String:
	var total := 0
	for k in WEIGHTS:
		total += WEIGHTS[k]
	var pick := rng.randi() % total
	for k in WEIGHTS:
		pick -= WEIGHTS[k]
		if pick < 0:
			return k
	return "espada"


func _cell_centre(c: Vector2i) -> Vector2:
	return Vector2(BOARD_X, BOARD_Y) + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func _new_gem(c: Vector2i, kind: String, falling: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = gem_tex[kind]
	var shine := ShaderMaterial.new()
	shine.shader = SHINE
	s.material = shine
	var base := (CELL - 10) / float(s.texture.get_width())
	s.set_meta("base", base)
	s.set_meta("kind", kind)
	s.scale = Vector2.ONE * base
	s.position = _cell_centre(c)
	add_child(s)
	gems[c] = s
	if falling:
		var land := s.position
		s.position = land - Vector2(0, CELL * (c.y + 1.5))
		s.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.03 * c.x)
		tw.tween_property(s, "modulate:a", 1.0, 0.08)
		tw.parallel().tween_property(s, "position", land, 0.28 + 0.03 * c.y).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# Squash on landing, then settle: the stretch-and-squash of Dulce Voltaje.
		tw.tween_property(s, "scale", Vector2(base * 1.18, base * 0.82), 0.05)
		tw.tween_property(s, "scale", Vector2.ONE * base, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return s


func _build_runes() -> void:
	var names := [TXT["furia"], TXT["temerario"], "", ""]
	var kinds := ["furia", "temerario", "vacia", "vacia"]
	for i in 4:
		var x := BOARD_X + i * 164.0
		var p := _panel(self, Vector2(x, RUNES_Y), Vector2(152, 72), Color(0.12, 0.09, 0.15, 0.85), Color(0.55, 0.45, 0.3, 0.8), 14, 2)
		var icon := TextureRect.new()
		icon.texture = load(RUNES[kinds[i]])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(4, 4)
		icon.size = Vector2(64, 64)
		icon.pivot_offset = Vector2(32, 32)
		p.add_child(icon)
		rune_icons.append(icon)
		if names[i] != "":
			var l := _label(p, names[i], Vector2(70, 12), 16, Color(1, 0.95, 0.86), 6)
			l.add_theme_font_override("font", serif)
		if i == 0:
			_label(p, "◆◆◆◆", Vector2(74, 42), 13, Color(0.78, 0.66, 1.0), 4)
		rune_panels.append(p)


func _build_header() -> void:
	var plank := NinePatchRect.new()
	plank.texture = load("res://assets/ui/tablilla.png")
	plank.patch_margin_left = 44
	plank.patch_margin_right = 44
	plank.patch_margin_top = 26
	plank.patch_margin_bottom = 26
	plank.position = Vector2(6, 4)
	plank.size = Vector2(W - 12, 92)
	add_child(plank)
	var ring := _panel(self, Vector2(22, 12), Vector2(76, 76), Color(0.9, 0.45, 0.2), Color(0.06, 0.04, 0.07), 38, 3)
	portrait_rect = TextureRect.new()
	portrait_rect.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.position = Vector2(4, 4)
	portrait_rect.size = Vector2(68, 68)
	ring.add_child(portrait_rect)
	_label(self, "♥", Vector2(112, 18), 26, Color(0.95, 0.3, 0.32), 6)
	var bar_back := ColorRect.new()
	bar_back.position = Vector2(146, 26)
	bar_back.size = Vector2(250, 20)
	bar_back.color = Color(0.25, 0.08, 0.1)
	add_child(bar_back)
	hp_ghost = ColorRect.new()
	hp_ghost.position = bar_back.position
	hp_ghost.size = bar_back.size
	hp_ghost.color = Color(1, 0.9, 0.7)
	add_child(hp_ghost)
	hp_bar = ColorRect.new()
	hp_bar.position = bar_back.position
	hp_bar.size = bar_back.size
	hp_bar.color = Color(0.86, 0.24, 0.26)
	add_child(hp_bar)
	hp_text = _label(self, "", Vector2(404, 18), 23, Color(1, 0.96, 0.9), 8)
	hp_text.add_theme_font_override("font", serif)
	for i in 10:
		var pip := ColorRect.new()
		pip.position = Vector2(148 + i * 25, 58)
		pip.size = Vector2(16, 16)
		pip.rotation = PI / 4
		pip.pivot_offset = Vector2(8, 8)
		add_child(pip)
		mana_pips.append(pip)
	_label(self, "●", Vector2(560, 18), 30, Color(1, 0.78, 0.2), 6)
	gold_label = _label(self, "", Vector2(596, 18), 28, Color(1, 0.88, 0.5), 8)
	gold_label.add_theme_font_override("font", serif)
	auto_label = _label(self, "Auto" if auto_play else "Manual", Vector2(638, 30), 17, Color(0.95, 0.9, 0.8), 6)
	auto_label.add_theme_font_override("font", serif)
	_refresh_header()


func _refresh_header(animate := false) -> void:
	var w := 250.0 * hp / hp_max
	hp_bar.size.x = w
	hp_text.text = "%d/%d" % [hp, hp_max]
	if animate:
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(hp_ghost, "size:x", w, 0.45)
	else:
		hp_ghost.size.x = w
	for i in mana_pips.size():
		mana_pips[i].color = Color(0.68, 0.45, 1.0) if i < mana else Color(0.3, 0.24, 0.36)
	gold_label.text = str(gold)
	var lit := mana >= 4
	var sb: StyleBoxFlat = rune_panels[0].get_theme_stylebox("panel")
	sb.border_color = Color(1, 0.8, 0.4) if lit else Color(0.55, 0.45, 0.3, 0.8)
	sb.set_border_width_all(3 if lit else 2)
	# Unaffordable runes are grey stone; the second one is a toggle and stays lit in the mock-up.
	rune_icons[0].modulate = Color(1.25, 1.15, 1.1) if lit else Color(0.55, 0.55, 0.6)
	rune_icons[2].modulate = Color(0.6, 0.6, 0.65)
	rune_icons[3].modulate = Color(0.6, 0.6, 0.65)


# --- The faked fight ------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	clock += delta
	if capture_path != "" and clock >= capture_at:
		get_viewport().get_texture().get_image().save_png(capture_path)
		capture_path = ""
		get_tree().quit()
	_idle_board()
	if busy or celebrating:
		return
	var speed := ROUND if auto_play else ROUND * 1.4
	for e in enemies:
		if e.hp > 0:
			e.initiative += delta / speed
	if auto_play:
		next_move -= delta
		if next_move <= 0.0:
			_player_move()
			return
	for e in enemies:
		if e.hp > 0 and e.initiative >= 1.0:
			_enemy_act(e)
			return


func _set_selected(c: Vector2i) -> void:
	selected = c
	if c.x < 0:
		sel_box.visible = false
	else:
		sel_box.position = Vector2(BOARD_X, BOARD_Y) + Vector2(c) * CELL + Vector2(3, 3)
		sel_box.visible = true


func _input(event: InputEvent) -> void:
	if busy or celebrating:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if not event.pressed:
			drag_from = Vector2i(-1, -1)
			return
		# Portrait click: cycle through the 4 heroes live.
		if Rect2(22, 12, 76, 76).has_point(pos):
			_cycle_hero()
			return
		# Auto / Manual toggle in top-right corner of header.
		if Rect2(630, 12, 84, 72).has_point(pos):
			auto_play = not auto_play
			auto_label.text = "Auto" if auto_play else "Manual"
			return
		# Rune 0 (Furia) click.
		if Rect2(BOARD_X, RUNES_Y, 152, 72).has_point(pos) and mana >= 4 and furia_left == 0:
			_trigger_furia()
			return
		# Enemy click: change target.
		if pos.y >= ARENA_Y:
			for i in enemies.size():
				var e: Combatant = enemies[i]
				if e.hp > 0 and absf(pos.x - e.position.x) < 68.0 and pos.y >= e.position.y - 250.0 and pos.y <= e.position.y + 24.0:
					_select_target(i)
					return
		# Board cell click / drag start.
		var board_rect := Rect2(BOARD_X, BOARD_Y, CELL * 8, CELL * 8)
		if board_rect.has_point(pos):
			var c := Vector2i(int((pos.x - BOARD_X) / CELL), int((pos.y - BOARD_Y) / CELL))
			if c == filo:
				_set_selected(Vector2i(-1, -1))
				_trigger_filo()
				return
			if selected.x >= 0:
				if abs(c.x - selected.x) + abs(c.y - selected.y) == 1:
					var from := selected
					_set_selected(Vector2i(-1, -1))
					_try_swap(from, c)
					return
				elif c == selected:
					_set_selected(Vector2i(-1, -1))
					return
			_set_selected(c)
			drag_from = c
			drag_start = pos
	elif event is InputEventMouseMotion and drag_from.x >= 0:
		var delta_v: Vector2 = event.position - drag_start
		if delta_v.length() >= CELL * 0.35:
			var dir := Vector2i(1 if delta_v.x > 0 else -1, 0) if absf(delta_v.x) > absf(delta_v.y) else Vector2i(0, 1 if delta_v.y > 0 else -1)
			var nb := drag_from + dir
			var from := drag_from
			drag_from = Vector2i(-1, -1)
			if nb.x >= 0 and nb.x < 8 and nb.y >= 0 and nb.y < 8:
				_set_selected(Vector2i(-1, -1))
				_try_swap(from, nb)


func _cycle_hero() -> void:
	var idx := (HERO_ORDER.find(hero_id) + 1) % HERO_ORDER.size()
	hero_id = HERO_ORDER[idx]
	hero.setup("res://assets/personajes/%s" % hero_id, {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false, "victoria": false}, hero_h, false)
	portrait_rect.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
	hp_max = HERO_HP[hero_id]
	hp = hp_max
	_refresh_header()
	fx.burst(hero.chest_point(), Color(1, 0.9, 0.5), 14, 180.0, 0.45)


func _select_target(idx: int) -> void:
	for i in enemies.size():
		enemies[i].set_targeted(i == idx and enemies[i].hp > 0)
	target = idx


func _trigger_furia() -> void:
	busy = true
	await _cast_furia()
	busy = false


func _trigger_filo() -> void:
	busy = true
	await _fire_filo()
	busy = false


func _find_matches() -> Array:
	var runs := []
	for r in 8:
		var c := 0
		while c < 8:
			var k: String = gems[Vector2i(c, r)].get_meta("kind")
			var end := c + 1
			while end < 8 and gems[Vector2i(end, r)].get_meta("kind") == k:
				end += 1
			if end - c >= 3:
				var cells: Array[Vector2i] = []
				for x in range(c, end):
					cells.append(Vector2i(x, r))
				runs.append({"kind": k, "cells": cells})
			c = end
	for c in 8:
		var r := 0
		while r < 8:
			var k: String = gems[Vector2i(c, r)].get_meta("kind")
			var end := r + 1
			while end < 8 and gems[Vector2i(c, end)].get_meta("kind") == k:
				end += 1
			if end - r >= 3:
				var cells: Array[Vector2i] = []
				for y in range(r, end):
					cells.append(Vector2i(c, y))
				runs.append({"kind": k, "cells": cells})
			r = end
	return runs


func _try_swap(a: Vector2i, b: Vector2i) -> void:
	busy = true
	var ga: Sprite2D = gems[a]
	var gb: Sprite2D = gems[b]
	ga.set_meta("busy", true)
	gb.set_meta("busy", true)
	var tw := create_tween()
	tw.tween_property(ga, "position", _cell_centre(b), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(gb, "position", _cell_centre(a), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	gems[a] = gb
	gems[b] = ga
	if filo == a:
		filo = b
	elif filo == b:
		filo = a
	var runs := _find_matches()
	if runs.is_empty():
		var back := create_tween()
		back.tween_property(ga, "position", _cell_centre(a), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		back.parallel().tween_property(gb, "position", _cell_centre(b), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await back.finished
		gems[a] = ga
		gems[b] = gb
		if filo == a:
			filo = b
		elif filo == b:
			filo = a
		ga.remove_meta("busy")
		gb.remove_meta("busy")
		busy = false
		return
	ga.remove_meta("busy")
	gb.remove_meta("busy")
	await _resolve_runs(runs, b)
	busy = false


func _resolve_runs(runs: Array, focus: Vector2i) -> void:
	while not runs.is_empty():
		var cleared := {}
		var make_filo_at := Vector2i(-1, -1)
		var make_filo_kind := ""
		var primary_kind: String = runs[0]["kind"]
		var primary_cells: Array[Vector2i] = runs[0]["cells"]
		for r in runs:
			if r["cells"].size() >= 4 and filo.x < 0 and make_filo_at.x < 0:
				make_filo_at = focus if r["cells"].has(focus) else r["cells"][1]
				make_filo_kind = r["kind"]
			for c in r["cells"]:
				cleared[c] = r["kind"]
		var fire_filo_too := false
		for c in cleared.keys():
			if c == filo:
				fire_filo_too = true
			if c == make_filo_at:
				continue
			var g: Sprite2D = gems[c]
			var k: String = cleared[c]
			fx.burst(g.position, COLOURS[k], 7, 210.0, 0.35)
			var tw := create_tween()
			tw.tween_property(g, "self_modulate", Color(4, 4, 4), 0.05)
			tw.tween_property(g, "scale", Vector2.ZERO, 0.12)
			tw.tween_callback(g.queue_free)
			gems.erase(c)
		if make_filo_at.x >= 0:
			var fg: Sprite2D = gems[make_filo_at]
			var mat := ShaderMaterial.new()
			mat.shader = POWER
			fg.material = mat
			var base_s: float = fg.get_meta("base")
			var pop := create_tween()
			pop.tween_property(fg, "scale", Vector2.ONE * base_s * 1.45, 0.1).set_trans(Tween.TRANS_BACK)
			pop.tween_property(fg, "scale", Vector2.ONE * base_s * 1.08, 0.2)
			filo = make_filo_at
		await get_tree().create_timer(0.16).timeout
		# Collapse columns downward and refill empty top slots.
		for x in 8:
			var write_y := 7
			for y in range(7, -1, -1):
				var src := Vector2i(x, y)
				if gems.has(src):
					if y != write_y:
						var dst := Vector2i(x, write_y)
						var g: Sprite2D = gems[src]
						gems.erase(src)
						gems[dst] = g
						if filo == src:
							filo = dst
						var fall := create_tween()
						fall.tween_property(g, "position", _cell_centre(dst), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					write_y -= 1
			for y in range(write_y, -1, -1):
				_new_gem(Vector2i(x, y), _random_kind(), true)
		last_cells = primary_cells
		await _resolve(primary_kind, _cell_centre(primary_cells[1]))
		if fire_filo_too and filo.x >= 0:
			await _fire_filo()
		runs = _find_matches()
		focus = Vector2i(-1, -1)


func _idle_board() -> void:
	# Now and then a gem at random catches the light: a band sweeps across it.
	next_shine -= get_process_delta_time()
	if next_shine <= 0.0 and not gems.is_empty():
		next_shine = rng.randf_range(0.5, 1.4)
		var keys := gems.keys()
		var pick = gems[keys[rng.randi() % keys.size()]]
		# Between a gem going and its replacement landing, the dictionary still holds the freed one.
		if is_instance_valid(pick) and pick.material and pick.material.shader == SHINE:
			var g: Sprite2D = pick
			var mat: ShaderMaterial = g.material
			var tw := create_tween()
			tw.tween_method(func(v: float): mat.set_shader_parameter("phase", v), -0.3, 1.3, 0.45)
	# Every gem breathes a little, out of step with its neighbours.
	var t := Time.get_ticks_msec() * 0.001
	for c in gems:
		var any = gems[c]
		if not is_instance_valid(any):
			continue
		var g: Sprite2D = any
		if not g.has_meta("busy"):
			g.self_modulate = Color.WHITE * (1.0 + 0.07 * sin(t * 2.2 + c.x * 0.9 + c.y * 1.3))


func _player_move() -> void:
	busy = true
	if filo.x >= 0:
		await _fire_filo()
		next_move = rng.randf_range(1.6, 2.4)
		busy = false
		return
	if gems.has(Vector2i(0, 0)) and rng.randf() < 0.22:
		await _make_filo()
		next_move = rng.randf_range(1.0, 1.6)
		busy = false
		return
	var kind := _random_kind()
	var row := rng.randi_range(0, 7)
	var col := rng.randi_range(0, 5)
	if mana >= 4 and furia_left == 0 and rng.randf() < 0.6:
		await _cast_furia()
	var cells: Array[Vector2i] = [Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col + 2, row)]
	# The faked board has no rules yet, so the line is arranged first: the two ends become `kind`, and the
	# middle one arrives by a visible swap with its neighbour above or below, like a real move.
	for c in [cells[0], cells[2]]:
		var g: Sprite2D = gems[c]
		g.texture = gem_tex[kind]
		g.set_meta("kind", kind)
	var mid := cells[1]
	var nb := mid + (Vector2i(0, -1) if row > 0 else Vector2i(0, 1))
	var incoming: Sprite2D = gems[nb]
	var outgoing: Sprite2D = gems[mid]
	incoming.texture = gem_tex[kind]
	incoming.set_meta("kind", kind)
	if outgoing.get_meta("kind") == kind:
		var other: String = KINDS[(KINDS.find(kind) + 1) % KINDS.size()]
		outgoing.texture = gem_tex[other]
		outgoing.set_meta("kind", other)
	var lift := create_tween()
	lift.tween_property(incoming, "scale", Vector2.ONE * incoming.get_meta("base") * 1.15, 0.06)
	lift.parallel().tween_property(incoming, "position", _cell_centre(mid), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lift.parallel().tween_property(outgoing, "position", _cell_centre(nb), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await lift.finished
	gems[mid] = incoming
	gems[nb] = outgoing
	var bump := create_tween()
	for c in cells:
		var g: Sprite2D = gems[c]
		g.set_meta("busy", true)
		bump.parallel().tween_property(g, "scale", Vector2.ONE * g.get_meta("base") * 1.3, 0.12).set_trans(Tween.TRANS_BACK)
	bump.tween_interval(0.05)
	await bump.finished
	var centre := _cell_centre(cells[1])
	for c in cells:
		var g: Sprite2D = gems[c]
		fx.burst(g.position, COLOURS[kind], 8, 220.0, 0.4)
		var tw := create_tween()
		tw.tween_property(g, "self_modulate", Color(4, 4, 4), 0.05)
		tw.tween_property(g, "scale", Vector2.ZERO, 0.12)
		tw.tween_callback(g.queue_free)
	if rng.randf() < 0.25:
		fx.exclaim(TXT["exclamaciones"][rng.randi() % 3], Vector2(W / 2, BOARD_Y + CELL * 4), COLOURS.values())
	await get_tree().create_timer(0.12).timeout
	for c in cells:
		_new_gem(c, _random_kind(), true)
	last_cells = cells
	await _resolve(kind, centre)
	next_move = rng.randf_range(1.6, 2.6)
	busy = false


func _resolve(kind: String, from: Vector2) -> void:
	match kind:
		"espada":
			await _hero_attack(from)
		"pocion":
			var arrive := func() -> void:
				var heal := rng.randi_range(3, 14)
				hp = min(hp_max, hp + heal)
				_refresh_header()
				fx.number("+%d" % heal, hero.head_point() + Vector2(0, -20), Color(0.45, 1.0, 0.5))
				fx.burst(hero.chest_point(), COLOURS["pocion"], 16, 160.0)
				log_label.text = TXT["cura"] % [heal - 2, heal]
			fx.motes(from, hero.chest_point(), COLOURS["pocion"], 9, arrive)
			await get_tree().create_timer(0.7).timeout
		"escudo":
			var arrive := func() -> void:
				guard = min(3, guard + 1)
				guard_bubble.visible = true
				guard_bubble.modulate.a = 0.0
				var tw := create_tween()
				tw.tween_property(guard_bubble, "modulate:a", 1.0, 0.15)
				log_label.text = TXT["guardia"] % guard
			fx.motes(from, hero.chest_point(), COLOURS["escudo"], 9, arrive)
			await get_tree().create_timer(0.7).timeout
		"mana":
			var arrive := func() -> void:
				mana = min(10, mana + 3)
				_refresh_header()
			fx.motes(from, Vector2(148 + mana * 25, 66), COLOURS["mana"], 9, arrive)
			await get_tree().create_timer(0.7).timeout
		"oro":
			var arrive := func() -> void:
				gold += rng.randi_range(3, 9)
				_refresh_header()
			fx.motes(from, Vector2(575, 36), COLOURS["oro"], 9, arrive)
			await get_tree().create_timer(0.7).timeout
		"estrella":
			fx.motes(from, Vector2(60, 50), COLOURS["estrella"], 9)
			await get_tree().create_timer(0.7).timeout


func _alive_target() -> Combatant:
	for i in enemies.size():
		var e: Combatant = enemies[(target + i) % enemies.size()]
		if e.hp > 0:
			return e
	return null


func _hero_attack(from: Vector2) -> void:
	var foe := _alive_target()
	if foe == null:
		return
	fx.motes(from, hero.chest_point() + Vector2(60, -40), COLOURS["espada"], 9)
	await get_tree().create_timer(0.35).timeout
	var roll := 20 if rng.randf() < 0.18 else rng.randi_range(5, 19)
	var hit := roll + 5 >= 15
	dice.position = Vector2((hero.position.x + foe.position.x) * 0.5 - Die3D.SIZE * 0.5, ARENA_Y + (H - ARENA_Y) * 0.3)
	await dice.roll(roll, Color(0.96, 0.78, 0.24), fx)
	log_label.text = TXT["critico"] if roll == 20 else (TXT["impacto"] % [roll, roll + 5] if hit else TXT["fallo"] % [roll, roll + 5])
	dice.fade(0.9)
	hero.play("ataque")
	await hero.impact
	var at := foe.chest_point()
	if not hit:
		fx.number(TXT["falla_txt"], foe.head_point(), Color(0.85, 0.85, 0.88))
		var dodge := create_tween()
		dodge.tween_property(foe.sprite, "position:x", foe.sprite.position.x + 30, 0.1)
		dodge.tween_property(foe.sprite, "position:x", foe.sprite.position.x, 0.2)
		return
	var crit := roll == 20
	var dmg := rng.randi_range(4, 15) * (2 if crit else 1)
	var raging := furia_left > 0
	if raging:
		dmg += 2
		furia_left -= 1
		if furia_left == 0:
			var off := create_tween()
			off.tween_property(aura, "modulate:a", 0.0, 0.4)
	fx.hit_stop([hero.sprite, foe.sprite], 0.1 if crit else 0.06)
	fx.slash(at, Color(1, 0.45, 0.3) if raging else Color(1, 0.95, 0.75), crit)
	fx.burst(at, Color(1, 0.85, 0.5), 18 if crit else 12, 320.0)
	fx.shake(arena, 9.0 if crit else 4.0)
	foe.flash()
	foe.knockback(18)
	foe.play("golpe")
	foe.damage(dmg)
	fx.number(str(dmg), foe.head_point(), Color(1, 0.86, 0.3) if crit else Color(1, 0.97, 0.9), crit, "¡Crítico!" if crit else "")
	if crit:
		fx.exclaim("¡Crítico!", Vector2(W / 2, ARENA_Y + 120), [Color(1, 0.85, 0.3), Color(1, 0.6, 0.2), Color(1, 1, 0.7)])
		_glow_cells(last_cells, Color(1, 0.8, 0.3), 1.4)
	if foe.hp == 0:
		await get_tree().create_timer(0.4).timeout
		_defeat(foe)


func _defeat(foe: Combatant) -> void:
	fx.burst(foe.chest_point(), Color(1, 0.95, 0.8), 30, 300.0, 0.6)
	fx.motes(foe.chest_point(), Vector2(575, 36), COLOURS["oro"], 8, func() -> void:
		gold += 6
		_refresh_header())
	var tw := create_tween()
	if foe.sprite.sprite_frames.has_animation("muerte"):
		foe.play("muerte")
		tw.tween_interval(1.4)
	tw.tween_property(foe, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		if enemies.all(func(e: Combatant): return e.hp == 0):
			_victory())


func _make_filo() -> void:
	# Four swords in a row melt into the second one, which becomes a Filo (docs/GDD.md §5.4).
	var row := rng.randi_range(1, 6)
	var col := rng.randi_range(0, 4)
	var cells: Array[Vector2i] = []
	for i in 4:
		cells.append(Vector2i(col + i, row))
	for c in cells:
		var g: Sprite2D = gems[c]
		g.texture = gem_tex["espada"]
		g.set_meta("kind", "espada")
		g.set_meta("busy", true)
	await get_tree().create_timer(0.15).timeout
	var target_cell := cells[1]
	var centre := _cell_centre(target_cell)
	var slide := create_tween()
	for c in cells:
		if c != target_cell:
			var g: Sprite2D = gems[c]
			slide.parallel().tween_property(g, "position", centre, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			slide.parallel().tween_property(g, "modulate:a", 0.0, 0.14)
	await slide.finished
	for c in cells:
		if c != target_cell:
			gems[c].queue_free()
	fx.burst(centre, Color(1, 0.85, 0.5), 20, 260.0, 0.55)
	fx.exclaim("¡Filo!", Vector2(W / 2, BOARD_Y + CELL * 4), [Color(1, 0.85, 0.4), Color(1, 0.5, 0.3), Color(1, 1, 0.8)])
	var hero_gem: Sprite2D = gems[target_cell]
	var mat := ShaderMaterial.new()
	mat.shader = POWER
	hero_gem.material = mat
	var b: float = hero_gem.get_meta("base")
	var pop := create_tween()
	pop.tween_property(hero_gem, "scale", Vector2.ONE * b * 1.45, 0.1).set_trans(Tween.TRANS_BACK)
	pop.tween_property(hero_gem, "scale", Vector2.ONE * b * 1.08, 0.2)
	for c in cells:
		if c != target_cell:
			_new_gem(c, _random_kind(), true)
	filo = target_cell


func _fire_filo() -> void:
	# The Filo goes off: a beam sweeps its row, every gem in it lets out its motes, and Ulf lands an
	# automatic critical: no roll (docs/GDD.md §5.4, «impacto automático con los dados de daño doblados»).
	var row := filo.y
	var origin := _cell_centre(filo)
	var beam := Sprite2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.9, 1))
	g.set_color(1, Color(1, 0.7, 0.3, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 16
	t.height = 64
	beam.texture = t
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	beam.position = origin
	beam.scale = Vector2(0.1, 1.4)
	add_child(beam)
	var sweep := create_tween()
	sweep.tween_property(beam, "scale:x", CELL * 8 / 16.0 * 1.1, 0.18).set_ease(Tween.EASE_OUT)
	sweep.parallel().tween_property(beam, "position:x", BOARD_X + CELL * 4, 0.18)
	sweep.tween_property(beam, "modulate:a", 0.0, 0.3)
	sweep.tween_callback(beam.queue_free)
	fx.shake(self, 4.0, 0.2)
	var row_cells: Array[Vector2i] = []
	for c in 8:
		row_cells.append(Vector2i(c, row))
	# The whole row glows while the crit plays out, so it reads as the cause (usuario, 03-12-2026).
	_glow_cells(row_cells, Color(1, 0.8, 0.3), 2.6)
	var swords := 0
	for c in 8:
		var cell := Vector2i(c, row)
		var gem: Sprite2D = gems[cell]
		var kind: String = gem.get_meta("kind")
		if kind == "espada":
			swords += 1
		var delay := absf(c - filo.x) * 0.025
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_property(gem, "self_modulate", Color(4, 4, 4), 0.04)
		tw.tween_property(gem, "scale", Vector2.ZERO, 0.1)
		tw.tween_callback(gem.queue_free)
		fx.burst(_cell_centre(cell), COLOURS[kind], 6, 200.0, 0.35)
		if kind != "espada":
			fx.motes(_cell_centre(cell), _destination(kind), COLOURS[kind], 3)
	filo = Vector2i(-1, -1)
	await get_tree().create_timer(0.3).timeout
	for c in 8:
		_new_gem(Vector2i(c, row), _random_kind(), true)
	var foe := _alive_target()
	if foe == null:
		return
	fx.motes(origin, hero.chest_point() + Vector2(60, -40), Color(1, 0.85, 0.4), 14)
	await get_tree().create_timer(0.45).timeout
	hero.play("ataque")
	await hero.impact
	var dmg := (rng.randi_range(1, 12) + rng.randi_range(1, 12)) + 3 + swords
	log_label.text = TXT["filo"] % [dmg - 3 - swords, swords, dmg]
	var at := foe.chest_point()
	fx.hit_stop([hero.sprite, foe.sprite], 0.12)
	fx.slash(at, Color(1, 0.85, 0.4), true)
	fx.burst(at, Color(1, 0.85, 0.4), 26, 380.0, 0.6)
	fx.shake(arena, 10.0)
	foe.flash()
	foe.knockback(24)
	foe.play("golpe")
	foe.damage(dmg)
	fx.number(str(dmg), foe.head_point(), Color(1, 0.86, 0.3), true, "¡Crítico!")
	if foe.hp == 0:
		await get_tree().create_timer(0.4).timeout
		_defeat(foe)


## Lights the board cells that caused a crit for as long as its effect plays (usuario, 03-12-2026: «Mientras
## se representa el efecto de un crítico tienen que brillar las casillas … que lo han formado, para que se note
## claramente que ha causado el efecto»): a gold frame and a warm wash over each cell, pulsing, then fading.
func _glow_cells(cells: Array[Vector2i], colour: Color, time: float) -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for c in cells:
		var p := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(colour.r, colour.g, colour.b, 0.22)
		sb.border_color = colour
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(colour.r, colour.g, colour.b, 0.6)
		sb.shadow_size = 10
		p.add_theme_stylebox_override("panel", sb)
		p.position = Vector2(BOARD_X, BOARD_Y) + Vector2(c) * CELL + Vector2(3, 3)
		p.size = Vector2(CELL - 6, CELL - 6)
		p.material = add
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.modulate.a = 0.0
		add_child(p)
		var tw := create_tween()
		tw.tween_property(p, "modulate:a", 1.0, 0.08)
		var beats := maxi(1, int(time / 0.4))
		for i in beats:
			tw.tween_property(p, "modulate:a", 0.55, 0.2).set_trans(Tween.TRANS_SINE)
			tw.tween_property(p, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "modulate:a", 0.0, 0.3)
		tw.tween_callback(p.queue_free)


func _destination(kind: String) -> Vector2:
	match kind:
		"pocion", "escudo":
			return hero.chest_point()
		"mana":
			return Vector2(148 + mana * 25, 66)
		"oro":
			return Vector2(575, 36)
	return Vector2(60, 50)


func _cast_furia() -> void:
	# The bot of the automatic mode taps the rune: the rune flares, a shout, a red aura around Ulf.
	mana -= 4
	furia_left = 3
	_refresh_header()
	var rune := rune_icons[0]
	var pop := create_tween()
	pop.tween_property(rune, "scale", Vector2.ONE * 1.45, 0.1).set_trans(Tween.TRANS_BACK)
	pop.tween_property(rune, "scale", Vector2.ONE, 0.2)
	fx.burst(rune.get_global_rect().get_center(), Color(1, 0.35, 0.2), 22, 300.0, 0.55)
	fx.exclaim(TXT["furia_grito"], Vector2(W / 2, ARENA_Y + 110), [Color(1, 0.4, 0.25), Color(1, 0.75, 0.3), Color(1, 0.2, 0.15)])
	if aura == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 0.3, 0.15, 0.55))
		g.set_color(1, Color(1, 0.2, 0.1, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		aura = Sprite2D.new()
		aura.texture = t
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		aura.material = add
		arena.add_child(aura)
		arena.move_child(aura, hero.get_index())
		aura.position = hero.chest_point() - arena.global_position
		aura.scale = Vector2.ONE * hero.body_height * hero.sprite.scale.y / 150.0
		var beat := create_tween().set_loops()
		beat.tween_property(aura, "scale", aura.scale * 1.12, 0.35).set_trans(Tween.TRANS_SINE)
		beat.tween_property(aura, "scale", aura.scale, 0.35).set_trans(Tween.TRANS_SINE)
	aura.modulate.a = 1.0
	hero.flash(Color(2.0, 0.9, 0.8))
	await get_tree().create_timer(0.45).timeout


func _victory() -> void:
	celebrating = true
	log_label.text = TXT["victoria"]
	hero.play("victoria")
	fx.exclaim(TXT["victoria"], Vector2(W / 2, ARENA_Y + 130), [Color(1, 0.85, 0.3), Color(0.45, 1.0, 0.5), Color(0.6, 0.8, 1.0)])
	fx.confetti(Rect2(0, ARENA_Y - 40, W, H - ARENA_Y), 90, COLOURS.values())
	await get_tree().create_timer(3.4).timeout
	# A new wave: the mock-up never runs out of goblins.
	for e in enemies:
		e.hp = e.hp_max
		e.damage(0)
		e.initiative = rng.randf_range(0.0, 0.5)
		e.play("reposo")
		var tw := create_tween()
		tw.tween_property(e, "modulate:a", 1.0, 0.4)
	hero.play("reposo")
	celebrating = false


func _enemy_act(e: Combatant) -> void:
	busy = true
	var roll := rng.randi_range(6, 18)
	# Between the two, at mid-height of the arena: the roll belongs to the exchange, not to either.
	dice.position = Vector2((hero.position.x + e.position.x) * 0.5 - Die3D.SIZE * 0.5, ARENA_Y + (H - ARENA_Y) * 0.3)
	e.play("ataque")
	var lunge := create_tween()
	lunge.tween_property(e.sprite, "position:x", e.sprite.position.x - 60, 0.18).set_ease(Tween.EASE_OUT)
	lunge.tween_property(e.sprite, "position:x", e.sprite.position.x, 0.3)
	await dice.roll(roll, Color(0.9, 0.42, 0.36), fx)
	dice.fade(0.7)
	if guard > 0:
		guard -= 1
		var second := rng.randi_range(1, roll)
		log_label.text = "Goblin: desventaja d20 (%d, %d) + 4 = %d → falla" % [roll, second, second + 4]
		fx.burst(hero.chest_point(), COLOURS["escudo"], 22, 280.0, 0.55)
		if guard == 0:
			var tw := create_tween()
			tw.tween_property(guard_bubble, "modulate:a", 0.0, 0.2)
			tw.tween_callback(func(): guard_bubble.visible = false)
		fx.number(TXT["falla_txt"], hero.head_point(), Color(0.7, 0.85, 1.0))
	else:
		log_label.text = TXT["enemigo"] % [roll, roll + 4]
		var dmg := rng.randi_range(2, 5)
		hero.play("golpe")
		hero.flash(Color(2.2, 0.8, 0.8))
		fx.shake(arena, 5.0)
		hp = max(1, hp - dmg)
		_refresh_header(true)
		fx.number("-%d" % dmg, hero.head_point(), Color(1, 0.42, 0.38))
	e.initiative = 0.0
	await get_tree().create_timer(0.5).timeout
	busy = false


func _on_enemy_looped(e: Combatant) -> void:
	if e.sprite.animation == "reposo" and rng.randf() < 0.3:
		e.play("reposo_parpadeo")


func _on_hero_looped() -> void:
	if hero.sprite.animation == "reposo" and rng.randf() < 0.35:
		hero.play("reposo_parpadeo")
