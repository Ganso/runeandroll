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
var board_offset := Vector2.ZERO
var board_back := StyleBoxFlat.new()
var modal: RuneDialog
var piece_tip: PanelContainer
var held_control: Button
var held_at := 0
var held_shown := false
var held_description: Callable
var busy := false
var press_origin := Vector2.ZERO
var hold_possible := false
var down_at := 0
var last_action := 0
var hint := OUTSIDE
var hint_end := OUTSIDE
var advice: Label
var hint_rng := RandomNumberGenerator.new()
var textures := {}
var sfx := Sfx.new()
var music_level := -1
var fx := Fx.new()
var effect := ""
var effect_origin := Vector2.ZERO
var effect_end := Vector2.ZERO
var effect_progress := 0.0
const SPARKS := [Color("#ffc48b"), Color("#ffda69"), Color("#9bdaff"), Color("#8dffbb"), Color("#bd9dff"), Color("#fff3ad")]
var visual: CasualBoard
var pieces := {}
var glow: Array = []
var fast_finish := false
var finishing := false
var guide_marks: Array[Vector2i] = []
var guide_text := ""
var guide_step := {}
var guide_index := 0
var menu_overlay: Control
var pause_taps := 0
var last_pause_tap := 0
var cheats_visible := false
var cheat_bot := false
var cheat_tools := false
var quick_animations := false
const Options = preload("res://scripts/ui/opciones.gd")
var options: Options
var show_flashes: bool:
	get:
		return Sfx.flashes_enabled
	set(value):
		Sfx.flashes_enabled = value

const CHEATS := ["ganar", "nivel_1", "nivel_10", "perder", "movimientos", "especiales", "prismas",
	"barajar", "potenciadores", "reiniciar_pot", "caja", "bot", "victoria", "derrota", "presenta"]



func _ready() -> void:
	preload("res://scripts/sim/secure_save.gd")._replace("user://resume.json", JSON.stringify({"mode":"casual","index":0}))
	get_tree().quit_on_go_back = false
	var settings := ConfigFile.new()
	if settings.load("user://animations.cfg") == OK:
		quick_animations = settings.get_value("speed", "casual", false)
	add_child(sfx)
	fx.z_index = 4
	fx.font = RuneUi.SERIF
	add_child(fx)
	sfx.play_menu_music()
	sfx.start_music()
	last_action = Time.get_ticks_msec()
	var jump := int(get_tree().get_meta("casual_jump", 0))
	if jump > 0:
		get_tree().remove_meta("casual_jump")
	if save.load_error != OK:
		show_map()
		message("casual_error", "casual_corrupt")
	elif jump > 0:
		page = CasualLevels.episode(jump)
		show_map()
		request_level(jump)
	elif not save.progress.data.en_curso.is_empty():
		board = save.restore_board()
		show_board()
		present_level(int(save.progress.data.en_curso.nivel))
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
	_back()


func _notification(what: int) -> void:
	if not is_node_ready() or busy:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(surface) and not is_instance_valid(menu_overlay) and not is_instance_valid(modal):
		# Godot blocks add_child while propagating the pause notification.
		_pause_after_notification.call_deferred(surface)


func _pause_after_notification(previous_surface: Control) -> void:
	if is_inside_tree() and is_instance_valid(surface) and surface == previous_surface and not is_instance_valid(menu_overlay) and not is_instance_valid(modal):
		open_pause()


func _back() -> void:
	if is_instance_valid(options):
		options.back()
		return
	if is_instance_valid(modal):
		modal.canceled.emit()
	elif is_instance_valid(menu_overlay):
		close_menu()
	elif is_instance_valid(surface):
		open_pause()
	else:
		get_tree().change_scene_to_file("res://main.tscn")


func _process(_delta: float) -> void:
	if not is_instance_valid(surface) or busy or is_instance_valid(menu_overlay) or is_instance_valid(modal) or board == null or board.state != "jugando":
		return
	if is_instance_valid(held_control) and not held_shown and Time.get_ticks_msec() - held_at >= 450:
		held_shown = true
		held_description.call()
	if hold_possible and pressed != OUTSIDE and Time.get_ticks_msec() - down_at >= 450 and not is_instance_valid(piece_tip):
		show_piece_tip(pressed)
	if not guide_step.is_empty():
		surface.queue_redraw()
		return
	if cheat_bot and Time.get_ticks_msec() - last_action > 800:
		last_action = Time.get_ticks_msec()
		var next := CasualBot.choose(board, hint_rng)
		if next.has("tap"):
			act(next.tap)
		elif next.has("swap"):
			act(next.swap[0], next.swap[1])
		return
	if Time.get_ticks_msec() - last_action > 6000:
		var action := CasualBot.choose(board, hint_rng) if hint == OUTSIDE else {}
		if not action.is_empty():
			hint = action.tap if action.has("tap") else action.swap[0]
			hint_end = action.tap if action.has("tap") else action.swap[1]
			if is_instance_valid(advice) and board.moves_left > 3:
				advice.text = tr_key("idle_tap" if action.has("tap") else "idle_swap")
				advice.get_parent().get_parent().show()
			surface.queue_redraw()


func tr_key(key: String, args: Array = []) -> String:
	return I18n.t("casual_" + key, args)


func base() -> VBoxContainer:
	cancel_context_hold()
	pressed = OUTSIDE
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
	RuneUi.button_skin(item)
	item.pressed.connect(sfx.haptics.play.bind("tap"))
	item.pressed.connect(action)
	parent.add_child(item)
	return item


func label(parent: Control, title: String, font_size := 24) -> Label:
	var item := RuneUi.label_text(title, font_size, RuneUi.CREAM, font_size >= 24)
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


func message(title: String, body: String, translated := true, width := 632.0) -> RuneDialog:
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
	var dialog := RuneDialog.new()
	add_child(dialog)
	dialog.build(I18n.t(title), I18n.t(body) if translated else body, tr_key("continue"), width)
	modal = dialog
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	last_action = Time.get_ticks_msec()
	return dialog


func show_map() -> void:
	music_level = -1
	sfx.play_menu_music()
	var column := base()
	var heading := header_row(column)
	button(heading, tr_key("back"), func(): get_tree().change_scene_to_file("res://main.tscn")).custom_minimum_size.x = 130
	var title := RuneUi.label_text(tr_key("title"), 28, RuneUi.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_child(title)
	var stars_label := RuneUi.label_text("★ %d" % save.progress.total_stars(), 24, RuneUi.GOLD)
	stars_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.add_child(stars_label)
	button(heading, "?", show_help).custom_minimum_size.x = 56
	var actions := text_panel(column)
	if not save.progress.data.en_curso.is_empty():
		button(actions, tr_key("resume"), func(): board = save.restore_board(); show_board())
	var unlocked := int(save.progress.data.nivel)
	page = clampi(page, 0, (unlocked - 1) / CasualLevels.EPISODE)
	var nav := HBoxContainer.new()
	actions.add_child(nav)
	var previous := button(nav, "‹", func(): page -= 1; show_map())
	previous.custom_minimum_size = Vector2(88, 46)
	previous.disabled = page == 0
	var episode := label(nav, tr_key("episode", [page + 1]), 24)
	episode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	episode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	episode.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var following := button(nav, "›", func(): page += 1; show_map())
	following.custom_minimum_size = Vector2(88, 46)
	following.disabled = (page + 1) * CasualLevels.EPISODE >= unlocked
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for n in range(page * CasualLevels.EPISODE + 1, (page + 1) * CasualLevels.EPISODE + 1):
		var stars := save.progress.stars_of(n)
		var stage := button(grid, "", func(): request_level(n))
		stage.custom_minimum_size = Vector2(193, 128)
		stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage.disabled = n > unlocked
		var edge := RuneUi.GOLD if n == unlocked else (Color("#7fa888") if stars > 0 else Color("#a19070"))
		RuneUi.button_skin(stage, Color(0.16, 0.13, 0.25, 0.97), edge)
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 12
		content.offset_top = 8
		content.offset_right = -12
		stage.add_child(content)
		var level_label := label(content, tr_key("level", [n]), 24)
		if stage.disabled:
			level_label.modulate = Color(0.62, 0.60, 0.67)
			label(content, tr_key("locked"), 16)
			continue
		var definition := CasualLevels.generate(n)
		stage.tooltip_text = goal_text(definition.objetivos) + "\n" + tr_key("record", [save.progress.record_of(n)])
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(row)
		for goal in definition.objetivos:
			var icon := TextureRect.new()
			icon.texture = goal_icon(goal)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(26, 26)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		label(row, tr_key("moves_short", [int(definition.movimientos)]), 16).autowrap_mode = TextServer.AUTOWRAP_OFF
		content.add_child(RuneUi.label_text("★".repeat(stars) + "☆".repeat(3 - stars), 24, Color(1, 0.85, 0.32)))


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
		dialog.add_cancel_button(tr_key("cancel"))
		dialog.confirmed.connect(func(): start(n))
	else:
		start(n)


func start(n: int) -> void:
	var current: Dictionary = save.progress.data.en_curso
	if not current.is_empty() and current.nivel == n and current.resultado.is_empty():
		board = save.restore_board()
		show_board()
		present_level(n)
		return
	if not current.is_empty() and save.close_attempt() != OK:
		message("casual_error", "casual_write")
		return
	if save.start(n) != OK:
		message("casual_error", "casual_write")
		return
	board = save.restore_board()
	music_level = -1
	armed = ""
	selected = OUTSIDE
	hint = OUTSIDE
	hint_end = OUTSIDE
	last_action = Time.get_ticks_msec()
	show_board()
	present_level(n)


func present_level(n: int) -> void:
	if board.state != "jugando":
		return
	var definition: Dictionary = save.progress.data.en_curso.definicion
	var notices: Array[String] = []
	var feature := str(definition.get("presenta", CasualLevels.introduces(n)))
	if definition.has("presenta") or feature in ["losa", "combo", "cristal", "gatito", "candado", "dobles", "glitch", "virus"]:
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
		var body := "casual_lesson_prize" if id == "premio" else "casual_rule_" + id
		var dialog := message("casual_help", body)
		var acknowledge := func():
			if save.commit(func(p: CasualProgress): p.data.tutoriales.append(id)) != OK:
				message("casual_error", "casual_write")
				return
			present_next(notices)
		dialog.confirmed.connect(acknowledge)
		dialog.canceled.connect(acknowledge)
		return


func goal_help(goal: Dictionary) -> String:
	var progress := board.score if goal.tipo == "puntos" else int(goal.get("hecho",0))
	var done := int(goal.get("n",0)) > 0 and progress >= int(goal.n)
	return goal_text([goal]) + "\n" + tr_key("done" if done else "how_" + str(goal.tipo))


func goal_text(goals: Array) -> String:
	var lines := PackedStringArray()
	for goal in goals:
		var kind := str(goal.tipo)
		var progress := board.score if kind == "puntos" and board != null else int(goal.get("hecho", 0))
		var target := int(goal.get("n", 0))
		var name := tr_key("goal_" + kind)
		if kind == "recoger":
			name += " · " + tr_key("gem_" + GEMS[int(goal.color)])
		lines.append("%s   %d/%d" % [name, progress, target] if target > 0 else "%s   %d" % [name, progress])
	return "\n".join(lines)


func show_board() -> void:
	var column := base()
	var run: Dictionary = save.progress.data.en_curso
	if music_level != int(run.nivel):
		music_level = int(run.nivel)
		if run.definicion.etiqueta in ["dificil", "muy_dificil"]:
			sfx.play_boss_music()
		else:
			sfx.play_normal_music()
	build_combat_header(column)
	var status := text_panel(column)
	build_objectives(status, run)
	update_guide(run)
	if not run.definicion.get("guia", []).is_empty():
		var lesson_slot := Control.new()
		lesson_slot.custom_minimum_size.y = 76
		lesson_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(lesson_slot)
		if guide_text != "":
			var lesson_panel := text_panel(lesson_slot)
			lesson_panel.get_parent().set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var instruction := HBoxContainer.new()
			lesson_panel.add_child(instruction)
			var portrait := TextureRect.new()
			portrait.texture = preload("res://assets/ui/retrato_cosme.png")
			portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			portrait.custom_minimum_size = Vector2(52, 52)
			instruction.add_child(portrait)
			label(instruction, guide_text, 19).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	surface = Control.new()
	surface.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board_bounds = Rect2i()
	for i in CasualBoard.N:
		if board.mask[i] == 0:
			continue
		var cell := Rect2i(CasualBoard.cell(i), Vector2i.ONE)
		board_bounds = cell if not board_bounds.has_area() else board_bounds.merge(cell)
	board_offset = Vector2(0, -board_bounds.position.y * CELL)
	surface.custom_minimum_size = Vector2(CasualBoard.W, board_bounds.size.y) * CELL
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
	frame.position = Vector2(board_bounds.position) * CELL + board_offset - Vector2(28, 28)
	frame.size = (Vector2(board_bounds.size) * CELL + Vector2(56, 56)) / 0.72
	surface.add_child(frame)
	surface.draw.connect(draw_board)
	surface.gui_input.connect(board_input)
	surface.mouse_exited.connect(func():
		pressed = OUTSIDE
		hide_piece_tip())
	var board_margin := MarginContainer.new()
	board_margin.add_theme_constant_override("margin_top", 28)
	board_margin.add_theme_constant_override("margin_bottom", 28)
	column.add_child(board_margin)
	board_margin.add_child(surface)
	var tools := HBoxContainer.new()
	text_panel(column).add_child(tools)
	for tool in TOOLS:
		var count := int(save.progress.data.potenciadores[tool])
		var unlocked: bool = cheat_tools or int(save.progress.data.nivel) >= int(TOOLS[tool])
		var enabled := unlocked and count > 0 and board.state == "jugando"
		var caption := "%d" % count if unlocked else tr_key("level", [TOOLS[tool]])
		var action := func():
			if enabled:
				choose_tool(tool)
		var item := button(tools, caption, action)
		item.icon = texture(ART + tool + ".png")
		item.expand_icon = true
		item.custom_minimum_size = Vector2(0, 62)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		RuneUi.button_skin(item, RuneUi.BUTTON, RuneUi.GOLD if enabled else Color("#675771"), 16)
		item.modulate = Color("#ffd479") if armed == tool else (Color.WHITE if enabled else Color("#b4a9be"))
		var detail := tr_key("rule_" + tool) + "\n" + tr_key("stock", [count]) if unlocked else tr_key("rule_" + tool) + "\n" + tr_key("tool_locked", [TOOLS[tool]])
		bind_context(item, tr_key("help_" + tool), detail, item.icon, action)
	if armed != "":
		label(text_panel(column), tr_key("rule_" + armed), 19)
	if guide_step.is_empty() and armed == "" and board.state == "jugando":
		var advice_panel := text_panel(column)
		advice = label(advice_panel, tr_key("few_moves") if board.moves_left <= 3 else "", 17)
		advice_panel.get_parent().visible = board.moves_left <= 3
	if not run.resultado.is_empty():
		show_result(run)


func build_objectives(status: VBoxContainer, run: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	status.add_child(row)
	var move_box := VBoxContainer.new()
	move_box.custom_minimum_size.x = 112
	move_box.add_theme_constant_override("separation", 0)
	row.add_child(move_box)
	for caption: Label in [
		RuneUi.label_text(tr_key("level", [int(run.nivel)]), 16, RuneUi.GOLD, true),
		RuneUi.label_text(str(board.moves_left), 28, Color("#ffaaa1") if board.moves_left <= 3 else RuneUi.CREAM, true),
		RuneUi.label_text(tr_key("moves_label"), 16, RuneUi.CREAM)
	]:
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		move_box.add_child(caption)
	for goal in board.goals:
		var done := board.score if goal.tipo == "puntos" else int(goal.hecho)
		var remaining := maxi(0, int(goal.n) - done)
		var name := tr_key("goal_" + str(goal.tipo))
		if goal.tipo == "recoger":
			name = tr_key("gem_" + GEMS[int(goal.color)])
		var item := button(row, name + "\n" + (str(remaining) if remaining > 0 else "★"), func(): pass)
		item.icon = goal_icon(goal)
		item.expand_icon = true
		item.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.custom_minimum_size = Vector2(0, 80)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		RuneUi.button_skin(item, RuneUi.BUTTON, RuneUi.GOLD, 17)
		item.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		item.add_theme_color_override("font_color", RuneUi.GOLD if remaining == 0 else RuneUi.CREAM)
		bind_context(item, tr_key("objective"), goal_help(goal), item.icon, func():
			show_context(tr_key("objective"), goal_help(goal), item.icon, item.get_global_rect().get_center(), false))
	var score := HBoxContainer.new()
	status.add_child(score)
	label(score, tr_key("points", [board.score]), 17).autowrap_mode = TextServer.AUTOWRAP_OFF
	var track := ProgressBar.new()
	var thresholds: Array = run.definicion.estrellas
	track.max_value = maxf(1, float(thresholds.back()) * 1.1)
	track.value = board.score
	track.show_percentage = false
	track.custom_minimum_size.y = 25
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.add_theme_stylebox_override("background", RuneUi.box(Color("#241830"), Color("#846642"), 8, 1))
	track.add_theme_stylebox_override("fill", RuneUi.box(Color("#b18037"), RuneUi.GOLD, 8, 1))
	score.add_child(track)
	for threshold in thresholds:
		if int(threshold) <= 0:
			continue
		var mark := RuneUi.label_text("★" if board.score >= int(threshold) else "☆", 18, RuneUi.GOLD)
		var fraction := clampf(float(threshold) / track.max_value, 0.025, 0.97)
		track.add_child(mark)
		mark.anchor_left = fraction
		mark.anchor_right = fraction
		mark.offset_left = -9


func bind_context(item: Button, title: String, detail: String, icon: Texture2D, action: Callable) -> void:
	item.gui_input.connect(func(event: InputEvent):
		var mouse: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
		var touch: bool = event is InputEventScreenTouch and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch")
		if not mouse and not touch:
			return
		item.accept_event()
		if busy or is_instance_valid(modal) or is_instance_valid(menu_overlay):
			cancel_context_hold()
			return
		if event.pressed:
			held_control = item
			held_at = Time.get_ticks_msec()
			held_shown = false
			held_description = func(): show_context(title, detail, icon, item.get_global_rect().get_center(), false)
		elif held_control == item:
			var short := not held_shown and Time.get_ticks_msec() - held_at < 450
			cancel_context_hold()
			if short:
				action.call())
	item.mouse_exited.connect(func():
		if held_control == item:
			cancel_context_hold())


func cancel_context_hold() -> void:
	held_control = null
	held_description = Callable()
	hide_piece_tip()


func guide_cell(value: Variant, uid: int, from := OUTSIDE) -> Vector2i:
	if value is Array:
		return Vector2i(int(value[0]), int(value[1]))
	if value == "abajo" and from != OUTSIDE:
		return from + Vector2i.DOWN
	if value == "nuevo" and uid > 0:
		var slot := board.uid.find(uid)
		if slot >= 0:
			return CasualBoard.cell(slot)
	return OUTSIDE


func guide_targets(step: Dictionary, uid: int) -> Array[Vector2i]:
	if step.has("toca"):
		return [guide_cell(step.toca, uid)]
	var from := guide_cell(step.de, uid)
	return [from, guide_cell(step.a, uid, from)]


func guide_playable(step: Dictionary, targets: Array[Vector2i]) -> bool:
	for cell in targets:
		if not CasualBoard.inb(cell.x, cell.y) or board.mask[CasualBoard.idx(cell.x, cell.y)] == 0:
			return false
	if str(step.get("toca")) == "nuevo" or str(step.get("de")) == "nuevo":
		var cell := targets[0]
		return CasualBoard.is_special(board.kind[CasualBoard.idx(cell.x, cell.y)])
	return true


func update_guide(run: Dictionary) -> void:
	guide_marks.clear()
	guide_text = ""
	guide_step = {}
	var steps: Array = run.definicion.get("guia", [])
	var uid := int(run.get("guia_uid", 0))
	var level := int(run.nivel)
	var at_opening := board.score == 0 and board.moves_left == int(run.definicion.movimientos) + save.progress.mercy_moves(level)
	guide_index = int(run.get("guia_paso", 0 if at_opening else steps.size()))
	if board.state != "jugando" or guide_index >= steps.size() or "guia_%d" % level in save.progress.data.tutoriales:
		return
	var step: Dictionary = steps[guide_index]
	var targets := guide_targets(step, uid)
	if not guide_playable(step, targets):
		return
	guide_step = step
	guide_marks = targets
	var lesson := str(step.texto).trim_prefix("m3_tut_")
	if level == 3 and run.definicion.preset != CasualLevels.generate(3).preset:
		if lesson == "rayo":
			lesson = "legacy_special"
		elif lesson == "rayo_toca" and board.kind[CasualBoard.idx(targets[0].x, targets[0].y)] == CasualBoard.BUBBLE:
			lesson = "burbuja_toca"
	guide_text = tr_key("lesson_" + lesson)


func guide_allows(a: Vector2i, b: Vector2i, tool: String) -> bool:
	if guide_step.is_empty():
		return true
	if tool != str(guide_step.get("potenciador", "")):
		return false
	if guide_marks.size() == 1:
		return b == OUTSIDE and a == guide_marks[0]
	return (a == guide_marks[0] and b == guide_marks[1]) or (b == guide_marks[0] and a == guide_marks[1])


func show_result(run: Dictionary) -> void:
	var n := int(run.nivel)
	var won := board.state == "ganado"
	var summary := tr_key("result_win", [int(run.resultado.estrellas), board.score]) if won else tr_key("result_" + board.lost_why)
	if won and run.resultado.get("caja", false):
		summary += "\n" + tr_key("star_box")
	for id in run.resultado.get("potenciadores", {}):
		summary += "\n+%d · %s" % [run.resultado.potenciadores[id], tr_key("tool_" + id)]
	var result := stage_result(won, int(run.resultado.get("estrellas", 0)), summary)
	result.ok_button_text = tr_key("next_level" if won else "retry")
	result.confirmed.connect(func(): start_fresh(n + 1 if won else n))
	result.add_button(tr_key("map"), true, "map")
	if not won and save.progress.can_skip(n):
		result.add_button(tr_key("skip"), true, "skip")
	result.custom_action.connect(func(action: String):
		if action == "skip":
			if save.commit(func(p: CasualProgress): p.skip(n); p.data.en_curso = {}) != OK:
				message("casual_error", "casual_write")
				return
		elif save.close_attempt() != OK:
			message("casual_error", "casual_write")
			return
		result.queue_free()
		page = (int(save.progress.data.nivel) - 1) / CasualLevels.EPISODE
		show_map())


func stage_result(won: bool, stars: int, summary: String) -> RuneDialog:
	var result := message("casual_win" if won else "casual_lose", summary, false, 580)
	result.body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if won:
		var rating := RuneUi.label_text("★".repeat(stars) + "☆".repeat(3 - stars), 46, Color(1, 0.86, 0.32))
		rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		result.content.add_child(rating)
		result.content.move_child(rating, result.body.get_index())
	RuneUi.button_skin(result.primary, Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58))
	return result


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
	surface.draw_set_transform(board_offset)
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
			if model.tile[i] > 1:
				surface.draw_rect(rect.grow(-3), Color("#ac874c"), false, 2)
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
	if guide_marks.size() == 2:
		var from := Vector2(guide_marks[0]) * CELL + Vector2(35, 35)
		var to := Vector2(guide_marks[1]) * CELL + Vector2(35, 35)
		var direction := (to - from).normalized()
		var end := to - direction * (16.0 + 5.0 * sin(Time.get_ticks_msec() * 0.008))
		var wing := direction.orthogonal() * 9.0
		surface.draw_line(from + direction * 15.0, end, Color(1, 0.88, 0.32), 5, true)
		surface.draw_colored_polygon(PackedVector2Array([end, end - direction * 14 + wing, end - direction * 14 - wing]), Color(1, 0.88, 0.32))
	if visual != null:
		for piece in pieces.values():
			var rect := Rect2(piece.at * CELL + Vector2(4, 4), Vector2(62, 62))
			draw_piece(piece.kind, piece.colour, rect)
			if piece.get("coin", false):
				sprite(ART + "premio.png", Rect2(rect.position, Vector2(24, 24)))
			if piece.get("lock", false):
				sprite(ART + "candado.png", rect.grow(-8))
			if int(piece.get("virus", 0)) > 0:
				sprite(ART + "virus.png", rect.grow(-8))
		for cell in glow:
			surface.draw_circle(Vector2(cell) * CELL + Vector2(35, 35), 25, Color(1.0, 0.78, 0.44, 0.38 if show_flashes else 0.17))
		draw_effect()


func board_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not busy:
		sfx.haptics.play("tap")
	if is_instance_valid(menu_overlay):
		return
	if busy:
		if finishing and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
			fast_finish = true
		return
	if board.state != "jugando":
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if pressed == OUTSIDE or is_instance_valid(piece_tip):
			return
		var delta: Vector2 = event.position - press_origin
		if delta.length() > 16.0:
			hold_possible = false
		if delta.length() >= CELL * 0.35 and armed != "martillo":
			var direction := Vector2i(signi(int(delta.x)), 0) if absf(delta.x) > absf(delta.y) else Vector2i(0, signi(int(delta.y)))
			var from := pressed
			var target := from + direction
			pressed = OUTSIDE
			selected = OUTSIDE
			if CasualBoard.inb(target.x, target.y) and board.mask[CasualBoard.idx(target.x, target.y)] != 0:
				hint = OUTSIDE
				hint_end = OUTSIDE
				last_action = Time.get_ticks_msec()
				act(from, target, armed)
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
	var cell := Vector2i(((pointer - board_offset) / CELL).floor())
	if down:
		if not CasualBoard.inb(cell.x, cell.y) or board.mask[CasualBoard.idx(cell.x, cell.y)] == 0:
			return
		press_origin = pointer
		hold_possible = true
		pressed = cell
		down_at = Time.get_ticks_msec()
		return
	if not CasualBoard.inb(cell.x, cell.y) or board.mask[CasualBoard.idx(cell.x, cell.y)] == 0:
		hide_piece_tip()
		pressed = OUTSIDE
		return
	if pressed == OUTSIDE:
		return
	var was_held := is_instance_valid(piece_tip) or (hold_possible and Time.get_ticks_msec() - down_at >= 450)
	hide_piece_tip()
	if was_held:
		pressed = OUTSIDE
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
	pressed = OUTSIDE


func choose_tool(id: String) -> void:
	if busy or (not guide_step.is_empty() and id != guide_step.get("potenciador", "")):
		return
	if id in ["pila", "remezcla"]:
		act(Vector2i.ZERO, OUTSIDE, id)
	else:
		armed = "" if armed == id else id
		show_board()


func act(a: Vector2i, b := OUTSIDE, tool := "") -> void:
	pressed = OUTSIDE
	hide_piece_tip()
	if busy:
		return
	if not guide_allows(a, b, tool):
		selected = OUTSIDE
		sfx.play_invalid()
		surface.queue_redraw()
		return
	var before := board.to_dict()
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
		await bounce(a, b)
		surface.queue_redraw()
		return
	var tutorial := {}
	if not guide_step.is_empty():
		var uid := 0
		for step in result.steps:
			if step.t == "special_new" and (uid == 0 or step.c in guide_marks):
				uid = int(step.uid)
				if step.c in guide_marks:
					break
		var steps: Array = save.progress.data.en_curso.definicion.guia
		var next := guide_index + 1
		if next < steps.size() and not guide_playable(steps[next], guide_targets(steps[next], uid)):
			next = steps.size()
		tutorial = {"index": next, "uid": uid}
	if save.checkpoint(board, tool, moves_before_final, tutorial) != OK:
		board = save.restore_board()
		message("casual_error", "casual_write")
		return
	armed = ""
	busy = true
	guide_marks.clear()
	await play_steps(result.steps, before)
	busy = false
	last_action = Time.get_ticks_msec()
	show_board()


func set_visual(before: Dictionary) -> void:
	visual = CasualBoard.from_dict(before)
	pieces.clear()
	for i in CasualBoard.N:
		if visual.uid[i] > 0:
			pieces[visual.uid[i]] = {"kind": visual.kind[i], "colour": visual.colour[i],
				"at": Vector2(CasualBoard.cell(i)), "coin": visual.coin[i],
				"lock": visual.lock[i], "virus": visual.virus[i]}


func bounce(a: Vector2i, b: Vector2i) -> void:
	if quick_animations or not CasualBoard.inb(a.x, a.y) or not CasualBoard.inb(b.x, b.y):
		return
	var ua := board.uid[CasualBoard.idx(a.x, a.y)]
	var ub := board.uid[CasualBoard.idx(b.x, b.y)]
	if ua <= 0 or ub <= 0:
		return
	busy = true
	set_visual(board.to_dict())
	fast_finish = false
	await move_pieces({ua: b, ub: a}, 0.09)
	await move_pieces({ua: a, ub: b}, 0.09)
	visual = null
	pieces.clear()
	busy = false


func play_steps(steps: Array, before: Dictionary) -> void:
	set_visual(before)
	fast_finish = quick_animations
	finishing = false
	var last_wave := 0
	for step in steps:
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
				sfx.haptics.play("cast")
				pieces.erase(int(step.old))
				pieces[int(step.uid)] = {"kind": CasualBoard.KIND_NAMES.find(step.kind), "colour": step.colour, "at": Vector2(step.c)}
				await animate_effect("ring", step.c, step.c, 0.14)
			"convert", "final_bolt":
				if step.t == "final_bolt":
					finishing = true
					glow = [step.c]
					await animate_effect("bolt", step.c, step.c, 0.13)
				if pieces.has(int(step.uid)):
					pieces[int(step.uid)].kind = CasualBoard.KIND_NAMES.find(step.kind)
					if step.t == "convert" and show_flashes and not fast_finish:
						fx.burst(cell_screen(pieces[int(step.uid)].at), RuneUi.BLUE, 6)
			"activate":
				sfx.play_powerup(str(step.kind).begins_with("combo_") or step.kind == "prisma")
				glow = step.cells
				await animate_effect(str(step.kind), step.at, step.at, 0.26)
			"drone_fly":
				sfx.haptics.play("swap")
				glow = [step.to]
				await animate_effect("flight", step.from, step.to, 0.35)
			"clear":
				sfx.play_match(int(step.wave))
				glow = []
				var earned := 0
				for item in step.items:
					glow.append(item.c)
					earned += int(item.points)
					if not fast_finish:
						var at := cell_screen(item.c)
						if show_flashes:
							var color: Color = SPARKS[int(item.colour)] if int(item.colour) >= 0 else RuneUi.GOLD
							fx.burst(at, color, 8, 205.0, 0.38)
						if item.coin:
							fx.number("+1", at, RuneUi.GOLD, false, tr_key("help_premio"))
				if not fast_finish and not glow.is_empty():
					var at := cell_screen(glow[0])
					if int(step.wave) > 1 and int(step.wave) > last_wave:
						var center := Vector2(board_bounds.get_center()) - Vector2(0, 0.6)
						if show_flashes:
							fx.exclaim(tr_key("cascade", [int(step.wave)]), cell_screen(center), [RuneUi.GOLD, RuneUi.BLUE])
						else:
							fx.number(tr_key("cascade", [int(step.wave)]), cell_screen(center), RuneUi.GOLD)
					elif earned > 0:
						fx.number("+%d" % earned, at, RuneUi.GOLD)
					await animate_effect("ring", glow[0], glow[0], 0.14)
				last_wave = maxi(last_wave, int(step.wave))
				for item in step.items:
					pieces.erase(int(item.uid))
			"hit":
				sfx.haptics.play("break")
				var i := CasualBoard.idx(step.c.x, step.c.y)
				if show_flashes and not fast_finish:
					fx.burst(cell_screen(step.c), RuneUi.GOLD if step.what == "losa" and int(step.left) == 0 else RuneUi.BLUE, 10)
				match step.what:
					"candado":
						visual.lock[i] = 0
						for piece in pieces.values():
							if piece.at == Vector2(step.c):
								piece.lock = false
					"losa":
						visual.tile[i] = int(step.left)
					"cristal", "glitch":
						visual.layers[i] = int(step.left)
						if int(step.left) == 0:
							for uid in pieces.keys():
								if pieces[uid].at == Vector2(step.c):
									pieces.erase(uid)
			"fall":
				var paths := {}
				for move in step.moves:
					paths[int(move.uid)] = move.path
				for spawn in step.spawns:
					pieces[int(spawn.uid)] = {"kind": CasualBoard.KIND_NAMES.find(spawn.kind),
						"colour": spawn.colour, "at": Vector2(spawn.path[0]), "coin": spawn.coin}
					paths[int(spawn.uid)] = spawn.path
				await fall_pieces(paths)
			"shuffle":
				sfx.haptics.play("chain")
				var targets := {}
				for move in step.moves:
					targets[int(move.uid)] = move.to
				await move_pieces(targets, 0.24)
			"exit":
				sfx.haptics.play("heal")
				await animate_effect("ring", step.c, step.c, 0.21)
				pieces.erase(int(step.uid))
			"glitch_spread":
				sfx.haptics.play("invalid")
				pieces.erase(int(step.uid))
				pieces[int(step.new)] = {"kind": CasualBoard.GLITCH, "colour": -1, "at": Vector2(step.to)}
			"virus_tick":
				sfx.haptics.play("tap")
				for tick in step.cells:
					visual.virus[CasualBoard.idx(tick[0].x, tick[0].y)] = int(tick[1])
					for piece in pieces.values():
						if piece.at == Vector2(tick[0]):
							piece.virus = int(tick[1])
		surface.queue_redraw()
		glow.clear()
	visual = null
	pieces.clear()
	finishing = false
	if board.state == "ganado":
		sfx.haptics.play("victory")
		sfx.play_victory()
		if show_flashes and not fast_finish:
			fx.confetti(Rect2(cell_screen(board_bounds.position), Vector2(board_bounds.size) * CELL), 36, SPARKS)
	elif board.state == "perdido":
		sfx.haptics.play("defeat")
		sfx.play_defeat()


func cell_screen(cell: Vector2) -> Vector2:
	return surface.get_global_transform() * ((cell + Vector2(0.5, 0.5)) * CELL + board_offset)


func animate_effect(kind: String, from: Vector2, to: Vector2, duration: float) -> void:
	if fast_finish:
		return
	effect = kind
	effect_origin = (from + Vector2(0.5, 0.5)) * CELL
	effect_end = (to + Vector2(0.5, 0.5)) * CELL
	var tween := create_tween()
	tween.tween_method(func(t: float):
		effect_progress = t
		surface.queue_redraw(), 0.0, 1.0, duration)
	await tween.finished
	effect = ""


func draw_effect() -> void:
	if effect.is_empty():
		return
	var tint := Color(RuneUi.GOLD, (1.0 - effect_progress) * (0.95 if show_flashes else 0.5))
	match effect:
		"flight":
			var apex := (effect_origin + effect_end) * 0.5 - Vector2(0, 90)
			var at := Fx.bezier(effect_origin, apex, effect_end, effect_progress)
			var trail := Fx.bezier(effect_origin, apex, effect_end, maxf(0, effect_progress - 0.14))
			surface.draw_line(trail, at, tint, 6, true)
			sprite(ART + "dron.png", Rect2(at - Vector2(27, 27), Vector2(54, 54)))
		"rayo_h", "rayo_v":
			var axis := Vector2.RIGHT if effect == "rayo_h" else Vector2.DOWN
			var reach := CELL * maxf(1, effect_progress * CasualBoard.W)
			for cell in glow:
				var at := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
				if at.distance_to(effect_origin) <= reach:
					surface.draw_line(at - axis * CELL * 0.5, at + axis * CELL * 0.5, tint, 10, true)
		"prisma", "bolt":
			var points := glow if effect == "prisma" else [effect_origin / CELL - Vector2(0.5, 0.5)]
			for cell in points:
				var at := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
				var origin := effect_origin if effect == "prisma" else effect_origin - Vector2(0, 120)
				surface.draw_line(origin, at, tint, 4, true)
		_:
			var radius := 150.0 if effect == "burbuja" or effect.begins_with("combo_") else 43.0
			surface.draw_arc(effect_origin, lerpf(8, radius, effect_progress), 0, TAU, 48, tint, 5, true)


func fall_pieces(paths: Dictionary) -> void:
	var longest := 1
	for path in paths.values():
		longest = maxi(longest, path.size() - 1)
	if not fast_finish:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_method(func(t: float):
			for uid in paths:
				if not pieces.has(uid):
					continue
				var path: Array = paths[uid]
				var progress := minf(t * longest, path.size() - 1)
				var segment := int(progress)
				var next := mini(segment + 1, path.size() - 1)
				pieces[uid].at = Vector2(path[segment]).lerp(Vector2(path[next]), progress - segment)
			surface.queue_redraw(), 0.0, 1.0, clampf(0.11 * longest, 0.17, 0.54))
		await tween.finished
	for uid in paths:
		if pieces.has(uid):
			pieces[uid].at = Vector2(paths[uid].back())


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


func hide_piece_tip() -> void:
	if is_instance_valid(piece_tip):
		piece_tip.queue_free()
		piece_tip = null


func show_piece_tip(cell: Vector2i) -> void:
	if not CasualBoard.inb(cell.x, cell.y):
		return
	var i := CasualBoard.idx(cell.x, cell.y)
	if board.mask[i] == 0:
		return
	var kind: String = CasualBoard.KIND_NAMES[board.kind[i]]
	var id: String = "rayo" if kind.begins_with("rayo_") else kind
	var title := tr_key("help_" + id)
	var detail := tr_key("rule_" + id)
	var icon: Texture2D
	if id in ["dron", "gatito", "cristal", "glitch"]:
		icon = texture(ART + id + ".png")
	elif kind in ["rayo_h", "rayo_v", "burbuja", "prisma"]:
		var art_id: String = SPECIALS[["rayo_h", "rayo_v", "burbuja", "prisma"].find(kind)]
		icon = texture("res://assets/ui/potenciador_%s.png" % art_id)
	if kind == "caramelo":
		title = tr_key("gem_" + GEMS[board.colour[i]])
		detail = tr_key("rule_swipe")
		icon = goal_icon({"tipo": "recoger", "color": board.colour[i]})
	elif kind == "vacio":
		title = tr_key("piece_vacio")
		detail = ""
	var modifiers: Array[String] = []
	for row: Array in [[board.coin[i], "premio"], [board.lock[i], "candado"], [board.virus[i], "virus"], [board.tile[i], "losa"]]:
		if int(row[0]) > 0:
			var name := tr_key("help_" + str(row[1]))
			if row[1] in ["virus", "losa"]:
				name += " (%d)" % row[0]
			modifiers.append(name + " · " + tr_key("rule_" + str(row[1])))
	if board.layers[i] > 0:
		modifiers.append(tr_key("layers", [board.layers[i]]))
	if not modifiers.is_empty():
		detail += "\n" + "\n".join(modifiers)
	var at := cell_screen(cell)
	show_context(title, detail, icon, at)


func show_context(title: String, detail: String, icon: Texture2D, at: Vector2, above := true) -> void:
	hide_piece_tip()
	piece_tip = PanelContainer.new()
	piece_tip.custom_minimum_size.x = 420
	piece_tip.z_index = 5
	piece_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := RuneUi.box(Color(0.08, 0.06, 0.12, 0.97), Color(0.95, 0.8, 0.38), 14, 3)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	piece_tip.add_theme_stylebox_override("panel", style)
	add_child(piece_tip)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece_tip.add_child(row)
	if icon != null:
		var picture := TextureRect.new()
		picture.texture = icon
		picture.custom_minimum_size = Vector2(44, 44)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var heading := RuneUi.label_text(title, 19, RuneUi.GOLD, true)
	var body := RuneUi.label_text(detail, 15, Color(0.92, 0.92, 0.95))
	for item in [heading, body]:
		item.custom_minimum_size.x = 332
		item.size.x = 332
		words.add_child(item)
	var tip := piece_tip
	tip.resized.connect(func():
		var y := at.y - tip.size.y - 42 if above or at.y > size.y * 0.55 else at.y + 42
		tip.position = Vector2(clampf(at.x - tip.size.x * 0.5, 12, size.x - tip.size.x - 12),
			clampf(y, 12, maxf(12, size.y - tip.size.y - 12))))
	tip.reset_size()


func show_help() -> void:
	cancel_context_hold()
	var dialog := message("casual_quick_guide", "", false, 660)
	dialog.ok_button_text = tr_key("understood")
	var info := PanelContainer.new()
	var info_style := RuneUi.box(Color(0.18, 0.14, 0.08, 0.96), RuneUi.GOLD, 12, 2)
	info_style.content_margin_left = 14
	info_style.content_margin_right = 14
	info_style.content_margin_top = 12
	info_style.content_margin_bottom = 12
	info.add_theme_stylebox_override("panel", info_style)
	info.add_child(RuneUi.label_text(tr_key("hold_help"), 15, RuneUi.CREAM))
	dialog.add_content(info)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = minf(814, size.y - 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_content(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	help_group(content, "help_board", Color(0.45, 0.95, 0.65), [
		["start", "res://assets/gemas/estrella.png"],
		["swipe", "res://assets/gemas/espada.png"], ["premio", ART + "premio.png"]])
	help_group(content, "help_specials", Color(0.45, 0.88, 1.0), [
		["combo", "res://assets/gemas/estrella.png"],
		["rayo", "res://assets/ui/potenciador_filo_h.png"], ["burbuja", "res://assets/ui/potenciador_estallido.png"],
		["prisma", "res://assets/ui/potenciador_destino.png"], ["dron", ART + "dron.png"]])
	help_group(content, "help_hazards", Color(1.0, 0.56, 0.45), [
		["losa", ART + "losa.png"], ["cristal", ART + "cristal.png"], ["gatito", ART + "gatito.png"],
		["candado", ART + "candado.png"], ["glitch", ART + "glitch.png"], ["virus", ART + "virus.png"]])
	help_group(content, "help_tools", Color(1.0, 0.82, 0.42), [
		["potenciadores", "res://assets/gemas/estrella.png"],
		["martillo", ART + "martillo.png"], ["guante", ART + "guante.png"],
		["remezcla", ART + "remezcla.png"], ["pila", ART + "pila.png"]])


func help_group(content: VBoxContainer, title: String, color: Color, rows: Array) -> void:
	content.add_child(RuneUi.label_text(tr_key(title), 19, color, true))
	for row in rows:
		RuneUi.help_row(content, texture(row[1]), tr_key("help_" + str(row[0])), tr_key("rule_" + str(row[0])))


func combat_button(parent: Control, title: String, action: Callable, fill: Color, border: Color) -> Button:
	var item := button(parent, title, action)
	RuneUi.button_skin(item, fill, border)
	return item


func header_row(column: VBoxContainer) -> HBoxContainer:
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
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.offset_top = 18
	row.offset_bottom = -18
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)
	return row


func build_combat_header(column: VBoxContainer) -> void:
	var row := header_row(column)
	var fill := Color(0.14, 0.11, 0.22, 0.94)
	var gold := Color(0.85, 0.68, 0.34)
	var menu := combat_button(row, tr_key("menu"), func():
		if not busy:
			show_map(), fill, gold)
	menu.custom_minimum_size.x = 130
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	cancel_context_hold()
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
	var style := RuneUi.box(Color(0.1, 0.08, 0.16, 0.97), Color(0.95, 0.78, 0.35), 20, 3)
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
	combat_button(content, I18n.t("options"), open_options, settings, blue)
	combat_button(content, tr_key("fast_on" if quick_animations else "fast_off"), func():
		quick_animations = not quick_animations
		var prefs := ConfigFile.new()
		prefs.load("user://animations.cfg")
		prefs.set_value("speed", "casual", quick_animations)
		if prefs.save("user://animations.cfg") != OK:
			message("casual_error", "casual_write")
			return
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
	dialog.ok_button_text = tr_key("restart")
	dialog.add_cancel_button(tr_key("cancel"))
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
			RuneUi.BUTTON, RuneUi.BLUE)
		item.custom_minimum_size.x = 250
		item.add_theme_font_size_override("font_size", 18)
	combat_button(content, tr_key("resume_short"), close_menu, Color(0.32, 0.16, 0.18), Color(0.95, 0.55, 0.45))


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
			stage_result(true, 3, tr_key("result_win", [3, board.score]))
			return
		"derrota":
			stage_result(false, 0, tr_key("result_movimientos"))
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

func open_options() -> void:
	options = Options.new()
	add_child(options)
	options.selected.connect(func(_action):
		options.queue_free()
		options = null
	)
	options.open(sfx, false)
