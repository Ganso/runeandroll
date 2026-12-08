extends Control

const ART := "res://assets/ui/casual/"
const GEMS := ["espada", "oro", "escudo", "pocion", "mana", "estrella"]
const TOOLS := {"martillo": 8, "guante": 12, "remezcla": 15, "pila": 18}
const SPECIALS := ["filo_h", "filo_v", "estallido", "destino"]
const CELL := 70.0
const OUTSIDE := Vector2i(-1, -1)

var save := CasualSave.new()
var board: CasualBoard
var selected := OUTSIDE
var pressed := OUTSIDE
var armed := ""
var page := 0
var root: Control
var surface: Control
var board_bounds := Rect2i()
var board_back := StyleBoxFlat.new()
var modal: AcceptDialog
var busy := false
var down_at := 0
var last_action := 0
var hint := OUTSIDE
var hint_end := OUTSIDE
var hint_rng := RandomNumberGenerator.new()
var textures := {}
var sfx := Sfx.new()
var visual: CasualBoard
var pieces := {}
var glow: Array = []
var fast_finish := false
var finishing := false
var guide_marks: Array[Vector2i] = []
var guide_text := ""
var guide_uid := 0
var menu_overlay: Control
var pause_taps := 0
var last_pause_tap := 0
var cheats_visible := false
var cheat_bot := false
var cheat_tools := false
var quick_animations := false
var show_flashes := true

const CHEATS := ["ganar", "nivel_1", "nivel_10", "perder", "movimientos", "especiales", "prismas",
	"barajar", "potenciadores", "reiniciar_pot", "caja", "bot", "victoria", "derrota", "presenta"]



func _ready() -> void:
	add_child(sfx)
	sfx.play_menu_music()
	last_action = Time.get_ticks_msec()
	if save.load_error != OK:
		show_map()
		message("casual_error", "casual_corrupt")
	elif not save.progress.data.en_curso.is_empty():
		board = save.restore_board()
		show_board()
	elif not save.progress.data.visto:
		show_map()
		var intro := message("casual_title", "casual_intro")
		intro.ok_button_text = tr_key("begin")
		intro.add_cancel_button(tr_key("back"))
		intro.canceled.connect(func(): get_tree().change_scene_to_file("res://main.tscn"))
		intro.confirmed.connect(func(): start(1))
	else:
		show_map()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or busy:
		return
	get_viewport().set_input_as_handled()
	if is_instance_valid(menu_overlay):
		close_menu()
	elif is_instance_valid(surface):
		open_pause()
	else:
		get_tree().change_scene_to_file("res://main.tscn")


func _process(_delta: float) -> void:
	if not is_instance_valid(surface) or busy or is_instance_valid(menu_overlay) or is_instance_valid(modal) or board == null or board.state != "jugando":
		return
	if cheat_bot and Time.get_ticks_msec() - last_action > 800:
		last_action = Time.get_ticks_msec()
		var next := CasualBot.choose(board, hint_rng)
		if next.has("tap"):
			act(next.tap)
		elif next.has("swap"):
			act(next.swap[0], next.swap[1])
		return
	if Time.get_ticks_msec() - last_action > 6000 and hint == OUTSIDE:
		var action := CasualBot.choose(board, hint_rng)
		if not action.is_empty():
			hint = action.tap if action.has("tap") else action.swap[0]
			hint_end = action.tap if action.has("tap") else action.swap[1]
			surface.queue_redraw()


func tr_key(key: String, args: Array = []) -> String:
	return I18n.t("casual_" + key, args)


func base() -> VBoxContainer:
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	surface = null
	var background := ColorRect.new()
	background.color = Color("#181125")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	root = background
	var backdrop := TextureRect.new()
	backdrop.texture = preload("res://assets/fondos/posada_musgoviejo.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(backdrop)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.035, 0.10, 0.67)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	background.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	margin.add_child(column)
	return column


func button(parent: Control, title: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = title
	item.custom_minimum_size.y = 56
	item.add_theme_font_override("font", preload("res://assets/ui/fuente_sans.ttf"))
	item.add_theme_font_size_override("font_size", 23)
	item.pressed.connect(action)
	parent.add_child(item)
	return item


func label(parent: Control, title: String, font_size := 24) -> Label:
	var item := Label.new()
	item.text = title
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_override("font", preload("res://assets/ui/fuente_sans.ttf"))
	item.add_theme_font_size_override("font_size", font_size)
	parent.add_child(item)
	return item


func text_panel(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.09, 0.19, 0.96)
	style.border_color = Color(0.72, 0.57, 0.33, 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	panel.add_child(content)
	return content


func message(title: String, body: String, translated := true) -> AcceptDialog:
	var dialog := AcceptDialog.new()
	dialog.title = I18n.t(title)
	dialog.dialog_text = I18n.t(body) if translated else body
	dialog.ok_button_text = tr_key("continue")
	dialog.exclusive = true
	add_child(dialog)
	modal = dialog
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(610, 190))
	return dialog


func show_map() -> void:
	var column := base()
	var header := HBoxContainer.new()
	column.add_child(header)
	button(header, tr_key("back"), func(): get_tree().change_scene_to_file("res://main.tscn"))
	button(header, tr_key("help"), show_help)
	var map_heading := text_panel(column)
	label(map_heading, tr_key("title"), 42)
	label(map_heading, tr_key("total", [save.progress.total_stars()]))
	var unlocked := int(save.progress.data.nivel)
	page = clampi(page, 0, (unlocked - 1) / 15)
	if not save.progress.data.en_curso.is_empty():
		button(column, tr_key("resume"), func(): board = save.restore_board(); show_board())
	label(text_panel(column), tr_key("episode", [page + 1]))
	var grid := GridContainer.new()
	grid.columns = 3
	column.add_child(grid)
	for n in range(page * 15 + 1, page * 15 + 16):
		var stars := save.progress.stars_of(n)
		var stage := button(grid, "%d   %s" % [n, "★".repeat(stars)], func(): request_level(n))
		stage.custom_minimum_size = Vector2(193, 84)
		stage.disabled = n > unlocked
		if n <= unlocked:
			var definition := CasualLevels.generate(n)
			stage.icon = goal_icon(definition.objetivos[0])
			stage.expand_icon = true
			stage.tooltip_text = goal_text(definition.objetivos) + "\n" + tr_key("record", [save.progress.record_of(n)])
	var nav := HBoxContainer.new()
	column.add_child(nav)
	button(nav, "‹", func(): page -= 1; show_map()).disabled = page == 0
	button(nav, "›", func(): page += 1; show_map()).disabled = (page + 1) * 15 >= unlocked


func goal_icon(goal: Dictionary) -> Texture2D:
	match str(goal.tipo):
		"recoger":
			return texture("res://assets/gemas/%s.png" % GEMS[int(goal.color)])
		"encender":
			return texture(ART + "losa.png")
		"romper":
			return texture(ART + "cristal.png")
		"gatitos":
			return texture(ART + "gatito.png")
		_:
			return texture("res://assets/gemas/estrella.png")


func request_level(n: int) -> void:
	var current: Dictionary = save.progress.data.en_curso
	if not current.is_empty() and current.resultado.is_empty() and current.nivel != n:
		var dialog := message("casual_title", "casual_replace")
		dialog.add_cancel_button(tr_key("back"))
		dialog.confirmed.connect(func(): start(n))
	else:
		start(n)


func start(n: int) -> void:
	var current: Dictionary = save.progress.data.en_curso
	if not current.is_empty() and current.nivel == n and current.resultado.is_empty():
		board = save.restore_board()
		show_board()
		return
	if not current.is_empty() and save.close_attempt() != OK:
		message("casual_error", "casual_write")
		return
	if save.start(n) != OK:
		message("casual_error", "casual_write")
		return
	save.commit(func(p: CasualProgress): p.data.visto = true)
	board = save.restore_board()
	armed = ""
	selected = OUTSIDE
	hint = OUTSIDE
	hint_end = OUTSIDE
	last_action = Time.get_ticks_msec()
	show_board()
	var definition: Dictionary = save.progress.data.en_curso.definicion
	var notices: Array[String] = []
	var feature := str(definition.get("presenta", CasualLevels.introduces(n)))
	if feature != "":
		notices.append(feature)
	for tool in TOOLS:
		if TOOLS[tool] == n and tool not in notices:
			notices.append(tool)
	present_next(notices)


func present_next(notices: Array[String]) -> void:
	while not notices.is_empty():
		var id: String = notices.pop_front()
		if id in save.progress.data.tutoriales:
			continue
		var dialog := message("casual_help", "casual_rule_" + id)
		dialog.confirmed.connect(func():
			save.commit(func(p: CasualProgress): p.data.tutoriales.append(id))
			present_next(notices))
		return


func goal_text(goals: Array) -> String:
	var lines := PackedStringArray()
	for goal in goals:
		var kind := str(goal.tipo)
		var progress := int(goal.get("hecho", 0))
		var target := int(goal.get("n", 0))
		var name := tr_key("goal_" + kind)
		if kind == "recoger":
			name += " · " + tr_key("gem_" + GEMS[int(goal.color)])
		lines.append("%s   %d/%d" % [name, progress, target] if target > 0 else "%s   %d" % [name, progress])
	return "\n".join(lines)


func show_board() -> void:
	var column := base()
	var run: Dictionary = save.progress.data.en_curso
	build_combat_header(column)
	var status := text_panel(column)
	label(status, tr_key("level", [int(run.nivel)]), 38)
	var stars := 0
	for threshold in run.definicion.estrellas:
		if board.score >= int(threshold):
			stars += 1
	if board.state == "ganado":
		stars = int(run.resultado.get("estrellas", stars))
	label(status, tr_key("hud", [board.moves_left, board.score, stars]))
	label(status, goal_text(board.goals), 20)
	update_guide(run)

	surface = Control.new()
	surface.custom_minimum_size = Vector2.ONE * CELL * CasualBoard.W
	surface.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board_bounds = Rect2i()
	for i in CasualBoard.N:
		if board.mask[i] == 0:
			continue
		var cell := Rect2i(CasualBoard.cell(i), Vector2i.ONE)
		board_bounds = cell if not board_bounds.has_area() else board_bounds.merge(cell)
	board_back.bg_color = Color(0.16, 0.12, 0.2, 0.96)
	board_back.set_corner_radius_all(10)
	var frame := NinePatchRect.new()
	frame.texture = preload("res://assets/ui/marco_tablero.png")
	frame.patch_margin_left = 54
	frame.patch_margin_right = 54
	frame.patch_margin_top = 54
	frame.patch_margin_bottom = 54
	frame.draw_center = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = 1
	frame.scale = Vector2.ONE * 0.72
	frame.position = Vector2(board_bounds.position) * CELL - Vector2(28, 28)
	frame.size = (Vector2(board_bounds.size) * CELL + Vector2(56, 56)) / 0.72
	surface.add_child(frame)
	surface.draw.connect(draw_board)
	surface.gui_input.connect(board_input)
	column.add_child(surface)
	var tools := HBoxContainer.new()
	text_panel(column).add_child(tools)
	for tool in TOOLS:
		var count := int(save.progress.data.potenciadores[tool])
		var unlocked: bool = cheat_tools or int(save.progress.data.nivel) >= int(TOOLS[tool])
		var item := button(tools, "%d" % count if unlocked else tr_key("level", [TOOLS[tool]]), func(): choose_tool(tool))
		item.icon = texture(ART + tool + ".png")
		item.expand_icon = true
		item.custom_minimum_size = Vector2(145, 66)
		item.disabled = not unlocked or count == 0 or board.state != "jugando"
		item.tooltip_text = tr_key("rule_" + tool)
		item.modulate = Color("#ffd479") if armed == tool else Color.WHITE
	if armed != "":
		label(text_panel(column), tr_key("rule_" + armed), 19)
	elif guide_text != "":
		label(text_panel(column), guide_text, 19)
	if not run.resultado.is_empty():
		show_result(run)


func update_guide(run: Dictionary) -> void:
	guide_marks.clear()
	guide_text = ""
	if board.state != "jugando":
		return
	var guide: Array = run.definicion.get("guia", [])
	if guide.is_empty():
		return
	var index := 0 if board.score == 0 else 1
	var introduction := str(CasualLevels.introduces(int(run.nivel)))
	if index >= guide.size():
		return
	var step: Dictionary = guide[index]
	if index == 1 and guide_uid <= 0:
		return
	for key in ["de", "a", "toca"]:
		var value: Variant = step.get(key)
		var cell := OUTSIDE
		if value is Array:
			cell = Vector2i(int(value[0]), int(value[1]))
		elif value is String:
			var slot := board.uid.find(guide_uid)
			if slot >= 0:
				cell = CasualBoard.cell(slot)
				if value == "abajo":
					cell += Vector2i.DOWN
		if CasualBoard.inb(cell.x, cell.y) and board.mask[CasualBoard.idx(cell.x, cell.y)] != 0:
			guide_marks.append(cell)
	if guide_marks.is_empty():
		return
	if index == 1:
		guide_text = tr_key("guide_swap" if introduction == "prisma" else "guide_tap")
	elif int(run.nivel) == 1:
		guide_text = tr_key("first_move")
	elif step.has("potenciador"):
		guide_text = tr_key("rule_martillo")
	else:
		guide_text = tr_key("rule_" + introduction)


func show_result(run: Dictionary) -> void:
	var n := int(run.nivel)
	var won := board.state == "ganado"
	var result := message("casual_win" if won else "casual_lose",
		tr_key("result_win", [int(run.resultado.estrellas), board.score]) if won else tr_key("result_" + board.lost_why), false)
	if won and run.resultado.get("caja", false):
		result.dialog_text += "\n" + tr_key("star_box")
	for id in run.resultado.get("potenciadores", {}):
		result.dialog_text += "\n+%d · %s" % [run.resultado.potenciadores[id], tr_key("tool_" + id)]
	result.ok_button_text = tr_key("map" if won else "retry")
	result.confirmed.connect(func():
		if save.close_attempt() != OK:
			message("casual_error", "casual_write")
			return
		page = (int(save.progress.data.nivel) - 1) / 15
		if won:
			show_map()
		else:
			start(n))
	if not won and save.progress.can_skip(n):
		result.add_button(tr_key("skip"), true, "skip")
		result.custom_action.connect(func(_action):
			if save.commit(func(p: CasualProgress): p.skip(n); p.data.en_curso = {}) == OK:
				result.queue_free()
				show_map())


func texture(path: String) -> Texture2D:
	if not textures.has(path):
		textures[path] = load(path) if ResourceLoader.exists(path) else null
	return textures[path]


func sprite(path: String, rect: Rect2, tint := Color.WHITE) -> void:
	var image_texture := texture(path)
	if image_texture:
		surface.draw_texture_rect(image_texture, rect, false, tint)


func draw_piece(kind: int, color: int, rect: Rect2) -> void:
	if kind == CasualBoard.CANDY:
		sprite("res://assets/gemas/%s.png" % GEMS[color], rect)
	elif kind >= CasualBoard.BOLT_H and kind <= CasualBoard.PRISM:
		if kind != CasualBoard.PRISM and color >= 0:
			sprite("res://assets/gemas/%s.png" % GEMS[color], rect)
			sprite("res://assets/ui/potenciador_%s.png" % SPECIALS[kind - CasualBoard.BOLT_H], rect.grow(-8))
		else:
			sprite("res://assets/ui/potenciador_destino.png", rect)
	elif kind >= CasualBoard.DRONE:
		if kind == CasualBoard.DRONE and color >= 0:
			sprite("res://assets/gemas/%s.png" % GEMS[color], rect)
			sprite(ART + "dron.png", rect.grow(-8))
		else:
			sprite(ART + CasualBoard.KIND_NAMES[kind] + ".png", rect)


func draw_board() -> void:
	if board == null:
		return
	var model := visual if visual != null else board
	var bounds_px := Rect2(Vector2(board_bounds.position) * CELL, Vector2(board_bounds.size) * CELL)
	surface.draw_style_box(board_back, bounds_px.grow(6))
	for i in CasualBoard.N:
		if model.mask[i] == 0:
			continue
		var cell := CasualBoard.cell(i)
		var rect := Rect2(Vector2(cell) * CELL + Vector2(4, 4), Vector2(62, 62))
		var cell_tint := Color(1, 1, 1, 0.07 if (cell.x + cell.y) % 2 == 0 else 0.12)
		surface.draw_rect(Rect2(Vector2(cell) * CELL, Vector2.ONE * CELL), cell_tint)
		if model.exits.has(i):
			sprite(ART + "salida.png", Rect2(rect.position + Vector2(38, 40), Vector2(23, 23)))
		if model.tile[i] > 0:
			sprite(ART + "losa.png", rect, Color(1, 1, 1, 0.60))
			surface.draw_rect(rect, Color("#c290f9"), false, 3)
			if model.tile[i] > 1:
				surface.draw_rect(rect.grow(-5), Color("#c290f9"), false, 2)
		if visual == null:
			draw_piece(board.kind[i], board.colour[i], rect)
			if board.lock[i]:
				sprite(ART + "candado.png", rect.grow(-8))
			if board.coin[i]:
				sprite(ART + "premio.png", Rect2(rect.position, Vector2(24, 24)))
			if board.virus[i]:
				sprite(ART + "virus.png", rect.grow(-8))
				surface.draw_circle(rect.get_center(), 12, Color("#f0cf91"))
				surface.draw_string(get_theme_default_font(), rect.position + Vector2(22, 38), str(board.virus[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#402448"))
			if board.kind[i] == CasualBoard.GLASS:
				surface.draw_string(get_theme_default_font(), rect.position + Vector2(44, 58), str(board.layers[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
		if cell == selected or cell == hint or cell == hint_end or cell in guide_marks:
			surface.draw_rect(rect, Color("#ffd479"), false, 4)
	if visual != null:
		for piece in pieces.values():
			draw_piece(piece.kind, piece.colour, Rect2(piece.at * CELL + Vector2(4, 4), Vector2(62, 62)))
		for cell in glow if show_flashes else []:
			surface.draw_circle(Vector2(cell) * CELL + Vector2(35, 35), 25, Color(1.0, 0.78, 0.44, 0.53))


func board_input(event: InputEvent) -> void:
	if is_instance_valid(menu_overlay):
		return
	if busy:
		if finishing and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
			fast_finish = true
		return
	if board.state != "jugando":
		return
	var pointer: Vector2
	var down: bool
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = event.position
		down = event.pressed
	elif event is InputEventScreenTouch and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch"):
		pointer = event.position
		down = event.pressed
	else:
		return
	var cell := Vector2i((pointer / CELL).floor())
	if down:
		pressed = cell
		down_at = Time.get_ticks_msec()
		return
	if not CasualBoard.inb(cell.x, cell.y) or board.mask[CasualBoard.idx(cell.x, cell.y)] == 0:
		return
	if Time.get_ticks_msec() - down_at >= 450 and pressed == cell:
		var index := CasualBoard.idx(cell.x, cell.y)
		var id: String = CasualBoard.KIND_NAMES[board.kind[index]]
		var detail := tr_key("piece_" + id)
		if board.lock[index] > 0:
			detail += "\n" + tr_key("rule_candado")
		if board.virus[index] > 0:
			detail += "\n" + tr_key("rule_virus") + " (%d)" % board.virus[index]
		if board.tile[index] > 0:
			detail += "\n" + tr_key("rule_losa") + " (%d)" % board.tile[index]
		if board.layers[index] > 0:
			detail += " (%d)" % board.layers[index]
		if board.colour[index] >= 0:
			detail += "\n" + tr_key("gem_" + GEMS[board.colour[index]])
		message("casual_help", detail, false)
		return
	hint = OUTSIDE
	hint_end = OUTSIDE
	last_action = Time.get_ticks_msec()
	if armed == "martillo":
		act(cell, OUTSIDE, armed)
	elif pressed != cell and absi(pressed.x - cell.x) + absi(pressed.y - cell.y) == 1:
		act(pressed, cell, armed)
	elif selected != OUTSIDE and absi(selected.x - cell.x) + absi(selected.y - cell.y) == 1:
		act(selected, cell, armed)
	elif selected == OUTSIDE and CasualBoard.is_special(board.kind[CasualBoard.idx(cell.x, cell.y)]):
		act(cell)
	else:
		selected = OUTSIDE if selected == cell else cell
		surface.queue_redraw()


func choose_tool(id: String) -> void:
	if busy:
		return
	if id in ["pila", "remezcla"]:
		act(Vector2i.ZERO, OUTSIDE, id)
	else:
		armed = "" if armed == id else id
		show_board()


func act(a: Vector2i, b := OUTSIDE, tool := "") -> void:
	var before := board.to_dict()
	guide_uid = 0
	var moves_before_final := board.moves_left - (1 if tool == "" else 0)
	var result: Dictionary
	if tool != "":
		result = board.use_booster(tool, a, b)
	elif b == OUTSIDE:
		result = board.tap(a)
	else:
		result = board.swap(a, b)
	selected = OUTSIDE
	if not result.ok:
		sfx.play_invalid()
		surface.queue_redraw()
		return
	if save.checkpoint(board, tool, moves_before_final) != OK:
		board = save.restore_board()
		message("casual_error", "casual_write")
		return
	armed = ""
	if int(before.puntos) == 0:
		for step in result.steps:
			if step.t == "special_new":
				guide_uid = int(step.uid)
				break
	busy = true
	guide_marks.clear()
	await play_steps(result.steps, before)
	busy = false
	show_board()


func play_steps(steps: Array, before: Dictionary) -> void:
	visual = CasualBoard.from_dict(before)
	pieces.clear()
	fast_finish = quick_animations
	finishing = false
	for i in CasualBoard.N:
		if visual.uid[i] > 0:
			pieces[visual.uid[i]] = {"kind": visual.kind[i], "colour": visual.colour[i],
				"at": Vector2(CasualBoard.cell(i))}
	for step in steps:
		var wait := 0.0
		match step.t:
			"swap":
				sfx.play_swap()
				await move_pieces({step.ua: step.b, step.ub: step.a}, 0.13)
			"merge":
				var merging := {}
				for uid in step.uids:
					merging[uid] = step.into
				await move_pieces(merging, 0.09)
			"special_new":
				pieces.erase(int(step.old))
				pieces[int(step.uid)] = {"kind": CasualBoard.KIND_NAMES.find(step.kind), "colour": step.colour, "at": Vector2(step.c)}
			"convert", "final_bolt":
				if step.t == "final_bolt":
					finishing = true
					glow = [step.c]
					wait = 0.10
				if pieces.has(int(step.uid)):
					pieces[int(step.uid)].kind = CasualBoard.KIND_NAMES.find(step.kind)
			"activate":
				sfx.play_powerup()
				glow = step.cells
				wait = 0.16
			"drone_fly":
				glow = [step.from, step.to]
				wait = 0.14
			"clear":
				sfx.play_match(int(step.wave))
				glow = []
				for item in step.items:
					glow.append(item.c)
					pieces.erase(int(item.uid))
				wait = 0.12
			"hit":
				var i := CasualBoard.idx(step.c.x, step.c.y)
				match step.what:
					"candado":
						visual.lock[i] = 0
					"losa":
						visual.tile[i] = int(step.left)
					"cristal", "glitch":
						visual.layers[i] = int(step.left)
						if int(step.left) == 0:
							for uid in pieces.keys():
								if pieces[uid].at == Vector2(step.c):
									pieces.erase(uid)
			"fall", "shuffle":
				var targets := {}
				for move in step.moves:
					targets[int(move.uid)] = move.path.back() if step.t == "fall" else move.to
				for spawn in step.get("spawns", []):
					pieces[int(spawn.uid)] = {"kind": CasualBoard.KIND_NAMES.find(spawn.kind),
						"colour": spawn.colour, "at": Vector2(spawn.path[0])}
					targets[int(spawn.uid)] = spawn.path.back()
				await move_pieces(targets, 0.20)
			"exit":
				pieces.erase(int(step.uid))
			"glitch_spread":
				pieces.erase(int(step.uid))
				pieces[int(step.new)] = {"kind": CasualBoard.GLITCH, "colour": -1, "at": Vector2(step.to)}
			"virus_tick":
				for tick in step.cells:
					visual.virus[CasualBoard.idx(tick[0].x, tick[0].y)] = int(tick[1])
		surface.queue_redraw()
		if wait > 0.0 and not fast_finish:
			await get_tree().create_timer(wait).timeout
		glow.clear()
	visual = null
	pieces.clear()
	finishing = false
	if board.state == "ganado":
		sfx.play_victory()
	elif board.state == "perdido":
		sfx.play_defeat()


func move_pieces(targets: Dictionary, duration: float) -> void:
	var starts := {}
	for uid in targets:
		if pieces.has(uid):
			starts[uid] = pieces[uid].at
	if starts.is_empty():
		return
	if not fast_finish:
		var tween := create_tween()
		tween.tween_method(func(amount: float):
			for uid in starts:
				pieces[uid].at = Vector2(starts[uid]).lerp(Vector2(targets[uid]), amount)
			surface.queue_redraw(), 0.0, 1.0, duration)
		await tween.finished
	for uid in starts:
		pieces[uid].at = Vector2(targets[uid])


func show_help() -> void:
	var hints := PackedStringArray()
	for id in ["swipe", "rayo", "burbuja", "prisma", "dron", "losa", "cristal", "gatito", "candado", "glitch", "virus", "martillo", "guante", "remezcla", "pila"]:
		hints.append(tr_key("rule_" + id))
	var dialog := message("casual_help", "", false)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(570, 510)
	dialog.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	for item in hints:
		label(content, item, 22)
	dialog.size = Vector2i(610, 580)


func combat_style(fill: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	return style


func combat_button(parent: Control, title: String, action: Callable, fill: Color, border: Color) -> Button:
	var item := button(parent, title, action)
	item.add_theme_font_override("font", preload("res://assets/ui/fuente_serif.ttf"))
	item.add_theme_color_override("font_color", Color(1, 0.94, 0.78))
	item.add_theme_stylebox_override("normal", combat_style(fill, border, 14, 2))
	item.add_theme_stylebox_override("hover", combat_style(fill.lightened(0.13), border.lightened(0.16), 14, 2))
	item.add_theme_stylebox_override("pressed", combat_style(fill.lightened(0.22), border, 14, 2))
	return item


func build_combat_header(column: VBoxContainer) -> void:
	var bar := NinePatchRect.new()
	bar.texture = preload("res://assets/ui/tablilla.png")
	bar.patch_margin_left = 44
	bar.patch_margin_right = 44
	bar.patch_margin_top = 26
	bar.patch_margin_bottom = 26
	bar.custom_minimum_size.y = 92
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bar)
	var row := HBoxContainer.new()
	row.position = Vector2(16, 18)
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)
	var fill := Color(0.14, 0.11, 0.22, 0.94)
	var gold := Color(0.85, 0.68, 0.34)
	var menu := combat_button(row, tr_key("menu"), func():
		if not busy:
			show_map(), fill, gold)
	menu.custom_minimum_size.x = 130
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 354
	row.add_child(spacer)
	var help := combat_button(row, "?", func():
		if not busy:
			show_help(), fill, gold)
	help.custom_minimum_size.x = 56
	help.tooltip_text = tr_key("help")
	var pause := combat_button(row, "II", open_pause, fill, gold)
	pause.custom_minimum_size.x = 56
	pause.tooltip_text = tr_key("pause")


func close_menu() -> void:
	cheats_visible = false
	if not is_instance_valid(menu_overlay):
		return
	remove_child(menu_overlay)
	menu_overlay.queue_free()
	menu_overlay = null
	last_action = Time.get_ticks_msec()


func menu_panel() -> VBoxContainer:
	close_menu()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	dim.z_index = 10
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	menu_overlay = dim
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 560
	var style := combat_style(Color(0.1, 0.08, 0.16, 0.97), Color(0.95, 0.78, 0.35), 20, 3)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 12
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	return content


func menu_heading(parent: VBoxContainer, title: String, action: Callable) -> void:
	var heading := button(parent, title, action)
	heading.add_theme_font_override("font", preload("res://assets/ui/fuente_serif.ttf"))
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	heading.flat = true
	heading.custom_minimum_size.y = 58


func open_pause() -> void:
	if busy or board == null:
		return
	pause_taps = 0
	last_pause_tap = 0
	var content := menu_panel()
	menu_heading(content, tr_key("pause"), tap_pause_title)
	var settings := Color(0.16, 0.14, 0.24)
	var blue := Color(0.65, 0.78, 0.95)
	combat_button(content, tr_key("resume_short"), close_menu, Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58))
	combat_button(content, tr_key("sound_off" if sfx.muted else "sound_on"), func():
		sfx.set_muted(not sfx.muted)
		refresh_pause(), settings, blue)
	combat_button(content, tr_key("fast_on" if quick_animations else "fast_off"), func():
		quick_animations = not quick_animations
		refresh_pause(), settings, blue)
	combat_button(content, tr_key("flashes_on" if show_flashes else "flashes_off"), func():
		show_flashes = not show_flashes
		refresh_pause(), settings, blue)
	combat_button(content, tr_key("language"), func():
		I18n.set_lang("es" if I18n.is_en() else "en", true)
		close_menu()
		show_board()
		open_pause(), settings, blue)
	combat_button(content, tr_key("restart"), confirm_restart, Color(0.2, 0.15, 0.24), Color(0.88, 0.72, 0.4))
	combat_button(content, tr_key("map"), func(): close_menu(); show_map(), settings, blue)
	combat_button(content, tr_key("back"), func(): get_tree().change_scene_to_file("res://main.tscn"),
		Color(0.28, 0.14, 0.16), Color(0.95, 0.52, 0.45))


func refresh_pause() -> void:
	# Defer rebuilding until the current button signal is done.
	open_pause.call_deferred()


func tap_pause_title() -> void:
	var now := Time.get_ticks_msec()
	if now - last_pause_tap > 2500:
		pause_taps = 0
	last_pause_tap = now
	pause_taps += 1
	if pause_taps == 5:
		sfx.play_victory()
		open_cheats()


func confirm_restart() -> void:
	var n := int(save.progress.data.en_curso.nivel)
	var dialog := message("casual_restart", "casual_restart_question")
	dialog.add_cancel_button(tr_key("back"))
	dialog.confirmed.connect(func(): close_menu(); start_fresh(n))


func start_fresh(n: int) -> void:
	if save.close_attempt() == OK:
		start(n)
	else:
		message("casual_error", "casual_write")


func open_cheats() -> void:
	var content := menu_panel()
	cheats_visible = true
	menu_heading(content, tr_key("cheats"), func(): pass)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for id in CHEATS:
		var caption := tr_key("cheat_" + id)
		if id == "bot":
			caption = tr_key("cheat_bot_on" if cheat_bot else "cheat_bot_off")
		var item := combat_button(grid, caption, func(): apply_cheat(id),
			Color(0.24, 0.12, 0.2), Color(0.89, 0.57, 0.58))
		item.custom_minimum_size.x = 250
		item.add_theme_font_size_override("font_size", 18)
	combat_button(content, tr_key("resume_short"), close_menu, Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58))


func apply_cheat(id: String) -> void:
	if busy or not cheats_visible or board.state != "jugando":
		return
	var n := int(save.progress.data.en_curso.nivel)
	close_menu()
	match id:
		"bot":
			cheat_bot = not cheat_bot
			return
		"victoria":
			message("casual_win", tr_key("result_win", [3, board.score]), false)
			return
		"derrota":
			message("casual_lose", "casual_result_movimientos")
			return
		"presenta":
			var feature := CasualLevels.introduces(n)
			message("casual_help", "casual_rule_" + (feature if feature != "" else "rayo"))
			return
		"nivel_1", "nivel_10":
			var target := n + (1 if id == "nivel_1" else 10)
			if save.commit(func(p: CasualProgress):
				for stage in range(n, target):
					if p.stars_of(stage) == 0:
						p._set_stars(stage, 3)
				p.data.nivel = maxi(int(p.data.nivel), target)
				p.data.en_curso = {}) == OK:
				start(target)
			else:
				message("casual_error", "casual_write")
			return
		"caja", "potenciadores", "reiniciar_pot":
			if save.commit(func(p: CasualProgress):
				if id == "caja":
					p.data.caja = int(CasualData.cfg().caja.estrellas) - 1
				else:
					var count := int(CasualData.cfg().potenciadores.tope if id == "potenciadores" else CasualData.cfg().potenciadores.regalo)
					for key in TOOLS:
						p.data.potenciadores[key] = count) == OK:
				cheat_tools = cheat_tools or id != "caja"
				show_board()
			else:
				message("casual_error", "casual_write")
			return
	var moves_before_final := board.moves_left
	match id:
		"ganar":
			for goal in board.goals:
				goal.hecho = int(goal.n)
			board.score = maxi(board.score, int(save.progress.data.en_curso.definicion.estrellas[2]))
			board.state = "ganado"
		"perder":
			board.moves_left = 0
			board.lost_why = "movimientos"
			board.state = "perdido"
		"movimientos":
			board.add_moves(10)
		"especiales", "prismas":
			var cells := board._cells_where(func(i): return board.kind[i] == CasualBoard.CANDY and board.lock[i] == 0)
			cells.shuffle()
			var kinds := [CasualBoard.BOLT_H, CasualBoard.BOLT_V, CasualBoard.BUBBLE, CasualBoard.DRONE, CasualBoard.PRISM]
			for index in mini(cells.size(), 2 if id == "prismas" else 6):
				var i: int = cells[index]
				var kind: int = CasualBoard.PRISM if id == "prismas" else kinds[index % kinds.size()]
				board.kind[i] = kind
				if kind == CasualBoard.PRISM:
					board.colour[i] = -1
		"barajar":
			board._shuffle(false)
		_:
			return
	if save.checkpoint(board, "", moves_before_final) != OK:
		board = save.restore_board()
		message("casual_error", "casual_write")
		return
	show_board()
