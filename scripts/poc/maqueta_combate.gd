extends Node2D
## Interactive combat vertical slice 0.2.0 (docs/INTERFAZ.md & docs/GDD.md):
## pure 5e-inspired Rules, 4 heroes with unique runes, level-up choices (1-5), Boss Rasca & enemy rosters,
## power-ups + combos + badges, bombs with fuse, traps, board lock indicator, long-press help, hint & auto-shuffle.
##
##   godot --path . -- [--heroe=ulf|hildur|theobald|elowen] [--enemigos=1..4] [--oleada=N]
##                     [--captura=<png> --segundos=<s>] [--semilla=<n>] [--selector=1] [--subida=1] [--ayuda=1]
##                     [--tutorial=1..8] [--forma=<nombre>]

const W := 720.0
const SHINE := preload("res://shaders/brillo_gema.gdshader")
const POWER := preload("res://shaders/potenciador.gdshader")
const RUNES := {
	"furia": "res://assets/ui/runa_furia.png",
	"temerario": "res://assets/ui/runa_temerario.png",
	"vacia": "res://assets/ui/runa_vacia.png",
}
const HEADER := 96.0
const CELL := 80.0
const BOARD_Y := 112.0
const BOARD_X := 40.0
const RUNES_Y := 770.0
const ARENA_Y := 862.0
const ROUND := 6.0
const KINDS := ["espada", "escudo", "pocion", "mana", "oro", "estrella"]
const COLOURS := {
	"espada": Color(0.92, 0.3, 0.25),
	"escudo": Color(0.3, 0.55, 0.95),
	"pocion": Color(0.3, 0.82, 0.42),
	"mana": Color(0.62, 0.4, 0.95),
	"oro": Color(1.0, 0.78, 0.2),
	"estrella": Color(0.95, 0.95, 1.0),
}
const WEIGHTS := {"espada": 5, "escudo": 2, "pocion": 2, "mana": 2, "oro": 1, "estrella": 1}
const SLOTS := {
	1: [[0.70, 0]],
	2: [[0.62, 0], [0.86, 1]],
	3: [[0.58, 0], [0.84, 0], [0.72, 1]],
	4: [[0.56, 0], [0.81, 0], [0.68, 1], [0.91, 1]],
}
const HERO_MAX := 380.0
const HERO_ORDER := ["ulf", "hildur", "theobald", "elowen"]
var hard_difficulty := false
var difficulty_btn: Label
var wave_hard := false
var rng := RandomNumberGenerator.new()
# Visual timing must never advance the combat dice stream.
var visual_rng := RandomNumberGenerator.new()
var H := 1280.0
var fx: Fx
var sfx: Sfx
var arena: Node2D
var arena_bg: TextureRect
var reflection_surface := ""
var arena_clip_size := Vector2.ZERO
var board_layer: Node2D
var board_cells_node: Node2D
var board_bg_panel: Panel
var board_frame: NinePatchRect
var board_lock_pill: Panel
var gems_layer: Node2D
var hazards_layer: Node2D
var current_shape := "cuadro8"
var active_cells := {}
var active_colors := 6
var cell_px := 80.0
var board_ox := 40.0
var board_oy := 112.0
var hero: Combatant
var enemies: Array[Combatant] = []
var target := 0
var dice: Die3D
var gems := {}
var specials := {}              # Vector2i -> "filo_h" | "filo_v" | "estallido" | "destino"
var special_badges := {}        # Vector2i -> Sprite2D
var traps := {}                 # Vector2i -> {"kind": "escarcha"|"telarana", "node": Panel}
var bombs := {}                 # Vector2i -> {"turns": int, "node": Panel, "label": Label}
var gem_tex := {}
const LOG_RIBBON_HEIGHT := 48.0
var log_label: Label

var hero_id := "ulf"
var hero_explicit := false
var hero_level := 1
var hero_subclass := ""
var subclass_rune: Dictionary = {}
var ultimate_rune: Dictionary = {}
var retry_losses := 0
var rasca_phase2 := false
var rasca_lair_counter := 0
var bonus_atk := 0
var bonus_dmg := 0
var bonus_ac := 0
var extra_attack := false
var hp := 14
var hp_max := 14
var temp_hp := 0
var mana := 1
var max_mana := 10
var gold := 37
var xp := 0
var wave := 1
var wave_token := 0
var guard := 0

var hp_bar: ColorRect
var hp_ghost: ColorRect
var temp_bar: ColorRect
var hp_text: Label
var mana_pips: Array[ColorRect] = []
var gold_label: Label
var wave_label: Label
var orbit_ward := false
var chimes: Array[String] = []
var chime_strip: Panel
var chime_icons: Array[TextureRect] = []
var xp_label: Label
var xp_rem_label: Label
var xp_bar_bg: ColorRect
var xp_bar_fill: ColorRect
var rune_panels: Array[Panel] = []
var rune_icons: Array[TextureRect] = []
var rune_names: Array[Label] = []
var rune_costs: Array[Label] = []
var guard_bubble: Sprite2D

var busy := false
var celebrating := false
var dying := false
var death_successes := 0
var death_failures := 0
var death_timer := 0.0
var death_pips_ok: Array[Panel] = []
var death_pips_fail: Array[Panel] = []
var death_box: Control
var arena_dim: ColorRect
var cosme_panel: Control
var cosme_dim: ColorRect
var cosme_quote_lbl: Label
var dialogue_dim: ColorRect
var dialogue_panel: Panel
var dialogue_portrait: TextureRect
var dialogue_speaker_lbl: Label
var dialogue_role_lbl: Label
var dialogue_body_lbl: Label
var dialogue_next_lbl: Label
var dialogue_queue: Array[Dictionary] = []
var dialogue_idx := 0
var dialogue_on_finish: Callable = Callable()

var board_lock_veil: Panel
var board_lock_label: Label

var next_move := 1.6
var clock := 0.0
var capture_path := ""
var capture_at := 0.0
var force_selector := false
var force_auto := false
var force_levelup := false
var force_help := false
var force_quick_help := false
var force_traps := false
var force_boosters := false
var force_cheats := false
var force_layers := false
var force_map := false
var force_map_chapter := 0
var force_preview_node := -1
var force_exp_shop := false
var force_intro := false
var force_title := false
var force_tutorial := 0
var force_forma := ""
var force_levels := false
var force_level := 0
var force_hero_level := 0
var force_pause := false
var force_levels_shop := false
var force_reset := false
var force_dialogue := ""
var level_mode := false
var current_level_num := 1
var current_level_def: Dictionary = {}
var moves_left := 0
var moves_max := 0
var level_progress: Dictionary = {}
var levels_overlay: Control
var levels_ep := 0
var league_label: Label
var league_rivals: Array[Label] = []
var levels_title_lbl: Label
var levels_stars_lbl: Label
var levels_cards: Array[Panel] = []
var levels_card_nums: Array[Label] = []
var levels_card_tags: Array[Label] = []
var levels_card_stars: Array[Label] = []
var levels_hero_portrait: TextureRect
var levels_hero_lbl: Label
var map_hero_portrait: TextureRect
var map_hero_lbl: Label
var selector_return_mode := ""
var last_expedition_mode := false
var moves_badge: Panel
var moves_label: Label
var level_result_dim: ColorRect
var level_result_panel: Panel
var level_result_title: Label
var level_result_stars: Label
var level_result_info: Label
var level_result_next_lbl: Label
var levels_shop_btn_lbl: Label
var levels_shop_dim: ColorRect
var levels_shop_panel: Panel
var levels_shop_gold_lbl: Label
var levels_shop_item_lbls: Array[Label] = []
var levels_shop_after_victory := false
var reset_dim: ColorRect
var reset_panel: Panel
const Options = preload("res://scripts/ui/opciones.gd")
var options: Options
var intro_active := false
var tutorial_active := false
var tutorial_step := 0
var guide_steps: Array = []
var guide_idx := 0
var last_special_cell := Vector2i(-1, -1)
var bomb_guide_from := Vector2i(-1, -1)
var bomb_guide_to := Vector2i(-1, -1)
var guide_overlay: Control
var guide_dim_rects: Array[ColorRect] = []
var guide_hl_a: Panel
var guide_hl_b: Panel
var guide_arrow: Line2D
var guide_arrow_head: Polygon2D
var guide_pill: Panel
var guide_pill_lbl: Label
var guide_skip_btn: Panel
var tut_card_dim: ColorRect
var tut_card_panel: Panel
var tut_card_title: Label
var tut_card_body: Label
var tut_card_btn_ok: Panel
var tut_card_btn_ok_lbl: Label
var tut_card_btn_skip: Panel
var tut_card_is_intro := false
var cursed_tip_shown := false
var tut_card_bomb_dropped := false
var guide_pulse_t := 0.0
var expedition_active := false
var exp_state: Dictionary = {}
var exp_wave_idx := 0
var exp_wave_total := 1
var n_enemies := 3
var next_shine := 1.0
var serif: Font
var sans: Font

var furia_left := 0
var reckless := false
var smite_ready := false
var counter_target: Combatant
var shield_enabled := true
var health_history: Array[String] = []
var fast_combat := false
var speed_label: Label
var speed_active := false
var save_banner: Label
var prepared := {}
var spent_this_wave := {}
var combo_first := ""
var ember_gem: Sprite2D
var board_power_used := false
var power_window: ColorRect
var power_title: Label
var power_focus: Control

const MARK_TURNS := 3
var mark_left := 0
var thorns_extension_used := false
var marked_enemy: Combatant = null
var aura: Sprite2D

var auto_play := false
var quiet_mode := true
var selected := Vector2i(-1, -1)
var sel_box: Panel
var drag_from := Vector2i(-1, -1)
var drag_start := Vector2.ZERO
var drag_moved := false
var idle_hint_timer := 0.0

var hold_active := false
var hold_timer := 0.0
var hold_pos := Vector2.ZERO
var help_shown := false
var help_panel: Panel
var help_title: Label
var lang_btn: Label
var help_body: Label

var portrait_rect: TextureRect
var auto_btn: Label
var pace_btn: Label
var options_btn: Label
var pause_dim: ColorRect
var pause_panel: Panel
var cheats_unlocked := false
var pause_title_taps := 0
var pause_tap_time := 0.0
var hero_h := 320.0

var journal: Array[Dictionary] = []
var journal_move := 1
var journal_rows: VBoxContainer
var roll_history: Array[String] = []
var log_drawer: Control
var log_drawer_text: Label
var selector_overlay: Control
var levelup_panel: Panel
var levelup_dim: ColorRect
var levelup_title: Label
var levelup_hint: Label
var levelup_opt_a_title: Label
var levelup_opt_a_desc: Label
var levelup_opt_b_title: Label
var levelup_opt_b_desc: Label
var pending_levelup := 0
var levelup_auto_timer := 0.0
var cheats_panel: Panel
var cheat_message: Label
var cheat_level_button: Button
var cheat_level_pending := false
var cheats_dim: ColorRect
var title_overlay: Control
var casual_intro: Control
var first_language: RuneDialog
var casual_mode_cards: Array[Control] = []
var force_casual_intro := false
const CASUAL_INTRO_PATH := "user://presentacion_menu.json"
const TITLE_HELP_BUTTON := Rect2(510, 18, 56, 56)
const CASUAL_BUTTON := Rect2(90, 412, 540, 70)
var map_overlay: Control
var map_bg_rect: TextureRect
var map_title_lbl: Label
var map_status_lbl: Label
var map_reset_lbl: Label
var map_nodes_layer: Control
var map_chapter_loaded := 0
var map_paths_node: Node2D
var map_path_lines: Array[Line2D] = []
var map_path_edges: Array[Vector2i] = []
var map_node_centers: Array[Vector2] = []
var map_node_panels: Array[Panel] = []
var map_node_titles: Array[Label] = []
var map_node_subs: Array[Label] = []
var map_node_badges: Array[Label] = []
var map_hero_token: Panel
var map_hero_token_img: TextureRect
var pulleys := preload("res://scripts/ui/poleas.gd").new()
var road_dim: ColorRect
var road_titles := {}
var road_art: TextureRect
var road_portrait: TextureRect
var road_choices := {}
var event_panel: Panel
var event_body: Label
var event_btn_lbl: Label
var event_resolved := false
var camp_panel: Panel
var camp_body: Label
var camp_btn_lbl: Label
var camp_resolved := false
var shop_panel: Panel
var shop_gold_lbl: Label
var shop_continue_lbl: Label
var shop_item_btns: Array[Panel] = []
var shop_item_lbls: Array[Label] = []
var node_preview_panel: Panel
var node_preview_title: Label
var node_preview_type: Label
var preview_actions: Array[Panel] = []
var node_preview_body: Label
var node_preview_icon: TextureRect
var node_preview_idx := -1
var lock_layer: CanvasLayer
var hud_layer: CanvasLayer
var fx_layer: CanvasLayer
var overlay_layer: CanvasLayer
var tooltip_layer: CanvasLayer
var quick_help_dim: ColorRect
var quick_help_panel: Panel
var loading_layer: CanvasLayer
var loading_die: TextureRect
var loading_lbl: Label
var loading_t := 0.0
var auto_modal_timer := 0.0
var _auto_modal_key := ""


const Saves = preload("res://scripts/sim/partidas.gd")


func _ready() -> void:
	if not Saves.recover():
		set_process(false)
		set_process_input(false)
		OS.alert(I18n.pick("No se pudo recuperar la partida. Libera espacio y vuelve a abrir el juego.", "Could not restore the save. Free some space and reopen the game."))
		get_tree().quit(1)
		return
	get_tree().quit_on_go_back = false
	var settings := ConfigFile.new()
	if settings.load("user://animations.cfg") == OK:
		fast_combat = settings.get_value("speed", "combat", false)
	var seed := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			capture_path = a.get_slice("=", 1)
		elif a.begins_with("--segundos="):
			capture_at = float(a.get_slice("=", 1))
		elif a.begins_with("--enemigos="):
			n_enemies = clampi(int(a.get_slice("=", 1)), 1, 4)
		elif a.begins_with("--oleada="):
			wave = maxi(1, int(a.get_slice("=", 1)))
		elif a.begins_with("--semilla="):
			seed = int(a.get_slice("=", 1))
		elif a.begins_with("--heroe="):
			var candidate := a.get_slice("=", 1).to_lower()
			if Rules.HEROES.has(candidate):
				hero_id = candidate
				hero_explicit = true
		elif a.begins_with("--selector="):
			force_selector = a.get_slice("=", 1) == "1"
		elif a.begins_with("--subida="):
			force_levelup = a.get_slice("=", 1) == "1"
		elif a.begins_with("--ayuda="):
			force_help = a.get_slice("=", 1) == "1"
		elif a.begins_with("--guia="):
			force_quick_help = a.get_slice("=", 1) == "1"
		elif a.begins_with("--trampas="):
			force_traps = a.get_slice("=", 1) == "1"
		elif a.begins_with("--potenciadores="):
			force_boosters = a.get_slice("=", 1) == "1"
		elif a.begins_with("--trucos="):
			force_cheats = a.get_slice("=", 1) == "1"
			if force_cheats:
				cheats_unlocked = true
		elif a.begins_with("--capas="):
			force_layers = a.get_slice("=", 1) == "1"
		elif a.begins_with("--mapa="):
			var mv := int(a.get_slice("=", 1))
			if mv >= 1:
				force_map = true
				force_map_chapter = mv
		elif a.begins_with("--vista_nodo="):
			force_preview_node = int(a.get_slice("=", 1))
		elif a.begins_with("--tienda_exp="):
			force_exp_shop = a.get_slice("=", 1) == "1"
		elif a.begins_with("--intro="):
			force_intro = a.get_slice("=", 1) == "1"
		elif a == "--presentacion-menu=1":
			force_casual_intro = true
		elif a.begins_with("--portada="):
			force_title = a.get_slice("=", 1) == "1"
		elif a.begins_with("--tutorial="):
			force_tutorial = clampi(int(a.get_slice("=", 1)), 1, BoardShapes.tutorial_steps().size())
		elif a.begins_with("--forma="):
			force_forma = a.get_slice("=", 1)
		elif a.begins_with("--niveles="):
			force_levels = a.get_slice("=", 1) == "1"
		elif a.begins_with("--nivel="):
			force_level = maxi(CombatLevels.FIRST_PROCEDURAL, int(a.get_slice("=", 1)))
		elif a.begins_with("--nivel_heroe="):
			force_hero_level = clampi(int(a.get_slice("=", 1)), 1, 8)
		elif a.begins_with("--pausa="):
			force_pause = a.get_slice("=", 1) == "1"
		elif a.begins_with("--tienda_niveles="):
			force_levels_shop = a.get_slice("=", 1) == "1"
		elif a.begins_with("--reiniciar="):
			force_reset = a.get_slice("=", 1) == "1"
		elif a.begins_with("--dialogo="):
			force_dialogue = a.get_slice("=", 1)
		elif a.begins_with("--idioma="):
			I18n.set_lang(a.get_slice("=", 1), false)
		elif a.begins_with("--auto="):
			force_auto = a.get_slice("=", 1) == "1"

	var version := str(ProjectSettings.get_setting("application/config/version"))
	var seen := Storage.read("user://news.json", func(d): return d.has("version"))
	updated_game = seen.get("version","") != version and (FileAccess.file_exists(Expedition.SAVE_PATH) or FileAccess.file_exists(CasualSave.PATH) or FileAccess.file_exists(CombatLevels.SAVE_PATH))
	Storage._replace("user://news.json",JSON.stringify({"version":version}))
	var difficulty_config := ConfigFile.new()
	if difficulty_config.load("user://dificultad.cfg") == OK:
		hard_difficulty = bool(difficulty_config.get_value("game", "hard", false))
	exp_state = Expedition.load_state()
	if exp_state.is_empty():
		exp_state = Expedition.new_run(hero_id)
	level_progress = CombatLevels.load_progress()
	if not hero_explicit and level_progress.has("hero_id") and Rules.HEROES.has(str(level_progress["hero_id"])):
		hero_id = str(level_progress["hero_id"])

	var hd := Rules.get_hero(hero_id)
	hp_max = hd["hp"]
	hp = hp_max
	max_mana = hd["max_mana"]
	auto_play = capture_path != "" or force_auto
	if force_auto:
		quiet_mode = false
		next_move = 0.25
	rng.seed = seed
	seed(seed)
	H = get_viewport_rect().size.y
	serif = load("res://assets/ui/fuente_serif.ttf")
	sans = load("res://assets/ui/fuente_sans.ttf")
	for k in KINDS:
		var real := "res://assets/gemas/%s.png" % k
		gem_tex[k] = load(real) if ResourceLoader.exists(real) else load("res://assets/gemas_provisionales/%s.svg" % k)

	sfx = Sfx.new()
	add_child(sfx)
	_build_backdrop()
	arena = Node2D.new()
	add_child(arena)
	board_layer = Node2D.new()
	board_layer.z_index = 5
	add_child(board_layer)
	gems_layer = Node2D.new()
	gems_layer.z_index = 10
	add_child(gems_layer)
	hazards_layer = Node2D.new()
	hazards_layer.z_index = 15
	add_child(hazards_layer)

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

	lock_layer = CanvasLayer.new()
	lock_layer.layer = 20
	add_child(lock_layer)
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 30
	add_child(hud_layer)
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 40
	add_child(fx_layer)

	_build_arena()
	_build_board()
	_build_runes()
	_build_header()
	_build_overlays()
	_build_loading_overlay()
	fx = Fx.new()
	fx.font = serif
	fx_layer.add_child(fx)

	if force_level > 0:
		_start_procedural_level(force_level)
	elif force_levels:
		_open_levels(true)
	elif force_tutorial > 0:
		_start_tutorial_step(force_tutorial)
	elif force_intro:
		var intro := IntroGeeseBumps.new()
		add_child(intro)
		intro.show_logo_static()
	elif force_title or force_casual_intro:
		title_overlay.visible = true
		if force_casual_intro:
			_show_casual_menu_intro(0)
		sfx.play_menu_music()
	elif force_map:
		if force_map_chapter >= 1:
			exp_state["chapter"] = force_map_chapter
		_open_map(true)
		if force_preview_node >= 0:
			exp_state["last_node"] = 0
			_refresh_map()
			_open_node_preview(force_preview_node)
		elif force_exp_shop:
			exp_state["gold"] = 135
			Expedition.reset_shop_stock(exp_state)
			_refresh_shop()
			shop_panel.visible = true
	elif force_selector:
		_show_selector(true)
	elif capture_path == "" and not hero_explicit:
		title_overlay.visible = true
		sfx.play_menu_music()
		intro_active = true
		var intro := IntroGeeseBumps.new()
		intro.finished.connect(func():
			intro_active = false
			if title_overlay.visible and not _casual_intro_seen():
				if I18n.saved_language() == "":
					_show_first_language()
				else:
					_show_casual_menu_intro(0)
			elif updated_game and title_overlay.visible:
				_news())
		add_child(intro)
		intro.play()
	if capture_path != "":
		sfx.start_music()
	if force_forma != "":
		_apply_board_shape(force_forma, active_colors)
	if force_traps:
		cursed_tip_shown = true
		_apply_trap("telarana")
		_apply_trap("escarcha")
		_apply_trap("podredumbre")
	if force_levelup:
		_open_levelup(2)
	if force_cheats:
		cheats_unlocked = true
		_update_runes_ui()
		_open_cheats(true)
	if force_pause:
		_open_pause(true)
	if force_levels_shop:
		_open_levels_shop(true, false)
	if force_reset:
		_open_reset_confirm(true)
	if force_dialogue != "":
		_start_dialogue(force_dialogue)
	if force_help:
		_show_help_at(Vector2(W * 0.72, H - 140))
	if force_quick_help:
		_open_quick_help(true)
	if force_layers:
		temp_hp = 8
		_refresh_header()
	if force_hero_level >= 1:
		hero_level = force_hero_level
		if hero_level >= 3:
			var subs := Rules.get_subclasses(hero_id)
			hero_subclass = str(subs[0]["id"])
			subclass_rune = subs[0]["rune"]
		if hero_level >= 5:
			ultimate_rune = Rules.get_ultimate_rune(hero_id, hero_subclass)
		mana = max_mana
		_refresh_header()
	for arg in OS.get_cmdline_user_args():
		if arg == "--biblioteca":
			_show_power_library(hero_id)
		if arg == "--practica":
			_hero_lesson(hero_id)
		if arg == "--vista-tablero" and not ultimate_rune.is_empty():
			_open_board_power(ultimate_rune, 3)
		if arg.begins_with("--ejemplo="):
			var powers: Array = Rules.get_hero(hero_id).runes + [subclass_rune, ultimate_rune]
			var preview: Dictionary = powers[clampi(int(arg.get_slice("=", 1)), 0, 3)]
			if not preview.is_empty():
				_practice_power(hero_id, preview)
	if force_boosters:
		var boost_types := ["filo_h", "filo_v", "estallido", "destino"]
		var bi := 0
		for c in gems.keys():
			if bi >= boost_types.size():
				break
			if not traps.has(c) and not bombs.has(c) and not specials.has(c):
				var bt: String = boost_types[bi]
				specials[c] = bt
				_attach_special_badge(c, bt)
				bi += 1
		if not force_auto:
			_set_busy(true, I18n.pick("Resolviendo jugada...", "Resolving move..."))
		fx.exclaim(I18n.pick("¡Impulso!", "Momentum!"), Vector2(W * 0.5, BOARD_Y + 90), [Color(1, 0.9, 0.35), Color(1, 0.6, 0.25), Color(1, 1, 0.8)])
		if enemies.size() >= 3:
			var dead_e: Combatant = enemies[2]
			dead_e.hp = 0
			dead_e.modulate.a = 0.0
			if dead_e.has_meta("shadow"):
				var dead_sh: Polygon2D = dead_e.get_meta("shadow")
				dead_sh.modulate.a = 0.0
			dead_e.damage(0)


# --- Building -----------------------------------------------------------------------------------------------

func _label(parent: Node, text: String, pos: Vector2, size: int, colour: Color, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	if sans != null:
		l.add_theme_font_override("font", sans)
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


func _wave_roster(w: int) -> Array[String]:
	if tutorial_active:
		var st := BoardShapes.tutorial_step(tutorial_step)
		var tr: Array = st.get("enemigos", ["goblin"])
		var out: Array[String] = []
		for id in tr:
			out.append(str(id))
		return out
	if expedition_active:
		var nd := Expedition.current_node(exp_state)
		var warr: Array = nd.get("waves", [])
		if not warr.is_empty() and exp_wave_idx < warr.size():
			var out: Array[String] = []
			for id in warr[exp_wave_idx]:
				out.append(str(id))
			return out
		var r: Array = nd.get("roster", [])
		if not r.is_empty():
			var out: Array[String] = []
			for id in r:
				out.append(str(id))
			return out
	if w % 3 == 0:
		return ["rasca", "esqueleto", "artificiero"]
	if w % 3 == 2:
		return ["esqueleto", "artificiero", "arana"]
	return ["goblin", "goblin", "arana"]


func _build_arena() -> void:
	var bg_path := "res://assets/fondos/arena_musgoviejo.png"
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://assets/fondos/musgoviejo.png"
	if ResourceLoader.exists(bg_path):
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(-20, ARENA_Y - 10)
		clip.size = Vector2(W + 40, H - ARENA_Y + 20)
		arena.add_child(clip)
		var bg := TextureRect.new()
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clip.add_child(bg)
		arena_bg = bg
		arena_clip_size = clip.size
		_update_arena_bg()
	else:
		var g := Gradient.new()
		g.set_color(0, Color(0.55, 0.78, 0.42))
		g.set_color(1, Color(0.32, 0.52, 0.24))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_to = Vector2(0, 1)
		var r := TextureRect.new()
		r.texture = t
		r.position = Vector2(0, ARENA_Y)
		r.size = Vector2(W, H - ARENA_Y)
		r.stretch_mode = TextureRect.STRETCH_SCALE
		arena.add_child(r)

	arena_dim = ColorRect.new()
	arena_dim.position = Vector2(0, ARENA_Y)
	arena_dim.size = Vector2(W, H - ARENA_Y)
	arena_dim.color = Color(0.06, 0.04, 0.1, 0.55)
	arena_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena_dim.visible = false
	arena.add_child(arena_dim)

	var A := H - ARENA_Y
	var ground := H - 56.0
	hero_h = minf(A * 0.62, HERO_MAX)
	var hero_shadow := _shadow(Vector2(205, ground), hero_h * 0.42)
	hero = Combatant.new()
	hero.set_meta("shadow", hero_shadow)
	hero.set_reflection_surface(reflection_surface)
	arena.add_child(hero)
	hero.position = Vector2(205, ground)
	hero.setup("res://assets/personajes/%s" % hero_id, {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false, "victoria": false}, hero_h, false)
	hero.sprite.self_modulate = Color(0.86, 0.84, 0.82) if hero_id == "theobald" else Color.WHITE
	hero.sprite.animation_looped.connect(_on_hero_looped)

	var slots: Array = SLOTS[n_enemies]
	var order := range(slots.size())
	order.sort_custom(func(a, b): return slots[a][1] > slots[b][1])
	enemies.resize(slots.size())
	var roster := _wave_roster(wave)
	for i in order:
		var row: int = slots[i][1]
		var k := 0.88 if row == 1 else 1.0
		var e := Combatant.new()
		var pos := Vector2(W * slots[i][0], ground - 64.0 * row)
		var sh := _shadow(pos, hero_h * 0.3 * k)
		arena.add_child(e)
		e.position = pos
		e.set_meta("shadow", sh)
		e.set_reflection_surface(reflection_surface)
		e.set_meta("base_h", hero_h * 0.62 * k)
		e.plate_lift = 46.0 * row
		enemies[i] = e
		_configure_enemy(i, roster[i % roster.size()])
	enemies[0].set_targeted(true)
	_layout_plates()

	dice = Die3D.new()
	dice.font = serif
	fx_layer.add_child(dice)
	dice.position = Vector2(318, ARENA_Y + A * 0.36)

	var rib := _panel(hud_layer, Vector2(14, ARENA_Y + 10), Vector2(W - 28, LOG_RIBBON_HEIGHT), Color(0.92, 0.87, 0.76, 0.95), Color(0.42, 0.3, 0.2), 10, 2)
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_label = _label(rib, I18n.t("pista_ayuda"), Vector2(14, 1), 16, Color(0.14, 0.09, 0.06))
	log_label.clip_text = true
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.max_lines_visible = 2
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	log_label.size = Vector2(rib.size.x - 28, rib.size.y - 2)
	log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_label = _label(hud_layer, "Nv. 1 · Ol. 1 · PX 0", Vector2(16, H - 30), 16, Color(1, 1, 1, 0.9), 4)
	_label(hud_layer, "Rune & Roll · %s" % str(ProjectSettings.get_setting("application/config/version", "0.8.1")), Vector2(W - 160, H - 30), 15, Color(1, 1, 1, 0.75), 3)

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

	death_box = Control.new()
	death_box.position = Vector2(130, ground - hero_h - 24)
	death_box.visible = false
	arena.add_child(death_box)
	var death_lbl := _label(death_box, I18n.pick("Salvación (0 PG)", "Death Save (0 HP)"), Vector2(-12, -22), 13, Color(1, 0.92, 0.62), 3)
	death_lbl.size = Vector2(166, 18)
	death_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:
		death_pips_ok.append(_panel(death_box, Vector2(i * 22, 0), Vector2(16, 16), Color(0.15, 0.2, 0.15), Color(0.35, 0.9, 0.45), 8, 2))
		death_pips_fail.append(_panel(death_box, Vector2(80 + i * 22, 0), Vector2(16, 16), Color(0.2, 0.12, 0.12), Color(0.95, 0.35, 0.35), 8, 2))


func _configure_enemy(idx: int, eid: String) -> void:
	var e: Combatant = enemies[idx]
	if not e.has_meta("base_pos"):
		e.set_meta("base_pos", e.position)
	var base_pos: Vector2 = e.get_meta("base_pos")
	e.position = base_pos
	if e.has_meta("shadow"):
		var sh0: Polygon2D = e.get_meta("shadow")
		if not sh0.has_meta("base_pos"):
			sh0.set_meta("base_pos", sh0.position)
		sh0.position = sh0.get_meta("base_pos")
	var ed := Rules.get_enemy(eid)
	var base_h: float = e.get_meta("base_h")
	var h := base_h * float(ed["scale"])
	if eid == "golem":
		h = hero_h * 1.08
	elif eid == "caballero_cripta":
		h = hero_h * 1.14
		e.plate_lift = 0.0
	elif eid == "rasca":
		h = hero_h * 1.18
		e.plate_lift = 0.0
	elif eid == "morduk":
		h = hero_h * 1.04
		e.plate_lift = 0.0
		e.position = base_pos + Vector2(0, 30)
		if e.has_meta("shadow"):
			var sh_m: Polygon2D = e.get_meta("shadow")
			sh_m.position = Vector2(sh_m.get_meta("base_pos")) + Vector2(0, 30)
	e.set_meta("enemy_id", eid)
	e.set_meta("revived", false)
	e.set_meta("river_guard", 0)
	e.set_meta("river_phase", false)
	e.set_meta("gate_attacks", 0)
	if eid in ["rasca", "caballero_cripta", "morduk"]:
		rasca_phase2 = false
		rasca_lair_counter = 0
	e.set_meta("beats", 0)
	e.set_meta("casts", 0)
	e.intent = ed["intent"]
	e.hp_max = int(ed["hp"]) + maxi(0, (wave - 1) / 3) * 4
	e.hp = e.hp_max
	e.set_meta("ac", int(ed["ac"]))
	e.set_meta("atk", int(ed["atk"]))
	e.set_meta("dmg_sides", int(ed["dmg_sides"]))
	e.set_meta("dmg_bonus", int(ed["dmg_bonus"]))
	e.modulate.a = 1.0
	if e.has_meta("shadow"):
		var sh: Polygon2D = e.get_meta("shadow")
		sh.modulate.a = 1.0
	var art := "res://assets/personajes/goblin"
	var use_tint := true
	if eid in ["porter", "keeper", "wheel"] and ResourceLoader.exists("res://assets/personajes/%s/reposo/01.png" % eid):
		art = "res://assets/personajes/" + eid
		use_tint = false
	elif eid == "keeper":
		art = "res://assets/personajes/cultista"
	elif eid == "wheel":
		art = "res://assets/personajes/golem"
	if eid == "artificiero" and ResourceLoader.exists("res://assets/personajes/kobold/reposo/01.png"):
		art = "res://assets/personajes/kobold"
		use_tint = false
	elif eid == "rasca" and ResourceLoader.exists("res://assets/personajes/orco/reposo/01.png"):
		art = "res://assets/personajes/orco"
		use_tint = false
	elif eid == "esqueleto" and ResourceLoader.exists("res://assets/personajes/esqueleto/reposo/01.png"):
		art = "res://assets/personajes/esqueleto"
		use_tint = false
	elif eid == "arana" and ResourceLoader.exists("res://assets/personajes/arana/reposo/01.png"):
		art = "res://assets/personajes/arana"
		use_tint = false
	elif eid == "golem" and ResourceLoader.exists("res://assets/personajes/golem/reposo/01.png"):
		art = "res://assets/personajes/golem"
		use_tint = false
	elif eid == "cultista" and ResourceLoader.exists("res://assets/personajes/cultista/reposo/01.png"):
		art = "res://assets/personajes/cultista"
		use_tint = false
	elif eid == "caballero_cripta" and ResourceLoader.exists("res://assets/personajes/caballero_cripta/reposo/01.png"):
		art = "res://assets/personajes/caballero_cripta"
		use_tint = false
	elif eid == "morduk" and ResourceLoader.exists("res://assets/personajes/morduk/reposo/01.png"):
		art = "res://assets/personajes/morduk"
		use_tint = false
	if ed.intent == "spell":
		art = "res://assets/personajes/" + eid
		use_tint = false
	if ResourceLoader.exists(art + "/reposo/01.png"):
		e.setup(art, {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false, "muerte": false}, h, true)
		e.impact_frame = {"ataque": 9}
		e.sprite.animation_looped.connect(_on_enemy_looped.bind(e))
	else:
		e.setup("res://assets/personajes/ulf", {"reposo": true, "ataque": false, "golpe": false}, h, true, true)
	e.sprite.self_modulate = ed["tint"] if use_tint else Color(1, 1, 1)
	e.initiative = rng.randf_range(0.0, 0.45)
	e.damage(0)
	e.modulate.a = 1.0


func _layout_plates() -> void:
	var top := ARENA_Y + 58.0
	var placed: Array[Rect2] = []
	var order := enemies.duplicate()
	order.sort_custom(func(a, b): return a.position.y > b.position.y)
	for e in order:
		var p: Vector2 = e.default_plate()
		p.x = clampf(p.x, 8.0, W - 8.0 - Combatant.PLATE_SIZE.x)
		p.y = maxf(p.y, top)
		var r := Rect2(p, Combatant.PLATE_SIZE)
		var tries := 0
		var ups := 0
		while tries < 12 and placed.any(func(o: Rect2): return o.grow(4).intersects(r)):
			if ups < 2 and r.position.y - 26 >= top:
				ups += 1
				r.position.y -= 26
			else:
				r.position.x = clampf(r.position.x + (40.0 if r.get_center().x > W * 0.7 else -40.0), 8.0, W - 8.0 - r.size.x)
			tries += 1
		placed.append(r)
		e.place_plate(r.position)


func _shadow(at: Vector2, rx: float) -> Polygon2D:
	var s := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(Vector2(cos(a) * rx, sin(a) * rx * 0.18))
	s.polygon = pts
	s.color = Color(0.1, 0.14, 0.06, 0.35)
	s.position = at + Vector2(0, -4)
	arena.add_child(s)
	return s


func _build_board() -> void:
	board_bg_panel = _panel(board_layer, Vector2(BOARD_X - 6, BOARD_Y - 6), Vector2(CELL * 8 + 12, CELL * 8 + 12), Color(0.16, 0.12, 0.2, 0.96), Color(0, 0, 0, 0), 10, 0)
	board_cells_node = Node2D.new()
	board_layer.add_child(board_cells_node)

	sel_box = _panel(hazards_layer, Vector2.ZERO, Vector2(CELL - 6, CELL - 6), Color(1, 0.9, 0.4, 0.14), Color(1, 0.88, 0.35), 10, 3)
	sel_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_box.visible = false

	# Clear visual lock indicator over the board when busy/celebrating.
	board_lock_veil = _panel(lock_layer, Vector2(BOARD_X, BOARD_Y), Vector2(CELL * 8, CELL * 8), Color(0.05, 0.04, 0.09, 0.34), Color(0.95, 0.72, 0.28, 0.85), 8, 3)
	board_lock_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_lock_veil.visible = false
	board_lock_pill = _panel(board_lock_veil, Vector2(CELL * 4 - 110, 10), Vector2(220, 34), Color(0.1, 0.08, 0.15, 0.92), Color(0.95, 0.78, 0.35), 14, 2)
	board_lock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_lock_label = _label(board_lock_pill, "Resolviendo jugada...", Vector2(18, 6), 16, Color(1, 0.92, 0.65), 4)
	board_lock_label.add_theme_font_override("font", serif)

	board_frame = NinePatchRect.new()
	board_frame.texture = load("res://assets/ui/marco_tablero.png")
	board_frame.patch_margin_left = 54
	board_frame.patch_margin_right = 54
	board_frame.patch_margin_top = 54
	board_frame.patch_margin_bottom = 54
	board_frame.draw_center = false
	var k := 0.72
	board_frame.scale = Vector2.ONE * k
	board_frame.position = Vector2(BOARD_X - 28, BOARD_Y - 28)
	board_frame.size = (Vector2(CELL * 8, CELL * 8) + Vector2(56, 56)) / k
	board_layer.add_child(board_frame)

	_apply_board_shape(current_shape, active_colors)


func _apply_board_shape(shape_name: String, colors_count: int = 6, preset: Array = []) -> void:
	current_shape = shape_name if BoardShapes.shapes().has(shape_name) else "cuadro8"
	active_colors = clampi(colors_count, 3, KINDS.size())
	active_cells = BoardShapes.active_cells(current_shape)
	var b: Rect2i = BoardShapes.bounds(current_shape)
	cell_px = minf(80.0, floorf(640.0 / float(maxi(b.size.x, b.size.y))))
	var total_w := float(b.size.x) * cell_px
	var total_h := float(b.size.y) * cell_px
	var origin_x := BOARD_X + (CELL * 8.0 - total_w) * 0.5
	var origin_y := BOARD_Y + (CELL * 8.0 - total_h) * 0.5
	board_ox = origin_x - float(b.position.x) * cell_px
	board_oy = origin_y - float(b.position.y) * cell_px

	board_bg_panel.position = Vector2(origin_x - 6, origin_y - 6)
	board_bg_panel.size = Vector2(total_w + 12, total_h + 12)
	board_lock_veil.position = Vector2(origin_x, origin_y)
	board_lock_veil.size = Vector2(total_w, total_h)
	board_lock_pill.position = Vector2(total_w * 0.5 - 110, 10)
	sel_box.size = Vector2(cell_px - 6, cell_px - 6)
	var k := 0.72
	board_frame.position = Vector2(origin_x - 28, origin_y - 28)
	board_frame.size = (Vector2(total_w, total_h) + Vector2(56, 56)) / k

	for ch in board_cells_node.get_children():
		ch.queue_free()
	for c in gems.keys():
		if is_instance_valid(gems[c]):
			gems[c].queue_free()
	gems.clear()
	specials.clear()
	special_badges.clear()
	for c in traps.keys():
		if is_instance_valid(traps[c]["node"]):
			traps[c]["node"].queue_free()
	traps.clear()
	for c in bombs.keys():
		if is_instance_valid(bombs[c]["node"]):
			bombs[c]["node"].queue_free()
	bombs.clear()
	_set_selected(Vector2i(-1, -1))
	last_special_cell = Vector2i(-1, -1)

	for r in 8:
		for c in 8:
			var p := Vector2i(c, r)
			if not active_cells.has(p):
				continue
			var cell := ColorRect.new()
			cell.position = Vector2(board_ox + c * cell_px, board_oy + r * cell_px)
			cell.size = Vector2(cell_px, cell_px)
			cell.color = Color(1, 1, 1, 0.07 if (r + c) % 2 == 0 else 0.12)
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			board_cells_node.add_child(cell)

	# Pass 1: place explicit preset cells so random fills can avoid matching them.
	for r in 8:
		for c in 8:
			var p := Vector2i(c, r)
			if not active_cells.has(p):
				continue
			var kind := ""
			if not preset.is_empty() and r < preset.size():
				var row_str := str(preset[r])
				if c < row_str.length():
					kind = BoardShapes.letter_to_kind(row_str[c])
			if kind != "":
				_new_gem(p, kind, false)

	# Pass 2: fill remaining active cells without creating 3-in-a-row with neighbors.
	for r in 8:
		for c in 8:
			var p := Vector2i(c, r)
			if not active_cells.has(p) or gems.has(p):
				continue
			var kind := _random_kind()
			var guard_loops := 0
			while guard_loops < 24 and (
				(gems.has(Vector2i(c - 1, r)) and gems.has(Vector2i(c - 2, r)) and gems[Vector2i(c - 1, r)].get_meta("kind") == kind and gems[Vector2i(c - 2, r)].get_meta("kind") == kind)
				or (gems.has(Vector2i(c + 1, r)) and gems.has(Vector2i(c + 2, r)) and gems[Vector2i(c + 1, r)].get_meta("kind") == kind and gems[Vector2i(c + 2, r)].get_meta("kind") == kind)
				or (gems.has(Vector2i(c - 1, r)) and gems.has(Vector2i(c + 1, r)) and gems[Vector2i(c - 1, r)].get_meta("kind") == kind and gems[Vector2i(c + 1, r)].get_meta("kind") == kind)
				or (gems.has(Vector2i(c, r - 1)) and gems.has(Vector2i(c, r - 2)) and gems[Vector2i(c, r - 1)].get_meta("kind") == kind and gems[Vector2i(c, r - 2)].get_meta("kind") == kind)
				or (gems.has(Vector2i(c, r + 1)) and gems.has(Vector2i(c, r + 2)) and gems[Vector2i(c, r + 1)].get_meta("kind") == kind and gems[Vector2i(c, r + 2)].get_meta("kind") == kind)
				or (gems.has(Vector2i(c, r - 1)) and gems.has(Vector2i(c, r + 1)) and gems[Vector2i(c, r - 1)].get_meta("kind") == kind and gems[Vector2i(c, r + 1)].get_meta("kind") == kind)
			):
				kind = _random_kind()
				guard_loops += 1
			_new_gem(p, kind, false)

	if preset.is_empty():
		_sanitize_initial_board()


func _sanitize_initial_board() -> void:
	var allowed := KINDS.slice(0, clampi(active_colors, 3, KINDS.size()))
	for _pass in 40:
		var pre := _find_matches()
		if pre.is_empty():
			break
		for r in pre:
			var r_cells: Array = r["cells"]
			if r_cells.is_empty():
				continue
			var fixed := false
			for ci in range(1, r_cells.size(), 2):
				var mid: Vector2i = r_cells[ci]
				if not gems.has(mid):
					continue
				var cur_k: String = gems[mid].get_meta("kind")
				for alt in allowed:
					if alt != cur_k:
						gems[mid].set_meta("kind", alt)
						gems[mid].texture = gem_tex[alt]
						if _find_matches().size() < pre.size():
							fixed = true
							break
				if fixed:
					break
			if not fixed:
				var fallback: Vector2i = r_cells[r_cells.size() / 2]
				if gems.has(fallback):
					var fk: String = gems[fallback].get_meta("kind")
					for alt in allowed:
						if alt != fk:
							gems[fallback].set_meta("kind", alt)
							gems[fallback].texture = gem_tex[alt]
							break
	if _find_valid_move().is_empty():
		for _try in 8:
			for c in gems.keys():
				if specials.has(c) or traps.has(c) or bombs.has(c):
					continue
				var rk := _random_kind()
				gems[c].set_meta("kind", rk)
				gems[c].texture = gem_tex[rk]
			for _p in 12:
				var pre2 := _find_matches()
				if pre2.is_empty():
					break
				for r in pre2:
					var mid2: Vector2i = r["cells"][r["cells"].size() / 2]
					if gems.has(mid2):
						var ck: String = gems[mid2].get_meta("kind")
						for alt in allowed:
							if alt != ck:
								gems[mid2].set_meta("kind", alt)
								gems[mid2].texture = gem_tex[alt]
								break
			if _find_matches().is_empty() and not _find_valid_move().is_empty():
				break


func _exit_tree() -> void:
	if speed_active:
		Engine.time_scale = 1.0


func _set_busy(state: bool, reason := "Resolviendo jugada...") -> void:
	if state and fast_combat and Engine.time_scale == 1.0 and not tutorial_active:
		speed_active = true
		Engine.time_scale = 2.0
	elif not state and speed_active:
		speed_active = false
		Engine.time_scale = 1.0
	busy = state
	if board_lock_veil != null:
		board_lock_veil.visible = busy or celebrating
		if celebrating:
			board_lock_label.text = "¡Victoria!"
		else:
			board_lock_label.text = reason
	_refresh_guide_overlay()


func _random_kind() -> String:
	var allowed := KINDS.slice(0, clampi(active_colors, 3, KINDS.size()))
	var total := 0
	for k in allowed:
		total += WEIGHTS[k]
	var pick := rng.randi() % total
	for k in allowed:
		pick -= WEIGHTS[k]
		if pick < 0:
			return k
	return "espada"


func _pos_to_cell(pos: Vector2) -> Vector2i:
	var c := Vector2i(int(floor((pos.x - board_ox) / cell_px)), int(floor((pos.y - board_oy) / cell_px)))
	return c if active_cells.has(c) else Vector2i(-1, -1)


func _cell_centre(c: Vector2i) -> Vector2:
	return Vector2(board_ox, board_oy) + (Vector2(c) + Vector2(0.5, 0.5)) * cell_px


func _new_gem(c: Vector2i, kind: String, falling: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = gem_tex[kind]
	var shine := ShaderMaterial.new()
	shine.shader = SHINE
	s.material = shine
	var base := (cell_px - 10.0) / float(s.texture.get_width())
	s.set_meta("base", base)
	s.set_meta("kind", kind)
	s.scale = Vector2.ONE * base
	s.position = _cell_centre(c)
	gems_layer.add_child(s)
	gems[c] = s
	if falling:
		var land := s.position
		s.position = land - Vector2(0, cell_px * (c.y + 1.5))
		s.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.03 * c.x)
		tw.tween_property(s, "modulate:a", 1.0, 0.08)
		tw.parallel().tween_property(s, "position", land, 0.28 + 0.03 * c.y).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(s, "scale", Vector2(base * 1.18, base * 0.82), 0.05)
		tw.tween_property(s, "scale", Vector2.ONE * base, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return s


func _fit_rune_name(lbl: Label, txt: String) -> void:
	lbl.text = txt
	var fs := 15
	while fs > 11 and serif.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 80.0:
		fs -= 1
	lbl.add_theme_font_size_override("font_size", fs)


func _build_runes() -> void:
	var icons := ["furia", "temerario", "vacia", "vacia"]
	for i in 4:
		var x := BOARD_X + i * 164.0
		var p := _panel(hud_layer, Vector2(x, RUNES_Y), Vector2(152, 72), Color(0.12, 0.09, 0.15, 0.88), Color(0.55, 0.45, 0.3, 0.8), 14, 2)
		var icon := TextureRect.new()
		icon.texture = load(RUNES[icons[i]])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(6, 9)
		icon.size = Vector2(54, 54)
		icon.pivot_offset = Vector2(27, 27)
		p.add_child(icon)
		rune_icons.append(icon)
		var l := _label(p, "", Vector2(62, 12), 15, Color(1, 0.95, 0.86), 6)
		l.custom_minimum_size = Vector2(84, 24)
		l.size = Vector2(84, 24)
		l.clip_text = true
		l.add_theme_font_override("font", serif)
		rune_names.append(l)
		var cl := _label(p, "", Vector2(62, 42), 13, Color(0.78, 0.66, 1.0), 4)
		cl.size = Vector2(84, 20)
		cl.clip_text = true
		rune_costs.append(cl)
		rune_panels.append(p)
	_update_runes_ui()


func _update_runes_ui() -> void:
	var runes: Array = Rules.get_hero(hero_id)["runes"]
	for i in 2:
		var r: Dictionary = runes[i]
		_fit_rune_name(rune_names[i], str(r["name"]))
		var icon_key := "furia" if i == 0 else "temerario"
		rune_icons[i].texture = gem_tex["escudo"] if r["type"] == "reaction" else load(RUNES[icon_key])
		var cost: int = r["cost"]
		if r["type"] in ["toggle", "reaction"]:
			rune_costs[i].text = I18n.t("power_state_on" if _is_power_enabled(r) else "power_state_off")
			if r.type == "reaction" and shield_enabled:
				rune_costs[i].text = I18n.t("shield_ready" if mana >= cost else "shield_low")
		elif r["type"] == "charge":
			rune_costs[i].text = I18n.pick("Listo", "Ready") if _counter_available() else "%d mana" % cost
		else:
			rune_costs[i].text = "%d mana" % cost
	if hero_id == "elowen" and prepared.has("espinas"):
		rune_costs[1].text = I18n.pick("Otro tipo", "Match another") if combo_first != "" else I18n.pick("Preparadas", "Ready")
		rune_icons[1].texture = gem_tex[combo_first] if combo_first != "" else load(RUNES["temerario"])
	if not subclass_rune.is_empty():
		_fit_rune_name(rune_names[2], str(subclass_rune["name"]))
		rune_costs[2].text = "%d mana" % int(subclass_rune["cost"])
		rune_icons[2].texture = load(RUNES["furia"])
	else:
		_fit_rune_name(rune_names[2], I18n.pick("Bloqueado", "Locked"))
		rune_costs[2].text = I18n.pick("Nivel 3", "Level 3")
		rune_icons[2].texture = load(RUNES["vacia"])
	if not ultimate_rune.is_empty():
		_fit_rune_name(rune_names[3], str(ultimate_rune["name"]))
		rune_costs[3].text = I18n.pick("Pasivo", "Passive") if ultimate_rune["type"] == "passive" else "%d mana" % _power_cost(ultimate_rune, 3)
		rune_icons[3].texture = load(RUNES["furia"])
	else:
		_fit_rune_name(rune_names[3], I18n.pick("Bloqueado", "Locked"))
		rune_costs[3].text = I18n.pick("Nivel 5", "Level 5")
		rune_icons[3].texture = load(RUNES["vacia"])
	if hero_id == "elowen":
		if prepared.has("flecha_doble"):
			rune_costs[2].text = I18n.pick("Preparado", "Ready")
		if prepared.has("lluvia_flechas"):
			rune_costs[3].text = I18n.pick("Preparada", "Ready")
	if rune_panels.size() > 3:
		rune_panels[3].visible = true


func _build_header() -> void:
	var plank := NinePatchRect.new()
	plank.texture = load("res://assets/ui/tablilla.png")
	plank.patch_margin_left = 44
	plank.patch_margin_right = 44
	plank.patch_margin_top = 26
	plank.patch_margin_bottom = 26
	plank.position = Vector2(6, 4)
	plank.size = Vector2(W - 12, 92)
	hud_layer.add_child(plank)

	var ring := _panel(hud_layer, Vector2(22, 12), Vector2(76, 76), Color(0.9, 0.45, 0.2), Color(0.06, 0.04, 0.07), 38, 3)
	portrait_rect = TextureRect.new()
	portrait_rect.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.position = Vector2(4, 4)
	portrait_rect.size = Vector2(68, 68)
	ring.add_child(portrait_rect)

	_label(hud_layer, "♥", Vector2(110, 18), 26, Color(0.95, 0.3, 0.32), 6)
	var bar_back := ColorRect.new()
	bar_back.position = Vector2(142, 26)
	bar_back.size = Vector2(185, 20)
	bar_back.color = Color(0.25, 0.08, 0.1)
	hud_layer.add_child(bar_back)
	hp_ghost = ColorRect.new()
	hp_ghost.position = bar_back.position
	hp_ghost.size = bar_back.size
	hp_ghost.color = Color(1, 0.9, 0.7)
	hud_layer.add_child(hp_ghost)
	hp_bar = ColorRect.new()
	hp_bar.position = bar_back.position
	hp_bar.size = bar_back.size
	hp_bar.color = Color(0.86, 0.24, 0.26)
	hud_layer.add_child(hp_bar)
	temp_bar = ColorRect.new()
	temp_bar.position = Vector2(142, 26)
	temp_bar.size = Vector2(0, 6)
	temp_bar.color = Color(0.4, 0.75, 1.0)
	hud_layer.add_child(temp_bar)

	hp_text = _label(hud_layer, "", Vector2(334, 18), 20, Color(1, 0.96, 0.9), 8)
	hp_text.add_theme_font_override("font", serif)

	for i in 12:
		var pip := ColorRect.new()
		pip.position = Vector2(144 + i * 22, 58)
		pip.size = Vector2(14, 14)
		pip.rotation = PI / 4
		pip.pivot_offset = Vector2(7, 7)
		hud_layer.add_child(pip)
		mana_pips.append(pip)

	_panel(hud_layer, Vector2(422, 54), Vector2(22, 22), Color(1.0, 0.78, 0.2), Color(0.45, 0.28, 0.06), 11, 2)
	gold_label = _label(hud_layer, "", Vector2(450, 50), 20, Color(1, 0.88, 0.5), 8)
	gold_label.add_theme_font_override("font", serif)

	xp_label = _label(hud_layer, "", Vector2(422, 12), 15, Color(1.0, 0.94, 0.72), 4)
	xp_label.size = Vector2(154, 20)
	xp_bar_bg = ColorRect.new()
	xp_bar_bg.position = Vector2(422, 34)
	xp_bar_bg.size = Vector2(154, 10)
	xp_bar_bg.color = Color(0.16, 0.14, 0.24)
	hud_layer.add_child(xp_bar_bg)
	xp_bar_fill = ColorRect.new()
	xp_bar_fill.position = Vector2(422, 34)
	xp_bar_fill.size = Vector2(0, 10)
	xp_bar_fill.color = Color(0.96, 0.82, 0.32)
	hud_layer.add_child(xp_bar_fill)
	xp_rem_label = _label(hud_layer, "", Vector2(486, 53), 13, Color(0.86, 0.9, 1.0), 4)
	xp_rem_label.size = Vector2(90, 20)
	xp_rem_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var help_btn := _panel(hud_layer, Vector2(W - 138, 18), Vector2(56, 56), Color(0.14, 0.11, 0.22, 0.94), Color(0.85, 0.68, 0.34), 14, 2)
	var help_lbl := _label(help_btn, "?", Vector2(0, 11), 26, Color(1, 0.9, 0.58), 5)
	help_lbl.add_theme_font_override("font", serif)
	help_lbl.size = Vector2(56, 34)
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var pause_btn := _panel(hud_layer, Vector2(W - 76, 18), Vector2(56, 56), Color(0.14, 0.11, 0.22, 0.94), Color(0.85, 0.68, 0.34), 14, 2)
	var pause_lbl := _label(pause_btn, "II", Vector2(0, 12), 24, Color(1, 0.9, 0.58), 5)
	pause_lbl.add_theme_font_override("font", serif)
	pause_lbl.size = Vector2(56, 32)
	pause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moves_badge = _panel(hud_layer, Vector2(W - 132, RUNES_Y - 46), Vector2(114, 36), Color(0.12, 0.09, 0.18, 0.94), Color(0.95, 0.78, 0.34), 12, 2)
	moves_badge.visible = false
	moves_label = _label(moves_badge, I18n.pick("Mov: 14", "Moves: 14"), Vector2(0, 6), 17, Color(1, 0.94, 0.75), 4)
	moves_label.size = Vector2(114, 24)
	moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chime_strip = _panel(hud_layer,Vector2(262,H-60),Vector2(208,54),Color("201832"),Color.GOLD,14,2)
	chime_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(chime_strip,I18n.pick("Repique","Chimes"),Vector2(12,14),18,Color.GOLD)
	chime_strip.hide()
	for i in 2:
		var gem := TextureRect.new()
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.position = Vector2(99+i*55,6)
		gem.size = Vector2(42,42)
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chime_strip.add_child(gem)
		gem.hide()
		chime_icons.append(gem)
	_refresh_header()


func _build_overlays() -> void:
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 50
	add_child(overlay_layer)
	tooltip_layer = CanvasLayer.new()
	tooltip_layer.layer = 60
	add_child(tooltip_layer)

	log_drawer = _panel(overlay_layer, Vector2(24, BOARD_Y + 40), Vector2(W - 48, 420), Color(0.1, 0.08, 0.14, 0.95), Color(0.75, 0.6, 0.35), 16, 3)
	log_drawer.visible = false
	var title := _label(log_drawer, I18n.pick("Registro de tiradas", "Roll log"), Vector2(20, 14), 20, Color(1, 0.88, 0.55), 4)
	title.add_theme_font_override("font", serif)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var close_log := _power_button(log_drawer, I18n.pick("Cerrar", "Close"), func(): log_drawer.hide())
	close_log.custom_minimum_size = Vector2.ZERO
	close_log.position = Vector2(log_drawer.size.x - 130, 10)
	close_log.size = Vector2(110, 40)
	var log_scroll := ScrollContainer.new()
	var filters := HBoxContainer.new()
	filters.position = Vector2(20, 58)
	filters.size.x = log_drawer.size.x - 40
	log_drawer.add_child(filters)
	var group := ButtonGroup.new()
	for item in [["", I18n.pick("Todo","All")], ["damage", I18n.pick("Daño","Damage")], ["roll", I18n.pick("Tiradas","Rolls")], ["power", I18n.pick("Poderes","Powers")]]:
		var button := _power_button(filters, item[1], _render_log.bind(item[0]))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = item[0] == ""
	var log_reset := filters.get_child(0) as Button
	log_drawer.visibility_changed.connect(func():
		if log_drawer.visible:
			log_reset.button_pressed = true
			_render_log("")
	)
	log_scroll.position = Vector2(20, 124)
	log_scroll.size = Vector2(log_drawer.size.x - 40, log_drawer.size.y - 144)
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_drawer.add_child(log_scroll)
	log_drawer_text = RuneUi.label_text("", 16, Color(0.95, 0.92, 0.86))
	log_drawer_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_drawer_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_drawer_text.hide()
	log_scroll.add_child(log_drawer_text)
	journal_rows = VBoxContainer.new()
	journal_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_scroll.add_child(journal_rows)

	cosme_dim = ColorRect.new()
	cosme_dim.color = Color(0.03, 0.02, 0.06, 0.65)
	cosme_dim.size = Vector2(W, H)
	cosme_dim.visible = false
	overlay_layer.add_child(cosme_dim)
	cosme_panel = _panel(overlay_layer, Vector2(48, BOARD_Y + 120), Vector2(W - 96, 290), Color(0.11, 0.08, 0.15, 0.96), Color(0.9, 0.72, 0.35), 18, 3)
	cosme_panel.visible = false
	var cosme_frame := _panel(cosme_panel, Vector2(20, 24), Vector2(104, 104), Color(0.16, 0.12, 0.22), Color(0.92, 0.74, 0.38), 14, 2)
	var cosme_img := TextureRect.new()
	cosme_img.texture = load("res://assets/ui/retrato_cosme.png")
	cosme_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cosme_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cosme_img.position = Vector2(4, 4)
	cosme_img.size = Vector2(96, 96)
	cosme_frame.add_child(cosme_img)
	var ct := _label(cosme_panel, I18n.pick("Cosme · Bardo narrador", "Cosmo · Storyteller bard"), Vector2(140, 22), 20, Color(1, 0.9, 0.6), 4)
	ct.add_theme_font_override("font", serif)
	cosme_quote_lbl = _label(cosme_panel, I18n.pick("«¡Espera, espera! Así no rimaba la estrofa... Volvamos a empezar.»", "\"Wait, wait! That verse did not rhyme at all... Let us start over.\""), Vector2(140, 56), 17, Color(0.95, 0.93, 0.88), 3)
	RuneUi.reading_label(cosme_quote_lbl)
	cosme_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cosme_quote_lbl.custom_minimum_size = Vector2(W - 96 - 160, 84)
	cosme_quote_lbl.size = Vector2(W - 96 - 160, 84)
	_label(cosme_panel, I18n.pick("Conservas el oro y los PX. En el próximo intento los enemigos tendrán menos PG.", "You keep your gold and XP. On the next try enemies will have less HP."), Vector2(24, 152), 14, Color(0.84, 0.82, 0.78))
	var retry_btn := _panel(cosme_panel, Vector2(140, 206), Vector2(W - 96 - 280, 56), Color(0.72, 0.26, 0.22), Color(1, 0.85, 0.45), 12, 3)
	var rl := _label(retry_btn, I18n.pick("Reintentar combate", "Retry battle"), Vector2(0, 14), 20, Color(1, 0.96, 0.9), 4)
	rl.add_theme_font_override("font", serif)
	rl.size = Vector2(W - 96 - 280, 28)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Reusable story dialogue vignette overlay.
	dialogue_dim = ColorRect.new()
	dialogue_dim.color = Color(0.03, 0.02, 0.06, 0.62)
	dialogue_dim.size = Vector2(W, H)
	dialogue_dim.visible = false
	overlay_layer.add_child(dialogue_dim)
	dialogue_panel = _panel(overlay_layer, Vector2(24, H - 350), Vector2(W - 48, 280), Color(0.11, 0.08, 0.16, 0.97), Color(0.94, 0.76, 0.36), 18, 3)
	dialogue_panel.visible = false
	var dlg_frame := _panel(dialogue_panel, Vector2(18, 52), Vector2(144, 144), Color(0.17, 0.13, 0.24), Color(0.94, 0.76, 0.36), 14, 2)
	dialogue_portrait = TextureRect.new()
	dialogue_portrait.name = "Portrait"
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_portrait.position = Vector2(4, 4)
	dialogue_portrait.size = Vector2(136, 136)
	dlg_frame.name = "PortraitFrame"
	dlg_frame.add_child(dialogue_portrait)
	dialogue_speaker_lbl = _label(dialogue_panel, "", Vector2(180, 18), 22, Color(1, 0.9, 0.56), 4)
	dialogue_speaker_lbl.name = "Speaker"
	dialogue_speaker_lbl.add_theme_font_override("font", serif)
	dialogue_speaker_lbl.size = Vector2(W - 48 - 300, 28)
	dialogue_role_lbl = _label(dialogue_panel, "", Vector2(180, 46), 14, Color(0.76, 0.78, 0.88), 3)
	dialogue_role_lbl.name = "Role"
	dialogue_role_lbl.size = Vector2(W - 48 - 200, 20)
	dialogue_body_lbl = _label(dialogue_panel, "", Vector2(180, 74), 17, Color(0.96, 0.95, 0.92), 3)
	RuneUi.reading_label(dialogue_body_lbl)
	dialogue_body_lbl.name = "Body"
	dialogue_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body_lbl.custom_minimum_size = Vector2(W - 48 - 200, 128)
	dialogue_body_lbl.size = Vector2(W - 48 - 200, 128)
	var skip_btn := _panel(dialogue_panel, Vector2(W - 48 - 110, 14), Vector2(94, 34), Color(0.18, 0.14, 0.24), Color(0.68, 0.62, 0.78), 10, 2)
	skip_btn.name = "Skip"
	var skip_lbl := _label(skip_btn, I18n.pick("Saltar", "Skip"), Vector2(0, 6), 15, Color(0.92, 0.9, 0.96), 3)
	skip_lbl.size = Vector2(94, 22)
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var next_btn := _panel(dialogue_panel, Vector2(W - 48 - 196, 214), Vector2(178, 48), Color(0.18, 0.26, 0.18), Color(0.55, 0.9, 0.58), 12, 2)
	next_btn.name = "Next"
	dialogue_next_lbl = _label(next_btn, I18n.pick("Siguiente", "Next"), Vector2(0, 11), 19, Color(1, 0.96, 0.88), 4)
	dialogue_next_lbl.name = "Caption"
	dialogue_next_lbl.size = Vector2(178, 26)
	dialogue_next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Level-up panel with two improvement choices.
	levelup_dim = ColorRect.new()
	levelup_dim.color = Color(0.03, 0.02, 0.06, 0.65)
	levelup_dim.size = Vector2(W, H)
	levelup_dim.visible = false
	overlay_layer.add_child(levelup_dim)
	levelup_panel = _panel(overlay_layer, Vector2(36, BOARD_Y + 90), Vector2(W - 72, 475), Color(0.1, 0.08, 0.16, 0.97), Color(1, 0.82, 0.35), 20, 3)
	levelup_panel.visible = false
	levelup_title = _label(levelup_panel, I18n.pick("¡Subes a nivel 2!", "Level 2 reached!"), Vector2(28, 22), 26, Color(1, 0.9, 0.55), 5)
	levelup_title.add_theme_font_override("font", serif)
	levelup_hint = _label(levelup_panel, "", Vector2(28, 62), 17, Color(0.88, 0.86, 0.82))
	var opt_a := _panel(levelup_panel, Vector2(24, 106), Vector2(W - 120, 162), Color(0.16, 0.14, 0.24), Color(0.45, 0.82, 0.55), 14, 2)
	levelup_opt_a_title = _label(opt_a, I18n.pick("Temple", "Fortitude"), Vector2(20, 14), 22, Color(0.55, 1.0, 0.65), 4)
	levelup_opt_a_title.add_theme_font_override("font", serif)
	levelup_opt_a_desc = _label(opt_a, I18n.pick("+4 PG máximos, curación completa y +1 CA.", "+4 max HP, full heal and +1 AC."), Vector2(20, 52), 17, Color(0.92, 0.92, 0.95))
	levelup_opt_a_desc.size = Vector2(W - 160, 48)
	levelup_opt_a_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var opt_b := _panel(levelup_panel, Vector2(24, 284), Vector2(W - 120, 162), Color(0.18, 0.12, 0.2), Color(0.95, 0.55, 0.35), 14, 2)
	levelup_opt_b_title = _label(opt_b, I18n.pick("Fuerza", "Might"), Vector2(20, 14), 22, Color(1.0, 0.72, 0.45), 4)
	levelup_opt_b_title.add_theme_font_override("font", serif)
	levelup_opt_b_desc = _label(opt_b, I18n.pick("+1 al ataque y +1 al daño (en nivel 5: Ataque extra).", "+1 attack and +1 damage (level 5: Extra Attack)."), Vector2(20, 52), 17, Color(0.92, 0.92, 0.95))
	levelup_opt_b_desc.size = Vector2(W - 160, 48)
	levelup_opt_b_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Hero selector overlay.
	selector_overlay = _panel(overlay_layer, Vector2(18, 104), Vector2(W - 36, H - 128), Color(0.09, 0.07, 0.13, 0.96), Color(0.85, 0.68, 0.34), 20, 3)
	selector_overlay.visible = false
	var st := _label(selector_overlay, I18n.pick("Elige a tu héroe", "Choose your hero"), Vector2(24, 20), 28, Color(1, 0.9, 0.58), 6)
	st.add_theme_font_override("font", serif)
	_label(selector_overlay, I18n.pick("Elige una tarjeta o revisa tus poderes y tu evolución.", "Choose a card or review your powers and progression."), Vector2(24, 58), 17, Color(0.88, 0.85, 0.8))

	for i in HERO_ORDER.size():
		var hid: String = HERO_ORDER[i]
		var hd := Rules.get_hero(hid)
		var col := i % 2
		var row := i / 2
		var cw := 314.0
		var ch := 320.0
		var card := _panel(selector_overlay, Vector2(22 + col * (cw + 16), 104 + row * (ch + 18)), Vector2(cw, ch), Color(0.15, 0.12, 0.2, 0.95), Color(0.65, 0.52, 0.32), 16, 2)
		var pr := TextureRect.new()
		pr.texture = load("res://assets/ui/retrato_%s.png" % hid)
		pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pr.position = Vector2(16, 16)
		pr.size = Vector2(88, 88)
		card.add_child(pr)
		var nl := _label(card, "%s\n%s" % [hd["name"], hd["class_name"]], Vector2(116, 22), 21, Color(1, 0.95, 0.85), 4)
		nl.add_theme_font_override("font", serif)
		_label(card, I18n.pick("PG %d · CA %d · Ataque +%d", "HP %d · AC %d · Attack +%d") % [hd["hp"], hd["ac"], hd["attack_bonus"]], Vector2(16, 118), 16, Color(0.9, 0.82, 0.65))
		var styles := {
			"ulf": I18n.pick("Une espadas para asestar golpes fuertes. Furia refuerza tus dos próximos impactos. Temerario te ayuda a acertar, pero también facilita los ataques del rival.", "Match swords for powerful hits. Rage strengthens your next two hits. Reckless makes it easier for both you and your enemy to hit."),
			"hildur": I18n.pick("Une escudos para protegerte. Cuando el enemigo gaste tu Guardia, usa Castigo para devolver el golpe. Si te falta salud, puedes curarte.", "Match shields to protect yourself. Use Smite to strike back when an enemy consumes your Guard. You can also heal yourself."),
			"theobald": I18n.pick("Une gemas de maná para lanzar tres dardos que siempre aciertan. Reserva 3 puntos de maná si quieres que tu escudo detenga un golpe.", "Match mana gems to fire three bolts that always hit. Keep 3 mana in reserve if you want your shield to stop a hit."),
			"elowen": I18n.pick("Marca a tu presa. Al activar Espinas, su contador vuelve a tres. Combina dos tipos distintos en jugadas seguidas para disparar una flecha extra.", "Mark your prey. Activating Thorns resets its counter to three. Match different gem types on consecutive moves to fire an extra arrow.")
		}
		var desc := _label(card, styles[hid], Vector2(16, 150), 16, Color(0.94, 0.9, 0.98))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(cw - 32, 156)
		desc.size = Vector2(cw - 32, 156)

	# Long-press contextual help tooltip panel.
	help_panel = _panel(tooltip_layer, Vector2(40, 200), Vector2(420, 148), Color(0.08, 0.06, 0.12, 0.97), Color(0.95, 0.8, 0.38), 14, 3)
	help_panel.visible = false
	help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_title = _label(help_panel, "", Vector2(16, 12), 19, Color(1, 0.9, 0.55), 4)
	help_title.add_theme_font_override("font", serif)
	help_body = _label(help_panel, "", Vector2(16, 44), 15, Color(0.92, 0.92, 0.95))
	RuneUi.reading_label(help_body)
	help_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_body.custom_minimum_size = Vector2(388, 92)
	help_body.size = Vector2(388, 92)

	var practice := Button.new()
	RuneUi.button_skin(practice)
	practice.text = I18n.pick("Poderes y evolución", "Powers and progression")
	practice.position = Vector2(22, 800)
	practice.size = Vector2(W - 80, 68)
	selector_overlay.add_child(practice)
	practice.pressed.connect(func(): _show_power_library(hero_id, true))
	var exp_btn := _panel(selector_overlay, Vector2(22, H - 208), Vector2(W - 80, 56), Color(0.2, 0.14, 0.22), Color(0.85, 0.68, 0.4), 14, 2)
	var exl := _label(exp_btn, I18n.pick("Volver", "Back"), Vector2(0, 14), 21, Color(1, 0.95, 0.84), 4)
	exl.size = Vector2(W - 80, 28)
	exl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exl.add_theme_font_override("font", serif)

	_build_cheats()
	_build_map_overlays()
	_build_title_overlay()
	_build_guide_overlay()
	_build_levels_overlay()
	_build_pause_overlay()
	_build_quick_help_overlay()


func _build_cheats() -> void:
	cheats_dim = ColorRect.new()
	cheats_dim.color = RuneUi.DIM
	cheats_dim.size = Vector2(W, H)
	cheats_dim.hide()
	overlay_layer.add_child(cheats_dim)
	cheats_panel = _panel(overlay_layer, Vector2(36, 140), Vector2(W - 72, H - 280), RuneUi.PANEL, RuneUi.GOLD, 20, 3)
	cheats_panel.hide()
	var heading := _label(cheats_panel, I18n.pick("Trucos", "Cheats"), Vector2(26, 18), 28, RuneUi.CREAM)
	heading.add_theme_font_override("font", serif)
	cheat_message = RuneUi.label_text("", 19, Color.WHEAT)
	cheat_message.position = Vector2(26, 64)
	cheat_message.size = Vector2(cheats_panel.size.x - 52, 70)
	cheats_panel.add_child(cheat_message)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(26, 142)
	scroll.size = Vector2(cheats_panel.size.x - 52, cheats_panel.size.y - 228)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	cheats_panel.add_child(scroll)
	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 10)
	scroll.add_child(actions)
	cheat_level_button = _power_button(actions, I18n.pick("Subir de nivel", "Level up"), _cheat_level_up)
	actions.add_child(RuneUi.label_text(I18n.pick("Historia", "Story"), 22, RuneUi.CREAM))
	for chapter in [1, 2, 3, 4, 5]:
		var target: int = chapter
		_power_button(actions, I18n.pick("Desbloquear y abrir el capítulo %d", "Unlock and open chapter %d") % target,
			func(): _cheat_chapter(target))
	actions.add_child(RuneUi.label_text(I18n.pick("Combate por niveles", "Stage Battles"), 22, RuneUi.CREAM))
	_power_button(actions, I18n.pick("Saltar al nivel siguiente", "Jump to the next stage"), func(): _cheat_jump(1))
	_power_button(actions, I18n.pick("Saltar diez niveles", "Jump ahead ten stages"), func(): _cheat_jump(10))
	_power_button(actions, I18n.pick("Saltar al próximo jefe", "Jump to the next boss"), func():
		_cheat_jump(CombatLevels.EPISODE - _cheat_stage_reference() % CombatLevels.EPISODE)
	)
	_power_button(actions, I18n.pick("Desbloquear hasta el nivel 80", "Unlock through stage 80"), _cheat_unlock_stages)
	actions.add_child(RuneUi.label_text(I18n.pick("Preparar el combate", "Prepare the fight"), 22, RuneUi.CREAM))
	_power_button(actions, I18n.pick("Recuperar vida y maná", "Restore health and mana"), _cheat_refill)
	_power_button(actions, I18n.pick("Añadir 200 monedas", "Add 200 gold"), _cheat_gold)
	_power_button(actions, I18n.pick("Forjar hasta tres potenciadores", "Forge up to three boosters"), _cheat_boosters)
	_power_button(actions, I18n.pick("Limpiar peligros del tablero", "Clear board hazards"), _cheat_clear_hazards)
	_power_button(actions, I18n.pick("Añadir 5 movimientos al combate", "Add 5 moves to the fight"), _cheat_moves)
	_power_button(actions, I18n.pick("Cambiar al héroe siguiente", "Switch to the next hero"), _cheat_switch_hero)
	_power_button(actions, I18n.pick("Ganar el combate actual", "Win the current fight"), _cheat_win)
	_power_button(actions, I18n.pick("Añadir 10 puntos de vida temporales", "Add 10 temporary health"), func():
		temp_hp += 10
		_refresh_header()
		_cheat_notice(I18n.pick("Ahora tienes %d puntos de vida temporales.", "You now have %d temporary health.") % temp_hp)
	)
	var close := _power_button(cheats_panel, I18n.pick("Cerrar", "Close"), func(): _open_cheats(false))
	close.position = Vector2(26, cheats_panel.size.y - 70)
	close.size = Vector2(cheats_panel.size.x - 52, 54)


func _cheat_notice(message: String) -> void:
	cheat_message.text = message
	cheat_level_button.disabled = hero_level >= 8 or river_practice
	overlay_layer.move_child(cheats_dim, -1)
	overlay_layer.move_child(cheats_panel, -1)


func _open_cheats(show_it: bool) -> void:
	cheats_dim.visible = show_it
	cheats_panel.visible = show_it
	if show_it:
		hold_active = false
		drag_from = Vector2i(-1, -1)
		_cheat_notice(I18n.pick("Elige los cambios que quieras aplicar antes de cerrar.", "Choose which changes to apply before closing."))


func _cheat_level_up() -> void:
	if not cheats_panel.visible or cheat_level_pending or levelup_panel.visible:
		return
	if hero_level >= 8 or river_practice:
		_cheat_notice(I18n.pick("No puedes subir de nivel desde aquí.", "You cannot level up from here."))
		return
	var next_level := hero_level + 1
	var target_xp: int = CombatLevels.LEVEL_XP[next_level] if level_mode else Rules.LEVEL_XP[next_level]
	if level_mode:
		var result := CombatLevels.add_hero_xp(level_progress, hero_id, maxi(0, target_xp - xp))
		xp = int(result.xp)
	else:
		xp = maxi(xp, target_xp)
	cheat_level_pending = true
	_open_cheats(false)
	_open_levelup(next_level)



func _cheat_refill() -> void:
	if dying:
		_revive_hero(hp_max)
	hp = hp_max
	mana = max_mana
	_refresh_header()
	_cheat_notice(I18n.pick("Has recuperado toda la vida y el maná.", "You have restored all your health and mana."))


func _cheat_gold() -> void:
	gold += 200
	if level_mode and not river_practice:
		level_progress["gold"] = gold
		CombatLevels.save_progress(level_progress)
	elif expedition_active or map_overlay.visible:
		exp_state["gold"] = gold
		Expedition.save_state(exp_state)
	_refresh_header()
	_cheat_notice(I18n.pick("Has recibido 200 monedas. Ahora tienes %d.", "You received 200 gold. You now have %d.") % gold)


func _cheat_boosters() -> void:
	var types := ["filo_h", "estallido", "destino"]
	var count := 0
	for cell in gems:
		if count == types.size():
			break
		if _ordinary_gem(cell) and not _river_claims(cell):
			specials[cell] = types[count]
			_attach_special_badge(cell, types[count])
			count += 1
	_cheat_notice(I18n.pick("Has forjado %d potenciadores en el tablero.", "You forged %d boosters on the board.") % count)


func _cheat_clear_hazards() -> void:
	for cell in traps.keys() + bombs.keys():
		_clear_cell_hazards(cell)
	_clear_river_marks()
	_cheat_notice(I18n.pick("Has retirado las trampas, bombas y marcas del tablero.", "You cleared the traps, bombs and markers from the board."))


func _cheat_moves() -> void:
	if not level_mode:
		_cheat_notice(I18n.pick("Los movimientos adicionales se usan en Combate por niveles.", "Extra moves apply in Stage Battles."))
		return
	moves_max += 5
	moves_left += 5
	_update_moves_badge()
	_cheat_notice(I18n.pick("Ahora te quedan %d movimientos.", "You now have %d moves left.") % moves_left)


func _cheat_switch_hero() -> void:
	var heroes := ["ulf", "hildur", "theobald", "elowen"]
	var selected: String = heroes[posmod(heroes.find(hero_id) + 1, heroes.size())]
	_apply_hero(selected)
	if level_mode:
		if not river_practice:
			level_progress.hero_id = selected
			CombatLevels.save_progress(level_progress)
		_start_procedural_level(current_level_num)
	elif expedition_active or map_overlay.visible:
		exp_state["hero_id"] = hero_id
		exp_state["subclass"] = Expedition.get_hero_subclass(exp_state, hero_id)
		Expedition.save_state(exp_state)
		if map_overlay.visible:
			_refresh_map()
	_cheat_notice(I18n.pick("Ahora juegas con %s.", "You are now playing as %s.") % Rules.get_hero(hero_id).name)


func _cheat_win() -> void:
	if celebrating or level_result_panel.visible or map_overlay.visible or not enemies.any(func(enemy): return enemy.visible and enemy.hp > 0):
		_cheat_notice(I18n.pick("Ahora mismo no hay un combate activo.", "There is no active battle right now."))
		return
	_clear_river_marks()
	for enemy in enemies:
		if enemy.visible and enemy.hp > 0:
			enemy.damage(enemy.hp)
			enemy.play("muerte")
	_cheat_notice(I18n.pick("Has ganado el combate. Puedes seguir usando los trucos.", "You won the battle. You can keep using cheats."))
	await _victory()
	if cheats_panel.visible:
		_cheat_notice(I18n.pick("Has ganado el combate. El resultado estará disponible al cerrar.", "You won the battle. Close the menu to see the result."))


func _cheat_unlock_stages() -> void:
	level_progress["unlocked_until"] = maxi(int(level_progress.get("unlocked_until", 1)), CombatLevels.EPISODE * CombatLevels.EPISODE_NAMES.size())
	CombatLevels.save_progress(level_progress)
	_cheat_notice(I18n.pick("Puedes jugar hasta el nivel %d.", "You can play through stage %d.") % int(level_progress.unlocked_until))


func _cheat_stage_reference() -> int:
	return current_level_num if level_mode else int(level_progress.get("unlocked_until", 1)) - 1


func _cheat_jump(step: int) -> void:
	if busy or celebrating:
		_cheat_notice(I18n.pick("Espera a que termine el combate.", "Wait for the battle to finish."))
		return
	var destination := _cheat_stage_reference() + step
	level_progress["unlocked_until"] = maxi(int(level_progress.get("unlocked_until", 1)), destination)
	CombatLevels.save_progress(level_progress)
	level_result_dim.hide()
	level_result_panel.hide()
	_hide_tut_card()
	dying = false
	death_box.hide()
	arena_dim.hide()
	cosme_panel.hide()
	cosme_dim.hide()
	map_overlay.hide()
	river_practice = false
	_start_procedural_level(destination)
	_cheat_notice(I18n.pick("Has abierto el nivel %d. El menú sigue disponible.", "You opened stage %d. You can keep using this menu.") % destination)


func _cheat_chapter(chapter: int) -> void:
	if not cheats_panel.visible or cheat_level_pending or levelup_panel.visible:
		return
	if busy or celebrating:
		_cheat_notice(I18n.pick("Espera a que termine el combate.", "Wait for the battle to finish."))
		return
	var updated := Expedition.open_chapter_with_cheats(exp_state, chapter)
	if not Expedition.save_state(updated):
		_cheat_notice(I18n.pick("No se pudo guardar el acceso al capítulo.", "The chapter could not be saved."))
		return
	_show_cheat_chapter(updated)


func _show_cheat_chapter(updated: Dictionary) -> void:
	_open_cheats(false)
	_open_pause(false)
	wave_token += 1
	_open_levels(false)
	_close_node_preview()
	guide_overlay.hide()
	guide_steps.clear()
	guide_idx = 0
	dying = false
	death_box.hide()
	arena_dim.hide()
	cosme_panel.hide()
	cosme_dim.hide()
	exp_state = updated
	level_result_dim.hide()
	level_result_panel.hide()
	_hide_tut_card()
	level_mode = false
	river_practice = false
	tutorial_active = false
	expedition_active = false
	last_expedition_mode = true
	hero_level = int(exp_state.get("level", 1))
	xp = int(exp_state.get("xp", 0))
	gold = int(exp_state.get("gold", 0))
	bonus_atk = int(exp_state.get("bonus_atk", 0))
	bonus_dmg = int(exp_state.get("bonus_damage", 0))
	bonus_ac = int(exp_state.get("bonus_ac", 0))
	extra_attack = bool(exp_state.get("extra_attack", false))
	pending_levelup = 0
	hero_id = str(exp_state.get("hero_id",hero_id))
	_open_map(true)
	_apply_hero(hero_id)
	_refresh_header()



func _show_selector(show_it: bool) -> void:
	selector_overlay.visible = show_it
	if show_it:
		sfx.play_menu_music()


func _select_mode_hero(mode: String, picked: String) -> void:
	_apply_hero(picked)
	if mode == "levels":
		level_progress.hero_id = picked
		CombatLevels.save_progress(level_progress)
	elif mode == "expedition":
		var previous := str(exp_state.hero_id)
		if previous != picked:
			var old_branch := Expedition.get_hero_subclass(exp_state, previous)
			if not old_branch.is_empty():
				Expedition.set_hero_subclass(exp_state,previous,old_branch)
			exp_state.subclass = Expedition.get_hero_subclass(exp_state,picked)
		exp_state.hero_id = picked
		Expedition.save_state(exp_state)


func _open_hero_selector(return_mode: String) -> void:
	selector_return_mode = return_mode
	if overlay_layer != null and selector_overlay != null:
		overlay_layer.move_child(selector_overlay, -1)
	_show_selector(true)


func _build_pause_overlay() -> void:
	pause_dim = ColorRect.new()
	pause_dim.color = Color(0.03, 0.02, 0.06, 0.72)
	pause_dim.size = Vector2(W, H)
	pause_dim.visible = false
	overlay_layer.add_child(pause_dim)

	pause_panel = _panel(overlay_layer, Vector2(80, 220), Vector2(W - 160, 750), Color(0.1, 0.08, 0.16, 0.97), Color(0.95, 0.78, 0.35), 20, 3)
	pause_panel.visible = false
	var pt := _label(pause_panel, I18n.pick("Pausa", "Pause"), Vector2(0, 20), 28, Color(1, 0.9, 0.55), 5)
	pt.add_theme_font_override("font", serif)
	pt.size = Vector2(W - 160, 48)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var bw := W - 208
	var labels_out: Array[Label] = []
	var specs := [
		[I18n.pick("Reanudar", "Resume"), Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58)],
		[I18n.t("options"), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95)],
		[I18n.pick("Ritmo: Turnos", "Pace: Turns"), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95)],
		[I18n.pick("Juego: Manual", "Mode: Manual"), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95)],
		[I18n.pick("Idioma: Español", "Language: English"), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95)],
		[I18n.pick("Dificultad: Normal", "Difficulty: Normal"), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95)],
		["", Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95)],
		[I18n.pick("Reiniciar combate", "Restart battle"), Color(0.2, 0.15, 0.24), Color(0.88, 0.72, 0.4)],
		[I18n.pick("Salir al menú", "Back to menu"), Color(0.28, 0.14, 0.16), Color(0.95, 0.52, 0.45)],
	]
	for idx in specs.size():
		var sp: Array = specs[idx]
		var btn := _panel(pause_panel, Vector2(24, 82 + idx * 70), Vector2(bw, 58), sp[1], sp[2], 14, 2)
		var bl := _label(btn, str(sp[0]), Vector2(0, 15), 20, Color(1, 0.95, 0.88), 4)
		bl.add_theme_font_override("font", serif)
		bl.size = Vector2(bw, 28)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		labels_out.append(bl)
	options_btn = labels_out[1]
	pace_btn = labels_out[2]
	auto_btn = labels_out[3]
	lang_btn = labels_out[4]
	difficulty_btn = labels_out[5]
	speed_label = labels_out[6]
	_refresh_pause_labels()


func _refresh_pause_labels() -> void:
	if speed_label != null:
		speed_label.text = I18n.t("combat_speed_fast" if fast_combat else "combat_speed_normal")
	if difficulty_btn != null:
		difficulty_btn.text = I18n.pick("Dificultad: Difícil (próxima oleada)", "Difficulty: Hard (next wave)") if hard_difficulty else I18n.pick("Dificultad: Normal (próxima oleada)", "Difficulty: Normal (next wave)")
	if options_btn != null:
		options_btn.text = I18n.t("options")
	if pace_btn != null:
		pace_btn.text = I18n.pick("Ritmo: Turnos", "Pace: Turns") if quiet_mode else I18n.pick("Ritmo: Reloj", "Pace: Timed")
	if auto_btn != null:
		auto_btn.text = I18n.pick("Juego: Auto", "Mode: Auto") if auto_play else I18n.pick("Juego: Manual", "Mode: Manual")
	if lang_btn != null:
		lang_btn.text = I18n.pick("Idioma: Español", "Language: English")


func _open_pause(show_it: bool) -> void:
	if pause_panel == null:
		return
	if show_it:
		pause_title_taps = 0
		pause_tap_time = 0.0
		_refresh_pause_labels()
		overlay_layer.move_child(pause_dim, -1)
		overlay_layer.move_child(pause_panel, -1)
	pause_dim.visible = show_it
	pause_panel.visible = show_it


func _open_levelup(lvl: int) -> void:
	pending_levelup = lvl
	var automatic := lvl >= 6 and hero_subclass != ""
	levelup_opt_b_title.get_parent().visible = not automatic
	levelup_panel.size.y = 295 if automatic else 475
	levelup_hint.text = I18n.pick("Recibes esta mejora automáticamente.", "You receive this upgrade automatically.") if automatic else I18n.pick("Elige una mejora para esta partida.", "Choose an upgrade for this run.")
	levelup_auto_timer = 4.5 if auto_play else 0.0
	if lvl >= 6 and hero_subclass != "":
		levelup_title.text = I18n.pick("Has alcanzado el nivel %d.", "You reached level %d.") % lvl
		levelup_opt_a_title.text = I18n.pick("Continuar", "Continue")
		levelup_opt_a_desc.text = _mastery_text(lvl)
	elif lvl >= 3 and hero_subclass == "":
		var subs := Rules.get_subclasses(hero_id)
		levelup_title.text = I18n.pick("¡Nivel 3! Elige subclase", "Level 3! Choose a subclass")
		levelup_opt_a_title.text = subs[0]["name"]
		levelup_opt_a_desc.text = _branch_summary(subs[0])
		levelup_opt_b_title.text = subs[1]["name"]
		levelup_opt_b_desc.text = _branch_summary(subs[1])
	else:
		levelup_title.text = I18n.pick("¡Subes a nivel %d!", "Level %d reached!") % lvl
		levelup_opt_a_title.text = I18n.pick("Temple", "Fortitude")
		var sheet := Rules.get_hero(hero_id)
		var armor := int(sheet.ac) + bonus_ac
		var attack := int(sheet.attack_bonus) + bonus_atk
		var damage := int(sheet.dmg_bonus) + bonus_dmg
		levelup_opt_a_desc.text = I18n.t("upgrade_ac", [hp_max, hp_max + (4 if level_mode else 5), armor, armor + 1])
		levelup_opt_b_title.text = I18n.pick("Fuerza", "Might")
		levelup_opt_b_desc.text = I18n.t("upgrade_atk", [attack, attack + 1, damage, damage + 1])
		if not level_mode:
			levelup_opt_b_desc.text += " " + I18n.t("upgrade_hp", [hp_max, hp_max + 2])
		if lvl == 5:
			levelup_opt_b_desc.text += " " + I18n.t("upgrade_extra")
	overlay_layer.move_child(levelup_dim, -1)
	overlay_layer.move_child(levelup_panel, -1)
	levelup_dim.visible = true
	levelup_panel.visible = true


func _apply_levelup(choice: int) -> void:
	var story_progress := expedition_active or map_overlay.visible
	hero_level = pending_levelup
	pending_levelup = 0
	levelup_auto_timer = 0.0
	levelup_dim.visible = false
	levelup_panel.visible = false
	if level_mode:
		var applied := CombatLevels.apply_hero_levelup(level_progress, hero_id, hero_level, choice)
		var kind := str(applied.get("kind", ""))
		if kind == "mastery":
			if hero_level == 6:
				hp_max += 2
				hp += 2
			_record_roll(_mastery_text(hero_level))
		elif kind == "subclass":
			var picked: Dictionary = applied["picked"]
			hero_subclass = str(picked["id"])
			subclass_rune = picked["rune"]
			hp_max += 2
			hp = mini(hp_max, hp + 4)
			_record_roll(I18n.pick("Subclase %s: desbloqueas el poder %s (+2 PG máx.).", "Subclass %s: unlocked %s power (+2 max HP).") % [picked["name"], subclass_rune["name"]])
		elif kind == "temple":
			hp_max += 4
			hp = hp_max
			bonus_ac += 1
			_record_roll(I18n.pick("Nivel %d (Temple): +4 PG máx., cura completa y +1 CA.", "Level %d (Fortitude): +4 max HP, full heal and +1 AC.") % hero_level)
		else:
			bonus_atk += 1
			bonus_dmg += 1
			if hero_level >= 5:
				extra_attack = true
			_record_roll(I18n.pick("Nivel %d (Fuerza): +1 ataque, +1 daño%s.", "Level %d (Might): +1 attack, +1 damage%s.") % [hero_level, I18n.pick(" y Ataque extra", " and Extra Attack") if hero_level >= 5 else ""])
		if hero_level >= 5 and hero_subclass != "":
			ultimate_rune = Rules.get_ultimate_rune(hero_id, hero_subclass)
			if hero_level == 5:
				_record_roll(I18n.pick("Nivel 5: Desbloqueas el poder definitivo %s.", "Level 5: Unlocked ultimate power %s.") % ultimate_rune["name"])
		if not river_practice and CombatLevels.level_for_xp(xp) > hero_level and capture_path == "":
			pending_levelup = hero_level + 1
	else:
		if hero_level >= 3 and hero_subclass == "":
			var subs := Rules.get_subclasses(hero_id)
			var picked: Dictionary = subs[clampi(choice, 0, 1)]
			hero_subclass = str(picked["id"])
			subclass_rune = picked["rune"]
			# Switching heroes at a shared level only unlocks the missing branch.
			if not story_progress or int(exp_state.get("level",1)) < 3:
				hp_max += 3
				hp = mini(hp_max, hp + 5)
				if story_progress:
					exp_state["bonus_max_hp"] = int(exp_state.get("bonus_max_hp", 0)) + 3
			_record_roll(I18n.pick("Subclase %s: Desbloqueas el poder %s.", "Subclass %s: Unlocked %s power.") % [picked["name"], subclass_rune["name"]])
		elif hero_level >= 6:
			if hero_level == 6:
				hp_max += 2
				hp += 2
				if story_progress:
					exp_state["bonus_max_hp"] = int(exp_state.get("bonus_max_hp", 0)) + 2
			_record_roll(_mastery_text(hero_level))
		elif choice == 0:
			hp_max += 5
			hp = hp_max
			bonus_ac += 1
			if story_progress:
				exp_state["bonus_max_hp"] = int(exp_state.get("bonus_max_hp", 0)) + 5
			_record_roll(I18n.pick("Nivel %d (Temple): +5 PG máx., cura completa y +1 CA.", "Level %d (Fortitude): +5 max HP, full heal and +1 AC.") % hero_level)
		else:
			hp_max += 2
			hp = mini(hp_max, hp + 2)
			bonus_atk += 1
			bonus_dmg += 1
			if hero_level >= 5:
				extra_attack = true
			if story_progress:
				exp_state["bonus_max_hp"] = int(exp_state.get("bonus_max_hp", 0)) + 2
				exp_state["bonus_damage"] = int(exp_state.get("bonus_damage", 0)) + 1
			_record_roll(I18n.pick("Nivel %d (Fuerza): +2 PG máx., +1 ataque, +1 daño%s.", "Level %d (Might): +2 max HP, +1 attack, +1 damage%s.") % [hero_level, I18n.pick(" y Ataque extra", " and Extra Attack") if hero_level >= 5 else ""])
		if hero_level >= 5 and hero_subclass != "":
			ultimate_rune = Rules.get_ultimate_rune(hero_id, hero_subclass)
			if hero_level == 5:
				_record_roll(I18n.pick("Nivel 5: Desbloqueas el poder definitivo %s.", "Level 5: Unlocked ultimate power %s.") % ultimate_rune["name"])
		if story_progress:
			exp_state["hero_id"] = hero_id
			exp_state["level"] = hero_level
			exp_state["xp"] = xp
			exp_state["hp"] = hp
			exp_state["max_hp"] = hp_max
			Expedition.set_hero_subclass(exp_state, hero_id, hero_subclass)
			exp_state["bonus_atk"] = bonus_atk
			exp_state["bonus_ac"] = bonus_ac
			exp_state["extra_attack"] = extra_attack
			Expedition.save_state(exp_state)
		if Rules.level_for_xp(xp) > hero_level and capture_path == "":
			pending_levelup = hero_level + 1
	sfx.play_victory()
	sfx.play_hero_victory()
	_refresh_header()
	if cheat_level_pending:
		cheat_level_pending = false
		_open_cheats(true)
		_cheat_notice(I18n.pick("Tu héroe ha alcanzado el nivel %d.", "Your hero has reached level %d.") % hero_level)


func _refresh_header(animate := false) -> void:
	var w := 185.0 * hp / maxf(1.0, float(hp_max))
	hp_bar.size.x = w
	temp_bar.size.x = minf(185.0, 185.0 * temp_hp / maxf(1.0, float(hp_max)))
	hp_text.text = ("%d+%d/%d" % [hp, temp_hp, hp_max]) if temp_hp > 0 else ("%d/%d" % [hp, hp_max])
	hp_text.add_theme_font_size_override("font_size", 15 if temp_hp > 0 else 20)
	if animate:
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(hp_ghost, "size:x", w, 0.45)
	else:
		hp_ghost.size.x = w
	for i in mana_pips.size():
		mana_pips[i].visible = i < max_mana
		mana_pips[i].position.x = 144 + i * 22 + (8 * floori(float(i) / Rules.SHIELD_COST) if hero_id == "theobald" else 0)
		mana_pips[i].color = Color(0.68, 0.45, 1.0) if i < mana else Color(0.3, 0.24, 0.36)
	gold_label.text = str(gold)
	if level_mode:
		var next_xp := CombatLevels.next_level_xp(hero_level)
		if next_xp > 0:
			wave_label.text = I18n.pick("Nv. %d · Nivel %d · PX %d/%d", "Lv. %d · Stage %d · XP %d/%d") % [hero_level, current_level_num, xp, next_xp]
		else:
			wave_label.text = I18n.pick("Nv. %d (Máx.) · Nivel %d", "Lv. %d (Max) · Stage %d") % [hero_level, current_level_num]
	elif expedition_active and exp_wave_total > 1:
		wave_label.text = I18n.pick("Nv. %d · Ol. %d/%d · PX %d", "Lv. %d · Wave %d/%d · XP %d") % [hero_level, exp_wave_idx + 1, exp_wave_total, xp]
	else:
		wave_label.text = I18n.pick("Nv. %d · Ol. %d · PX %d", "Lv. %d · Wave %d · XP %d") % [hero_level, wave, xp]

	if xp_label != null:
		var xp_table: Array = CombatLevels.LEVEL_XP if level_mode else Rules.LEVEL_XP
		var cur_floor: int = xp_table[hero_level] if hero_level < xp_table.size() else xp
		var next_xp_hud: int = xp_table[hero_level + 1] if hero_level + 1 < xp_table.size() else 0
		if next_xp_hud > 0:
			var remaining := maxi(0, next_xp_hud - xp)
			var span := maxi(1, next_xp_hud - cur_floor)
			var ratio := clampf(float(xp - cur_floor) / float(span), 0.0, 1.0)
			xp_label.text = I18n.pick("Nv. %d · %d/%d PX", "Lv. %d · %d/%d XP") % [hero_level, xp, next_xp_hud]
			xp_bar_fill.size.x = 154.0 * ratio
			xp_rem_label.text = I18n.pick("Faltan %d PX", "%d XP left") % remaining
		else:
			xp_label.text = I18n.pick("Nv. %d · %d PX (Máx.)", "Lv. %d · %d XP (Max)") % [hero_level, xp]
			xp_bar_fill.size.x = 154.0
			xp_rem_label.text = I18n.pick("Nivel máx.", "Max level")
		xp_rem_label.visible = gold < 100

	var runes: Array = Rules.get_hero(hero_id)["runes"]
	for i in 2:
		var r: Dictionary = runes[i]
		var cost: int = r["cost"]
		var style: StyleBoxFlat = rune_panels[i].get_theme_stylebox("panel")
		if r["type"] in ["toggle", "reaction"]:
			var enabled := _is_power_enabled(r)
			if enabled and r.type == "reaction" and mana < cost:
				style.bg_color = Color("392919")
				style.border_color = Color("ffc059")
				style.set_border_width_all(4)
				rune_costs[i].add_theme_color_override("font_color", Color("ffe6ac"))
				rune_icons[i].modulate = Color("ffd889")
				continue
			style.bg_color = Color(0.13, 0.27, 0.21) if enabled else Color(0.20, 0.16, 0.24)
			style.border_color = Color(0.49, 0.93, 0.65) if enabled else Color(0.67, 0.59, 0.72)
			style.set_border_width_all(4 if enabled else 2)
			rune_costs[i].add_theme_color_override("font_color", Color(0.79, 1.0, 0.84) if enabled else Color(0.91, 0.84, 0.95))
			rune_icons[i].modulate = Color.WHITE if enabled else Color(0.7, 0.68, 0.74)
			continue
		var ready: bool = mana >= cost and (r["type"] != "charge" or _counter_available())
		var active_now := (i == 1 and _counter_available()) or (i == 0 and furia_left > 0)
		style.bg_color = Color(0.12, 0.09, 0.15, 0.88)
		rune_costs[i].add_theme_color_override("font_color", Color(0.78, 0.66, 1.0))
		style.border_color = Color(0.45, 1.0, 0.55) if active_now else (Color(1, 0.8, 0.4) if ready else Color(0.55, 0.45, 0.3, 0.8))
		style.set_border_width_all(3 if ready else 2)
		rune_icons[i].modulate = Color(1.25, 1.15, 1.1) if ready else Color(0.55, 0.55, 0.6)
	if not subclass_rune.is_empty():
		var scost := int(subclass_rune["cost"])
		var slit := mana >= scost
		var ssb: StyleBoxFlat = rune_panels[2].get_theme_stylebox("panel")
		ssb.bg_color = Color(0.12, 0.09, 0.15, 0.88)
		rune_costs[2].add_theme_color_override("font_color", Color(0.78, 0.66, 1.0))
		ssb.border_color = Color(1, 0.8, 0.4) if slit else Color(0.55, 0.45, 0.3, 0.8)
		ssb.set_border_width_all(3 if slit else 2)
		rune_icons[2].modulate = Color(1.25, 1.15, 1.1) if slit else Color(0.55, 0.55, 0.6)
	else:
		var ssb_locked: StyleBoxFlat = rune_panels[2].get_theme_stylebox("panel")
		ssb_locked.border_color = Color(0.55, 0.45, 0.3, 0.8)
		ssb_locked.set_border_width_all(2)
		rune_icons[2].modulate = Color(0.6, 0.6, 0.65)
	if not ultimate_rune.is_empty():
		var ucost := _power_cost(ultimate_rune, 3)
		var ulit := mana >= ucost
		var usb: StyleBoxFlat = rune_panels[3].get_theme_stylebox("panel")
		usb.bg_color = Color(0.12, 0.09, 0.15, 0.88)
		rune_costs[3].add_theme_color_override("font_color", Color(0.78, 0.66, 1.0))
		usb.border_color = Color(1, 0.8, 0.4) if ulit else Color(0.55, 0.45, 0.3, 0.8)
		usb.set_border_width_all(3 if ulit else 2)
		rune_icons[3].modulate = Color(1.25, 1.15, 1.1) if ulit else Color(0.55, 0.55, 0.6)
	else:
		var usb_locked: StyleBoxFlat = rune_panels[3].get_theme_stylebox("panel")
		usb_locked.border_color = Color(0.55, 0.45, 0.3, 0.8)
		usb_locked.set_border_width_all(2)
		rune_icons[3].modulate = Color(0.6, 0.6, 0.65)
	_update_runes_ui()
	_draw_power_requirements()


func _health_note(message: String) -> void:
	health_history.push_front(message)
	if health_history.size() > 3:
		health_history.pop_back()


func _heal_with(amount: int, source: String) -> void:
	var gain := mini(amount, hp_max - hp)
	if gain > 0:
		hp += gain
		_health_note(I18n.t("hp_heal", [gain, source]))


func _render_log(category: String) -> void:
	for child in journal_rows.get_children():
		journal_rows.remove_child(child)
		child.queue_free()
	var previous := -1
	var colors := {"failed": Color.SALMON, "hit": Color.GOLD, "hurt": Color.SALMON, "heal": Color.PALE_GREEN, "guard": Color.SKY_BLUE, "power": Color.PLUM, "xp": Color.YELLOW}
	for entry in journal:
		var tags: String = entry.tags
		if category == "damage":
			if not ("hit" in tags or "hurt" in tags):
				continue
		elif category != "" and not category in tags:
			continue
		if previous != entry.turn:
			previous = entry.turn
			journal_rows.add_child(RuneUi.label_text(I18n.pick("Jugada %d","Move %d") % previous, 19, Color.LIGHT_GRAY))
		var row := RuneUi.label_text(entry.line, 18, colors.get(tags.get_slice(" ",0), Color.WHITE))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		journal_rows.add_child(row)
	if not journal_rows.get_child_count():
		journal_rows.add_child(RuneUi.label_text(I18n.pick("Sin entradas","No entries"),18,Color.WHITE))
	(journal_rows.get_parent() as ScrollContainer).scroll_vertical = 0


func _record_roll(formula: String, tags := "") -> void:
	journal.push_front({"turn": journal_move, "line": formula, "tags": tags})
	if journal.size() > 100:
		journal.pop_back()
	log_label.text = formula
	roll_history.push_front(formula)
	if roll_history.size() > 100:
		roll_history.resize(100)
	if log_drawer != null and log_drawer_text != null:
		log_drawer_text.text = "\n".join(roll_history)


# --- Long-Press Contextual Help -----------------------------------------------------------------------------

func _show_river_example(kind: String, remaining: int, owner_name := "") -> void:
	var basket := kind == "basket"
	var body := _new_power_dialog(I18n.pick("Cesta", "Basket") if basket else I18n.pick("Compuerta", "Sluice gate"), 733.0)
	var explanation := I18n.pick(
		"Forma una línea en la casilla de la cesta o en una que comparta un lado con ella. La corriente causa 6 puntos de daño antes de descontar la protección.",
		"Match on the basket or on a square that shares an edge with it. The current deals 6 damage before protection."
	) if basket else I18n.pick(
		"Forma una línea en la casilla de la rueda o en una que comparta un lado con ella. Si se agota el plazo, el enemigo absorberá los próximos %d puntos de daño.",
		"Match on the wheel or on a square that shares an edge with it. If time runs out, the enemy absorbs the next %d damage."
	) % _gate_guard()
	if not owner_name.is_empty():
		explanation = (I18n.pick("Te conviene recogerla. La corriente golpeará a %s, aunque estés apuntando a otro enemigo.", "Collecting it helps you. The current hits %s even if you are targeting someone else.") if basket else I18n.pick("Te conviene pararla. La rueda no hace daño. Si acaba de girar, protege a %s.", "Stopping it helps you. The wheel deals no damage. If it finishes turning, it protects %s.")) % owner_name + "\n\n" + explanation
	body.add_child(RuneUi.label_text(explanation, 21, Color.WHITE))
	var example := Control.new()
	example.custom_minimum_size = Vector2(280, 172)
	example.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(example)
	var gems_demo: Array[TextureRect] = []
	for row in 2:
		for col in 3:
			var square := _panel(example, Vector2(126 + col * 78, row * 78), Vector2(74, 74), RuneUi.BUTTON, RuneUi.BLUE, 10, 2)
			square.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var picture := TextureRect.new()
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.texture = gem_tex["espada" if (row == 0) != (col == 1) else "mana"]
			picture.position = square.position + Vector2(10, 8)
			picture.size = Vector2(54, 54)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			example.add_child(picture)
			gems_demo.append(picture)
	var mark := TextureRect.new()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture = load("res://assets/ui/river_%s.png" % kind)
	mark.position = Vector2(249, 121)
	mark.size = Vector2(37, 37)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	example.add_child(mark)
	var hint := RuneUi.label_text(
		I18n.pick("Intercambia las dos gemas del centro.", "Swap the two middle gems.") if basket else I18n.pick("Quedan %d movimientos. Intercambia las dos gemas del centro para detener la rueda.", "%d moves remain. Swap the two middle gems to stop the wheel.") % remaining,
		20, Color.WHEAT)
	body.add_child(hint)
	var initial_top := gems_demo[1].position
	var initial_bottom := gems_demo[4].position
	var controls := {}
	controls.play = _power_button(body, I18n.pick("Ver la jugada", "Show the move"), func():
		controls.play.disabled = true
		gems_demo[1].position = initial_top
		gems_demo[4].position = initial_bottom
		mark.show()
		for col in 3:
			gems_demo[0 if col == 0 else (4 if col == 1 else 2)].modulate = Color.WHITE
		var animation := example.create_tween()
		animation.tween_property(gems_demo[1], "position", initial_bottom, 0.30)
		animation.parallel().tween_property(gems_demo[4], "position", initial_top, 0.30)
		animation.tween_callback(func():
			for index in [0, 4, 2]:
				gems_demo[index].modulate = Color.WHEAT
			mark.hide()
			hint.text = I18n.pick("La línea de espadas toca la cesta por arriba. La corriente golpea al rival.", "The three swords touch the basket from above. The current strikes the enemy.") if basket else I18n.pick("La línea de espadas toca la rueda por arriba. La compuerta se detiene.", "The three swords touch the wheel from above. The gate stops.")
			controls.play.disabled = false
		)
	)


func _show_help_at(pos: Vector2) -> void:
	if not busy and not celebrating:
		for mark in river_marks:
			var cell: Vector2i = mark.cell
			if Rect2(_cell_centre(cell) - Vector2.ONE * cell_px * 0.5, Vector2.ONE * cell_px).has_point(pos):
				_show_river_example(str(mark.kind), int(mark.remaining), _enemy_name(mark.owner))
				return
	for slot in 4:
		if Rect2(BOARD_X + slot * 164.0, RUNES_Y, 152, 72).has_point(pos) and not busy and not celebrating:
			var powers: Array = Rules.get_hero(hero_id).runes + [subclass_rune, ultimate_rune]
			if not powers[slot].is_empty():
				_practice_power(hero_id, powers[slot])
				return
	var info := _describe_at(pos)
	if info.size() == 3 and not busy and not celebrating:
		_enemy_page(info[2], info[1])
		return
	if chime_strip.visible and chime_strip.get_global_rect().has_point(pos) and not busy and not celebrating:
		var body := _new_power_dialog(info[0],850)
		body.add_child(RuneUi.label_text(info[1],21,RuneUi.CREAM))
		return
	help_title.text = info[0]
	help_body.text = info[1]
	help_body.size.y = help_body.get_minimum_size().y
	help_panel.size.y = maxf(148.0, help_body.position.y + help_body.size.y + 16.0)
	var x := clampf(pos.x - help_panel.size.x * 0.5, 14.0, W - help_panel.size.x - 14.0)
	var y := pos.y - help_panel.size.y - 28.0
	if y < 16.0:
		y = minf(pos.y + 28.0, H - help_panel.size.y - 16.0)
	help_panel.position = Vector2(x, y)
	help_panel.visible = true


func _gem_help(k: String) -> Array:
	return [I18n.t("gem_name_" + k), I18n.t("gem_help_" + k)]


func _describe_at(pos: Vector2) -> Array[String]:
	if moves_badge.visible and moves_badge.get_global_rect().has_point(pos):
		var goals := CombatLevels.star_targets(moves_max,hp_max)
		return [I18n.t("guide_stage"),I18n.t("guide_stars",[moves_left,goals[0].x,goals[0].y,goals[1].x,goals[1].y])]
	if chime_strip != null and chime_strip.visible and chime_strip.get_global_rect().has_point(pos):
		if orbit_ward:
			return [I18n.pick("Barrera activa","Ward active"),I18n.pick("Ya estás protegido. La barrera detendrá el siguiente hechizo rival, pero aún puedes recibir el golpe.","You are protected. The ward stops the next enemy spell, but the attack can still hit.")]
		if level_mode and chimes.size() == 1:
			return [I18n.pick("Último paso","Last step"),I18n.pick("Junta tres gemas del tipo que queda y ganas dos movimientos.","Match three gems of the remaining kind for two extra moves.")]
		return [chime_strip.get_child(0).text, I18n.t("guide_contract" if level_mode else "guide_orbit" if exp_state.chapter == 5 else "guide_chime")]
	for mark in river_marks:
		var cell: Vector2i = mark.cell
		if not Rect2(_cell_centre(cell) - Vector2.ONE * cell_px * 0.5, Vector2.ONE * cell_px).has_point(pos):
			continue
		if mark.kind == "basket":
			return [I18n.pick("Cesta", "Basket"), I18n.pick("Combina gemas sobre la cesta o en una casilla que comparta un lado con ella. La corriente causará 6 puntos de daño antes de descontar la protección.", "Match on the basket or on a square that shares an edge with it. The current deals 6 damage before protection.")]
		return [I18n.pick("Compuerta", "Sluice gate"), I18n.pick("Puedes detener la rueda si combinas gemas sobre ella o en una casilla que comparta un lado con ella. Quedan %d movimientos. Si sigue girando, el enemigo absorberá los próximos %d puntos de daño.", "You can stop the wheel by matching on it or on a square that shares an edge with it. You have %d moves. If it keeps turning, the enemy will absorb the next %d damage.") % [int(mark.remaining), _gate_guard()]]
	if Rect2(22, 12, 76, 76).has_point(pos):
		var hd := Rules.get_hero(hero_id)
		return [I18n.pick("%s (%s · Nv. %d)", "%s (%s · Lv. %d)") % [hd["name"], hd["class_name"], hero_level],
			I18n.pick("Tienes %d de %d puntos de salud. Tu armadura vale %d y sumas %d a la tirada para acertar. Toca el retrato para cambiar de héroe.", "You have %d of %d health. Your armor is %d and you add %d to rolls to hit. Tap the portrait to switch heroes.") % [hp, hp_max, int(hd["ac"]) + bonus_ac, int(hd["attack_bonus"]) + bonus_atk]]
	if Rect2(422, 10, 212, 38).has_point(pos):
		var xp_table: Array = CombatLevels.LEVEL_XP if level_mode else Rules.LEVEL_XP
		var next_xp_h: int = xp_table[hero_level + 1] if hero_level + 1 < xp_table.size() else 0
		if next_xp_h > 0:
			return [I18n.pick("Experiencia (Nv. %d)", "Experience (Lv. %d)") % hero_level, I18n.t("guide_xp") % [xp, maxi(0, next_xp_h - xp), hero_level + 1]]
		return [I18n.pick("Experiencia (Nv. %d)", "Experience (Lv. %d)") % hero_level, I18n.pick("Llevas %d PX. Has alcanzado el nivel máximo.", "You have %d XP. Maximum level reached.") % xp]
	if Rect2(108, 12, 306, 40).has_point(pos):
		var hd := Rules.get_hero(hero_id)
		return [I18n.pick("Salud y Armadura", "Health & Armor"), I18n.pick("Tienes %d de %d puntos de salud y %d puntos temporales que absorben daño primero. Tu armadura vale %d.", "You have %d of %d health and %d temporary points that absorb damage first. Your armor is %d.") % [hp, hp_max, temp_hp, int(hd["ac"]) + bonus_ac] + " " + I18n.t("guide_attacks") + ("" if health_history.is_empty() else "\n\n" + "\n".join(health_history))]
	if Rect2(140, 52, 270, 34).has_point(pos):
		return [I18n.pick("Reserva de maná", "Mana Pool"), I18n.t("guide_mana") % [mana, max_mana] + (" " + I18n.t("shield_groups") if hero_id == "theobald" else "")]
	if Rect2(416, 48, 88, 38).has_point(pos):
		return [I18n.pick("Bolsa de oro", "Gold Pouch"), I18n.pick("Llevas %d monedas de oro obtenidas en el combate.", "You carry %d gold coins earned in battle.") % gold]
	if Rect2(540, 12, 78, 36).has_point(pos):
		return [I18n.pick("Ritmo de combate", "Combat Pace"), I18n.pick("En Turnos, los enemigos se preparan después de cada jugada. En Reloj, sus barras avanzan mientras piensas.", "In Turns, enemies prepare after each move. In Timed, their bars fill while you think.")]
	if Rect2(618, 12, 86, 34).has_point(pos):
		return [I18n.pick("Modo Manual / Auto", "Manual / Auto Mode"), I18n.pick("En Manual eliges cada jugada. En Automático, el juego elige por ti.", "In Manual, you choose each move. In Auto, the game chooses for you.")]
	if Rect2(W - 84, 12, 70, 68).has_point(pos):
		return [I18n.pick("Pausa", "Pause"), I18n.pick("Abre el menú de pausa para configurar el sonido, el ritmo, el modo automático o salir.", "Opens the pause menu for sound, pace, language, auto mode or exit.")]
	for i in 4:
		if Rect2(BOARD_X + i * 164.0, RUNES_Y, 152, 72).has_point(pos):
			if i < 2:
				var r: Dictionary = Rules.get_hero(hero_id)["runes"][i]
				return [I18n.pick("Poder: %s (coste %d maná)", "Power: %s (cost %d mana)") % [r["name"], r["cost"]], r["desc"]]
			if i == 2:
				if not subclass_rune.is_empty():
					return [I18n.pick("Poder de subclase: %s (coste %d maná)", "Subclass power: %s (cost %d mana)") % [subclass_rune["name"], subclass_rune["cost"]], subclass_rune["desc"]]
				return [I18n.pick("Hueco de poder vacío", "Empty power slot"), I18n.pick("Se desbloquea al elegir subclase en el nivel 3.", "Unlocks when choosing a subclass at level 3.")]
			if not ultimate_rune.is_empty():
				return [I18n.pick("Poder definitivo: %s (coste %d maná)", "Ultimate power: %s (cost %d mana)") % [ultimate_rune["name"], ultimate_rune["cost"]], ultimate_rune["desc"]]
			return [I18n.pick("Hueco de poder definitivo", "Ultimate power slot"), I18n.pick("Se desbloquea automáticamente al alcanzar el nivel 5.", "Unlocks automatically upon reaching level 5.")]
	var help_c := _pos_to_cell(pos)
	if help_c.x >= 0 and gems.has(help_c):
		var c := help_c
		var k: String = gems[c].get_meta("kind")
		var base_h: Array = _gem_help(k)
		var extra := ""
		if gems[c] == ember_gem:
			extra += I18n.pick(" Esta gema lleva Ascua. Cuando la consumas con una combinación o un potenciador, causará entre 3 y 8 puntos de daño a cada enemigo vivo.", "This gem carries Ember. When a match or booster clears it, it deals 3 to 8 damage to each living enemy.")
		if specials.has(c):
			match specials[c]:
				"filo_h": extra += I18n.t("hint_filo_h")
				"filo_v": extra += I18n.t("hint_filo_v")
				"estallido": extra += I18n.t("hint_blast")
				"destino": extra += I18n.t("hint_die")
		if traps.has(c):
			var tkind := str(traps[c]["kind"])
			if tkind == "coraza":
				extra += I18n.pick(" La coraza tiene %d capas. Combina esta gema o las de al lado para quitar una capa y herir al gólem cuando se rompa.", " The shell has %d layers. Match this gem or its neighbors to remove a layer. Breaking it hurts the golem.") % int(traps[c].layers)
			elif tkind == "escarcha":
				extra += I18n.pick("\n• Puedes mover la gema con su escarcha. La primera combinación rompe el hielo y deja la gema en el tablero. En otra jugada ya puedes combinarla para usar su efecto.", "\n• You can move the gem with its frost. The first match breaks the ice and leaves the gem on the board. Match it on another move to use its effect.")
			elif tkind == "podredumbre":
				extra += I18n.pick("\n• Combina la gema maldita antes de que pasen %d asaltos. Si sigue maldita, perderás 3 puntos de salud.", "\n• Match the cursed gem within %d turns. If it is still cursed, you lose 3 health.") % int(traps[c].get("turns", 2))
			else:
				extra += I18n.pick("\n• La telaraña inmoviliza la gema. Forma una línea con ella para liberarla.", "\n• The web holds the gem in place. Form a match with it to break the web.")
		if bombs.has(c):
			extra += I18n.pick("\n• La bomba estallará en %d asaltos. Combina su gema para desactivarla.", "\n• The bomb will explode in %d turns. Match its gem to defuse it.") % bombs[c]["turns"]
		return [base_h[0], base_h[1] + extra]
	if Rect2(14, ARENA_Y + 10, W - 28, LOG_RIBBON_HEIGHT).has_point(pos):
		return [I18n.pick("Registro de tiradas", "Roll log"), I18n.t("guide_log")]
	if pos.y >= ARENA_Y:
		for e in enemies:
			if e.hp > 0 and absf(pos.x - e.position.x) < 76.0 and pos.y >= e.position.y - 260.0 and pos.y <= e.position.y + 24.0:
				var eid: String = e.get_meta("enemy_id", "goblin")
				var ed := Rules.get_enemy(eid)
				var remaining := maxf(0, 1.0 - e.initiative)
				var moves := ceili(remaining / _initiative_step())
				var timing := I18n.pick("Actúa en %d jugadas","Acts in %d moves") % moves
				if moves == 1:
					timing = I18n.pick("Actúa tras tu próxima jugada","Acts after your next move")
				elif moves == 0:
					timing = I18n.pick("Listo para actuar","Ready to act")
				if not quiet_mode:
					timing = I18n.pick("Actúa en ≈%.1f s","Acts in ≈%.1f s") % (remaining * ROUND * (1 if auto_play else 1.45) / (1.16 if _mill_chapter() else 1.0))
				if dying:
					timing = I18n.pick("En pausa durante las salvaciones","Paused during death saves")
				if eid in ["queen","eclipse"]:
					var second := int(e.get_meta("casts",0)) % 2 == 1
					var role := ("bishop" if second else "rook") if eid == "queen" else ("diver" if second else "oracle")
					ed.desc = I18n.pick("Próximo hechizo · ","Next spell · ") + Rules.get_enemy(role).desc + I18n.pick(" A media vida lanza magia en cada ataque."," At half health every attack casts a spell.")
				var rage := int(eid in ["rasca","caballero_cripta","morduk"] and (rasca_phase2 or e.hp <= e.hp_max / 2))
				var bonus := int(e.get_meta("dmg_bonus",ed.dmg_bonus)) + rage
				var multiplier := 2 if wave_hard else 1
				var stats := I18n.t("foe_stats",[e.hp,e.hp_max,e.get_meta("ac",ed.ac),
					int(e.get_meta("atk",ed.atk))+rage,(1+bonus)*multiplier,
					(int(e.get_meta("dmg_sides",ed.dmg_sides))+bonus)*multiplier])
				if e == marked_enemy:
					stats += I18n.pick(" · Presa %d"," · Mark %d") % mark_left
				if e.intent == "spell":
					var fast: bool = eid in ["bell","queen","eclipse"] and e.hp*2 <= e.hp_max
					var casting := fast or int(e.get_meta("beats",0)) % 2 == 0
					var upcoming := I18n.t("book_ready" if casting else "book_wait")
					if orbit_ward:
						upcoming += " " + I18n.pick("Ya tienes una barrera contra el siguiente hechizo.","Your ward is ready for the next spell.")
					return [ed.name,timing + "\n" + upcoming + "\n" + ed.desc + "\n" + stats,eid]
				return [ed.name, timing + "\n" + ed.desc + "\n" + stats]
		if absf(pos.x - hero.position.x) < 90.0:
			var hd := Rules.get_hero(hero_id)
			var action := I18n.pick("Combina espadas para atacar ahora.", "Match swords to attack now.")
			if auto_play:
				action = I18n.pick("Jugada automática en ≈%.1f s","Auto move in ≈%.1f s") % maxf(0,next_move)
			if dying:
				action = (I18n.pick("Salvación tras la jugada","Save after your move") if quiet_mode and not auto_play else I18n.pick("Salvación en %.1f s","Save in %.1f s") % maxf(0,death_timer))
				action += I18n.pick(" · Aciertos %d · Fallos %d"," · Successes %d · Failures %d") % [death_successes,death_failures]
				action += "\n" + I18n.t("guide_dying")
			action += "\n" + I18n.t("guide_hero",[hp,hp_max,int(hd.ac)+bonus_ac,guard])
			if furia_left > 0:
				action += "\n" + I18n.t("guide_fury",[furia_left])
			if smite_ready:
				action += I18n.pick(" · Castigo listo"," · Smite ready")
			return [hd.name, action]
	return ["Rune & Roll", I18n.t("guide_general")]


# --- Loop & Input -------------------------------------------------------------------------------------------

func _show_save_status() -> void:
	if is_instance_valid(save_banner):
		return
	save_banner = RuneUi.label_text(I18n.t("save_error" if Expedition.SafeFile.failed else "save_back"), 19, RuneUi.CREAM)
	Expedition.SafeFile.failed = false
	Expedition.SafeFile.recovered = false
	var banner := _panel(overlay_layer, Vector2(30, 100), Vector2(W - 60, 94), RuneUi.PANEL, RuneUi.GOLD, 16, 3)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_banner.position = Vector2(16, 10)
	save_banner.size = Vector2(W - 92, 74)
	save_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(save_banner)
	get_tree().create_timer(6.0, true, false, true).timeout.connect(banner.queue_free)


func _process(delta: float) -> void:
	if Expedition.SafeFile.failed or Expedition.SafeFile.recovered:
		_show_save_status()
	clock += delta
	if loading_layer != null and loading_layer.visible and loading_die != null:
		loading_t += delta
		var c := cos(loading_t * 4.8)
		loading_die.scale = Vector2(c, 1.0)
		var shade := 0.78 + 0.22 * absf(c)
		loading_die.modulate = Color(shade, shade, shade, 1.0)
		loading_die.position.y = (H - 136.0) * 0.5 - 32.0 + sin(loading_t * 3.0) * 6.0
	if capture_path != "" and clock >= capture_at:
		get_viewport().get_texture().get_image().save_png(capture_path)
		capture_path = ""
		_quit_after_audio()
	if is_instance_valid(power_window):
		return
	if hold_active and not help_shown:
		hold_timer -= delta
		if hold_timer <= 0.0:
			help_shown = true
			drag_from = Vector2i(-1, -1)
			_set_selected(Vector2i(-1, -1))
			_show_help_at(hold_pos)
			return

	if levelup_panel.visible and auto_play and not cheat_level_pending and capture_path == "":
		levelup_auto_timer -= delta
		levelup_title.text = I18n.pick("¡Subes a nivel %d! (Auto: %d s)", "Level %d reached! (Auto: %d s)") % [pending_levelup, maxi(1, int(ceil(levelup_auto_timer)))]
		if levelup_auto_timer <= 0.0:
			_apply_levelup(rng.randi_range(0, 1))
			return

	_tick_auto_modals(delta)

	if help_panel.visible or title_overlay.visible or selector_overlay.visible or cosme_panel.visible or log_drawer.visible or levelup_panel.visible or cheats_panel.visible or map_overlay.visible or event_panel.visible or camp_panel.visible or shop_panel.visible or (tut_card_panel != null and tut_card_panel.visible) or (levels_overlay != null and levels_overlay.visible) or (level_result_panel != null and level_result_panel.visible) or (pause_panel != null and pause_panel.visible) or (levels_shop_panel != null and levels_shop_panel.visible) or (reset_panel != null and reset_panel.visible) or (dialogue_panel != null and dialogue_panel.visible) or (quick_help_panel != null and quick_help_panel.visible):
		return
	_idle_board()
	if guide_overlay != null and guide_overlay.visible:
		guide_pulse_t += delta
		var pulse_a := 0.72 + 0.28 * sin(guide_pulse_t * 5.0)
		if is_instance_valid(guide_hl_a):
			guide_hl_a.modulate.a = pulse_a
		if is_instance_valid(guide_hl_b):
			guide_hl_b.modulate.a = pulse_a
	if busy or celebrating:
		return
	if (pending_levelup > hero_level or (pending_levelup >= 3 and hero_subclass == "")) and capture_path == "":
		_open_levelup(pending_levelup)
		return
	if dying:
		if not quiet_mode or auto_play:
			death_timer -= delta
			if death_timer <= 0.0:
				_run_death_save()
		else:
			var valid_d := _find_valid_move()
			if valid_d.is_empty():
				_shuffle_board()
		return

	# Auto-shuffle if no moves exist; otherwise pulse a hint after 5 s idle in Manual.
	var valid := _find_valid_move()
	if valid.is_empty():
		_shuffle_board()
		return
	if not auto_play:
		idle_hint_timer += delta
		if idle_hint_timer >= 5.0:
			idle_hint_timer = 0.0
			_pulse_hint(valid)

	if not quiet_mode:
		var speed := ROUND if auto_play else ROUND * 1.45
		for e in enemies:
			if e.hp > 0:
				e.initiative += delta / speed * (1.16 if _mill_chapter() else 1.0)
	if auto_play and not (tutorial_active and guide_idx < guide_steps.size()):
		next_move -= delta
		if next_move <= 0.0:
			_player_move()
			return
	for e in enemies:
		if e.hp > 0 and e.initiative >= 1.0:
			_enemy_act(e)
			return


func _idle_board() -> void:
	next_shine -= get_process_delta_time()
	if next_shine <= 0.0 and not gems.is_empty():
		next_shine = visual_rng.randf_range(0.5, 1.4)
		var keys := gems.keys()
		var pick = gems[keys[visual_rng.randi() % keys.size()]]
		if is_instance_valid(pick) and pick.material and pick.material.shader == SHINE:
			var g: Sprite2D = pick
			var mat: ShaderMaterial = g.material
			var tw := create_tween()
			tw.tween_method(func(v: float): mat.set_shader_parameter("phase", v), -0.3, 1.3, 0.45)
	var t := Time.get_ticks_msec() * 0.001
	for c in gems:
		var any = gems[c]
		if not is_instance_valid(any):
			continue
		var g: Sprite2D = any
		if not g.has_meta("busy"):
			g.self_modulate = Color.WHITE * (1.0 + 0.07 * sin(t * 2.2 + c.x * 0.9 + c.y * 1.3))


func _set_selected(c: Vector2i) -> void:
	selected = c
	if c.x < 0:
		sel_box.visible = false
	else:
		sel_box.position = Vector2(board_ox, board_oy) + Vector2(c) * cell_px + Vector2(3, 3)
		sel_box.visible = true


func _input(event: InputEvent) -> void:
	if not is_instance_valid(options) and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		sfx.haptics.play("tap")
	if is_instance_valid(news):
		if event.is_action_pressed("ui_cancel"):
			news.queue_free()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(options):
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			options.back()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if is_instance_valid(cheats_panel) and cheats_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_open_cheats(false)
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(log_drawer) and log_drawer.visible:
		if event.is_action_pressed("ui_cancel"):
			log_drawer.hide()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if not Rect2(log_drawer.position, log_drawer.size).has_point(event.position):
				log_drawer.hide()
				get_viewport().set_input_as_handled()
		return
	if is_instance_valid(power_window):
		if event.is_action_pressed("ui_cancel"):
			_close_power_dialog()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(first_language):
		return
	if is_instance_valid(casual_intro):
		if event.is_action_pressed("ui_cancel"):
			_close_casual_menu_intro()
			get_viewport().set_input_as_handled()
		return
	if intro_active:
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventMouseButton and event.pressed:
		sfx.start_music()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if not event.pressed:
			hold_active = false
			drag_from = Vector2i(-1, -1)
			if help_shown:
				help_shown = false
				help_panel.visible = false
				drag_moved = false
				return
			if drag_moved:
				drag_moved = false
				return
			_handle_tap(pos)
			return

		idle_hint_timer = 0.0
		if quick_help_panel != null and quick_help_panel.visible:
			var qh_rect := Rect2(quick_help_panel.position, quick_help_panel.size)
			var ok_rect := Rect2(quick_help_panel.position.x + 80, quick_help_panel.position.y + quick_help_panel.size.y - 76, quick_help_panel.size.x - 160, 54)
			if ok_rect.has_point(pos) or not qh_rect.has_point(pos):
				_open_quick_help(false)
			return
		if levelup_panel.visible:
			# Consume the press before the chosen upgrade reveals the buttons underneath.
			get_viewport().set_input_as_handled()
			if Rect2(36 + 24, BOARD_Y + 90 + 106, W - 120, 162).has_point(pos):
				_apply_levelup(0)
			elif levelup_opt_b_title.get_parent().visible and Rect2(36 + 24, BOARD_Y + 90 + 284, W - 120, 162).has_point(pos):
				_apply_levelup(1)
			return
		if dialogue_panel != null and dialogue_panel.visible:
			var skip_rect := Rect2(24 + W - 48 - 110, H - 350 + 14, 94, 34)
			if skip_rect.has_point(pos):
				_close_dialogue()
			else:
				_advance_dialogue()
			return
		if tut_card_panel != null and tut_card_panel.visible:
			if Rect2(tut_card_panel.position + tut_card_btn_ok.position, tut_card_btn_ok.size).has_point(pos):
				_on_tut_card_ok()
				return
			if tut_card_btn_skip.visible and Rect2(tut_card_panel.position + tut_card_btn_skip.position, tut_card_btn_skip.size).has_point(pos):
				_on_tut_card_skip()
				return
			return
		if reset_panel != null and reset_panel.visible:
			var rbw := (W - 188) * 0.5 - 8
			if Rect2(70 + 24, BOARD_Y + 120 + 204, rbw, 56).has_point(pos):
				_confirm_reset_progress()
				return
			if Rect2(70 + 24 + rbw + 16, BOARD_Y + 120 + 204, rbw, 56).has_point(pos):
				_open_reset_confirm(false)
				return
			return
		if levels_shop_panel != null and levels_shop_panel.visible:
			var cat := CombatLevels.shop_catalog(level_progress)
			for idx in cat.size():
				if Rect2(40 + 24, BOARD_Y + 10 + 104 + idx * 92, W - 128, 80).has_point(pos):
					_on_levels_shop_buy(str(cat[idx]["id"]))
					return
			if Rect2(40 + 40, BOARD_Y + 10 + 482, W - 160, 56).has_point(pos):
				_close_levels_shop()
				return
			return
		if pause_panel != null and pause_panel.visible:
			if Rect2(80, 220, W - 160, 72).has_point(pos):
				var now_s := float(Time.get_ticks_msec()) / 1000.0
				if now_s - pause_tap_time > 2.5:
					pause_title_taps = 0
				pause_tap_time = now_s
				pause_title_taps += 1
				if pause_title_taps >= 5:
					pause_title_taps = 0
					cheats_unlocked = true
					_update_runes_ui()
					sfx.play_victory()
					_open_pause(false)
					_open_cheats(true)
				return
			for idx in 9:
				if Rect2(80 + 24, 220 + 82 + idx * 70, W - 208, 58).has_point(pos):
					match idx:
						0:
							_open_pause(false)
						1:
							_open_options()
						2:
							quiet_mode = not quiet_mode
							_refresh_pause_labels()
						3:
							auto_play = not auto_play
							_refresh_pause_labels()
						4:
							I18n.set_lang("es" if I18n.is_en() else "en", true)
							get_tree().reload_current_scene()
						5:
							hard_difficulty = not hard_difficulty
							var cfg := ConfigFile.new()
							cfg.set_value("game", "hard", hard_difficulty)
							cfg.save("user://dificultad.cfg")
							_refresh_pause_labels()
						6:
							fast_combat = not fast_combat
							var prefs := ConfigFile.new()
							prefs.load("user://animations.cfg")
							prefs.set_value("speed", "combat", fast_combat)
							if prefs.save("user://animations.cfg") != OK:
								Expedition.SafeFile.failed = true
							_refresh_pause_labels()
						7:
							_open_pause(false)
							_retry_combat()
						8:
							_open_pause(false)
							if not level_progress.is_empty() and not river_practice:
								CombatLevels.save_progress(level_progress)
							if not exp_state.is_empty():
								Expedition.save_state(exp_state)
							expedition_active = false
							tutorial_active = false
							if guide_overlay != null:
								guide_overlay.visible = false
							_hide_tut_card()
							if level_mode:
								_open_levels(true)
							elif last_expedition_mode:
								_open_map(true)
							else:
								title_overlay.visible = true
								sfx.play_menu_music()
					return
			return
		if title_overlay.visible:
			if is_instance_valid(casual_intro):
				return
			if CASUAL_BUTTON.has_point(pos):
				get_tree().change_scene_to_file("res://scenes/casual.tscn")
				return
			if TITLE_HELP_BUTTON.has_point(pos):
				_show_casual_menu_intro(0)
				return
			if Rect2(W - 144, 24, 120, 44).has_point(pos):
				I18n.set_lang("es" if I18n.is_en() else "en", true)
				_with_loading(func(): get_tree().reload_current_scene())
				return
			if Rect2(90, 500, W - 180, 70).has_point(pos):
				title_overlay.visible = false
				_open_hero_selector("tutorial")
				return
			if Rect2(90, 588, W - 180, 70).has_point(pos):
				title_overlay.visible = false
				_open_hero_selector("expedition")
				return
			if Rect2(90, 676, W - 180, 70).has_point(pos):
				title_overlay.visible = false
				_open_hero_selector("levels")
				return
			if Rect2(120, 764, W - 240, 54).has_point(pos):
				_open_options()
				return
			if not OS.has_feature("web") and Rect2(120, 834, W - 240, 54).has_point(pos):
				if not level_progress.is_empty():
					CombatLevels.save_progress(level_progress)
				if not exp_state.is_empty():
					Expedition.save_state(exp_state)
				_quit_after_audio()
				return
			if Rect2(140, H - 76, W - 280, 48).has_point(pos):
				OS.shell_open("https://www.geesebumps.com")
				return
			return
		if selector_overlay.visible:
			if Rect2(18 + 22, 104 + H - 208, W - 80, 56).has_point(pos):
				_show_selector(false)
				if not (levels_overlay != null and levels_overlay.visible) and not map_overlay.visible:
					title_overlay.visible = true
					sfx.play_menu_music()
				selector_return_mode = ""
				return
			for i in HERO_ORDER.size():
				var col := i % 2
				var row := i / 2
				var rect := Rect2(18 + 22 + col * 330, 104 + 104 + row * 338, 314, 320)
				if rect.has_point(pos):
					var picked_hid: String = HERO_ORDER[i]
					var mode := selector_return_mode
					selector_return_mode = ""
					_show_selector(false)
					_with_loading(func():
						_select_mode_hero(mode, picked_hid)
						if mode == "tutorial":
							_start_tutorial_intro()
						elif mode == "expedition":
							_open_map(true)
						elif mode == "levels":
							_open_levels(true)
						else:
							if levels_overlay != null and levels_overlay.visible:
								_refresh_levels_overlay()
							if map_overlay != null and map_overlay.visible:
								_refresh_map()
					)
					return
			return
		if level_result_panel != null and level_result_panel.visible:
			if Rect2(70 + 24, BOARD_Y + 80 + 224, (W - 188) * 0.5 - 8, 56).has_point(pos):
				level_result_dim.visible = false
				level_result_panel.visible = false
				if river_practice:
					_start_procedural_level(current_level_num)
				elif str(current_level_def.get("tag", "")) == "jefe":
					_open_levels_shop(true, true)
				else:
					_choose_level(current_level_num + 1)
				return
			if Rect2(70 + 24 + (W - 188) * 0.5 + 8, BOARD_Y + 80 + 224, (W - 188) * 0.5 - 8, 56).has_point(pos):
				level_result_dim.visible = false
				level_result_panel.visible = false
				_open_levels(true)
				return
			return
		if levels_overlay != null and levels_overlay.visible:
			if Rect2(28, 86, W - 56, 62).has_point(pos):
				_open_hero_selector("levels")
				return
			if Rect2(128,160,464,46).has_point(pos):
				_show_league()
				return
			if Rect2(28, 160, 88, 46).has_point(pos):
				levels_ep = maxi(0, levels_ep - 1)
				_refresh_levels_overlay()
				return
			if Rect2(W - 116, 160, 88, 46).has_point(pos):
				levels_ep += 1
				_refresh_levels_overlay()
				return
			var unlocked_until := int(level_progress.get("unlocked_until", CombatLevels.FIRST_PROCEDURAL))
			for idx in levels_cards.size():
				var col := idx % 2
				var row := idx / 2
				var rx := 28.0 + col * 336.0
				var ry := 228.0 + row * 172.0
				if Rect2(rx, ry, 326, 156).has_point(pos):
					var lvl_n := CombatLevels.FIRST_PROCEDURAL + levels_ep * CombatLevels.EPISODE + idx
					if lvl_n <= unlocked_until:
						# Consume the release so it cannot select a gem underneath.
						drag_moved = true
						_choose_level(lvl_n)
					return
			var lhw := (W - 72) * 0.5
			if Rect2(44 + lhw, H - 84, lhw, 52).has_point(pos):
				_open_levels(false)
				title_overlay.visible = true
				sfx.play_menu_music()
				return
			return
		if event_panel.visible:
			if pulleys.visible:
				pulleys.tap(pos)
				return
			for option in 2:
				if road_choices[event_panel][option].visible and road_choices[event_panel][option].get_global_rect().has_point(pos):
					_on_event_action(option)
					break
			return
		if camp_panel.visible:
			for option in 2:
				if road_choices[camp_panel][option].visible and road_choices[camp_panel][option].get_global_rect().has_point(pos):
					_on_camp_action(option)
					break
			return
		if node_preview_panel != null and node_preview_panel.visible:
			if preview_actions[0].get_global_rect().has_point(pos):
				_confirm_node_preview()
				return
			if preview_actions[1].get_global_rect().has_point(pos):
				_close_node_preview()
				return
			return
		if shop_panel.visible:
			var cat := Expedition.shop_catalog(int(exp_state.get("chapter", 1)))
			for idx in cat.size():
				if Rect2(40 + 24, BOARD_Y + 10 + 168 + idx * 88, W - 128, 76).has_point(pos):
					_on_shop_buy(cat[idx]["id"])
					return
			if Rect2(40 + 40, BOARD_Y + 10 + 498, W - 160, 56).has_point(pos):
				_on_shop_continue()
			return
		if map_overlay.visible:
			if Rect2(18 + W - 36 - 216, 16 + 16, 204, 62).has_point(pos):
				_open_hero_selector("expedition")
				return
			var avail := Expedition.available_node_indices(exp_state)
			for idx in map_node_centers.size():
				var ctr := map_node_centers[idx]
				if Rect2(ctr - Vector2(44, 44), Vector2(88, 96)).has_point(pos):
					if avail.has(idx):
						_open_node_preview(idx)
					return
			var mhw := (W - 64) * 0.5
			if Rect2(24, H - 74, mhw, 52).has_point(pos):
				if bool(exp_state.get("victory", false)) and exp_state.chapter < 5:
					var next_state := Expedition.next_tide(exp_state) if exp_state.chapter == 4 and int(exp_state.get("tide",1)) < 12 else Expedition.advance_chapter(exp_state.duplicate(true))
					if not Expedition.save_state(next_state):
						_show_tut_card(I18n.pick("Intentar guardar de nuevo", "Try saving again"), [I18n.pick("No se pudo guardar el nuevo capítulo. Tu partida anterior sigue disponible.", "The next chapter could not be saved. Your previous progress is still available.")], false)
						return
					exp_state = next_state
					_refresh_map()
					var intro := "intro_cap%d" % int(exp_state["chapter"])
					if not Expedition.has_seen_dialogue(exp_state, intro) and capture_path == "":
						Expedition.mark_dialogue_seen(exp_state, intro)
						Expedition.save_state(exp_state)
						_start_dialogue(intro)
				else:
					_confirm_new_expedition()
				return
			if Rect2(40 + mhw, H - 74, mhw, 52).has_point(pos):
				_open_map(false)
				title_overlay.visible = true
				sfx.play_menu_music()
				return
			return
		if cosme_panel.visible:
			var retry_rect := Rect2(48 + 140, BOARD_Y + 120 + 206, W - 96 - 280, 56)
			if retry_rect.has_point(pos):
				_retry_combat()
			return

		hold_active = true
		hold_timer = 0.45
		hold_pos = pos
		help_shown = false
		drag_moved = false
		if not busy and not celebrating:
			var c := _pos_to_cell(pos)
			if c.x >= 0 and not (traps.has(c) and traps[c]["kind"] == "telarana"):
				drag_from = c
				drag_start = pos
	elif event is InputEventMouseMotion:
		if hold_active and (event.position - hold_pos).length() > 16.0:
			hold_active = false
		if drag_from.x >= 0 and not help_shown and not busy and not celebrating:
			var delta_v: Vector2 = event.position - drag_start
			if delta_v.length() >= cell_px * 0.35:
				var dir := Vector2i(1 if delta_v.x > 0 else -1, 0) if absf(delta_v.x) > absf(delta_v.y) else Vector2i(0, 1 if delta_v.y > 0 else -1)
				var nb := drag_from + dir
				var from := drag_from
				drag_from = Vector2i(-1, -1)
				drag_moved = true
				hold_active = false
				if active_cells.has(nb) and gems.has(nb):
					if traps.has(nb) and traps[nb]["kind"] == "telarana":
						sfx.play_web()
						fx.shake(gems[nb], 3.0, 0.15)
						return
					if not _guide_allows_swap(from, nb):
						return
					_set_selected(Vector2i(-1, -1))
					_try_swap(from, nb)


func _handle_tap(pos: Vector2) -> void:
	if intro_active or (tut_card_panel != null and tut_card_panel.visible):
		return
	if title_overlay.visible or selector_overlay.visible or levelup_panel.visible or cosme_panel.visible or log_drawer.visible or cheats_panel.visible or map_overlay.visible or event_panel.visible or camp_panel.visible or shop_panel.visible or (node_preview_panel != null and node_preview_panel.visible) or (levels_overlay != null and levels_overlay.visible) or (level_result_panel != null and level_result_panel.visible) or (dialogue_panel != null and dialogue_panel.visible) or (quick_help_panel != null and quick_help_panel.visible):
		return
	if Rect2(W - 138, 18, 56, 56).has_point(pos):
		_open_quick_help(true)
		return
	if guide_overlay != null and guide_overlay.visible and guide_skip_btn != null:
		if Rect2(guide_skip_btn.position, guide_skip_btn.size).has_point(pos):
			_skip_tutorial()
			return
	if Rect2(14, ARENA_Y + 10, W - 28, LOG_RIBBON_HEIGHT).has_point(pos):
		log_drawer.visible = true
		return
	if busy or celebrating:
		return
	if Rect2(W - 84, 12, 70, 68).has_point(pos):
		_open_pause(true)
		return
	if not dying:
		for i in 4:
			if i == 2 and subclass_rune.is_empty():
				continue
			if i == 3 and ultimate_rune.is_empty():
				continue
			if Rect2(BOARD_X + i * 164.0, RUNES_Y, 152, 72).has_point(pos):
				if not _guide_allows_rune(i):
					return
				_activate_rune(i)
				return
	if pos.y >= ARENA_Y:
		for i in enemies.size():
			var e: Combatant = enemies[i]
			if e.hp > 0 and absf(pos.x - e.position.x) < 72.0 and pos.y >= e.position.y - 250.0 and pos.y <= e.position.y + 24.0:
				_select_target(i)
				return
	var tap_c := _pos_to_cell(pos)
	if tap_c.x >= 0:
		var c := tap_c
		if traps.has(c) and traps[c]["kind"] == "telarana":
			sfx.play_web()
			fx.shake(gems[c], 3.0, 0.15)
			return
		if specials.has(c) and selected.x < 0:
			var tgt := _current_guide_targets()
			var is_guide_swap: bool = tgt.size() >= 3 and str(tgt[0]) == "swap" and (c == tgt[1] or c == tgt[2])
			if not is_guide_swap:
				if not _guide_allows_special_tap(c):
					return
				_set_selected(Vector2i(-1, -1))
				_trigger_special(c)
				return
		if selected.x >= 0:
			if abs(c.x - selected.x) + abs(c.y - selected.y) == 1:
				var from := selected
				if not _guide_allows_swap(from, c):
					return
				_set_selected(Vector2i(-1, -1))
				_try_swap(from, c)
				return
			elif c == selected:
				_set_selected(Vector2i(-1, -1))
				return
		_set_selected(c)


func _apply_hero(new_id: String) -> void:
	health_history.clear()
	_clear_ember()
	prepared.clear()
	spent_this_wave.clear()
	counter_target = null
	combo_first = ""
	board_power_used = false
	shield_enabled = true
	hero_subclass = ""
	subclass_rune = {}
	hero_id = new_id
	var hd := Rules.get_hero(hero_id)
	hero.setup("res://assets/personajes/%s" % hero_id, {"reposo": true, "reposo_parpadeo": false, "ataque": false, "golpe": false, "victoria": false}, hero_h, false)
	hero.sprite.self_modulate = Color(0.86, 0.84, 0.82) if hero_id == "theobald" else Color.WHITE
	hero.sprite.animation_looped.connect(_on_hero_looped)
	portrait_rect.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
	if expedition_active or (map_overlay != null and map_overlay.visible):
		hp_max = int(hd["hp"]) + int(exp_state.get("bonus_max_hp", 0))
		if int(exp_state.get("hp", -1)) > 0:
			hp = mini(hp_max, int(exp_state["hp"]))
		else:
			hp = hp_max
		hero_subclass = Expedition.get_hero_subclass(exp_state, hero_id)
		subclass_rune = {}
		if hero_subclass != "":
			for sub in Rules.get_subclasses(hero_id):
				if str(sub["id"]) == hero_subclass:
					subclass_rune = sub["rune"]
					break
			if subclass_rune.is_empty():
				hero_subclass = ""
	else:
		hp_max = int(hd["hp"]) + (hero_level - 1) * 2
		hp = hp_max
	temp_hp = 0
	max_mana = hd["max_mana"]
	mana = mini(mana, max_mana)
	furia_left = 0
	reckless = false
	smite_ready = false
	_clear_mark()
	ultimate_rune = Rules.get_ultimate_rune(hero_id, hero_subclass) if hero_level >= 5 else {}
	if aura != null:
		aura.modulate.a = 0.0
	_refresh_header()
	fx.burst(hero.chest_point(), Color(1, 0.9, 0.5), 14, 180.0, 0.45)


func _select_target(idx: int) -> void:
	for i in enemies.size():
		enemies[i].set_targeted(i == idx and enemies[i].hp > 0)
	target = idx


# --- Runes --------------------------------------------------------------------------------------------------

const MARK_POWERS := ["espinas", "flecha_doble", "balsamo", "lluvia_flechas"]
const SMITE_POWERS := ["castigo", "luz_abrasadora", "aura_solar"]
const BOARD_POWERS := ["torbellino", "egida", "muro_arcano", "transmutar", "paso_ligero", "bola_fuego"]


func _mark_available() -> bool:
	return mark_left > 0 and is_instance_valid(marked_enemy) and marked_enemy.hp > 0


func _clear_mark() -> void:
	if is_instance_valid(marked_enemy):
		marked_enemy.set_mark_turns(0)
	marked_enemy = null
	mark_left = 0
	combo_first = ""
	for power_id in MARK_POWERS:
		prepared.erase(power_id)
	if is_instance_valid(fx):
		fx.clear_combat_cue("thorns_wait")


func _tick_mark() -> void:
	if mark_left <= 0:
		return
	if not _mark_available() or mark_left == 1:
		_clear_mark()
		_record_roll(I18n.pick("Presa terminó. Ya puedes marcar a un enemigo.", "Mark has ended. You can mark an enemy again."))
	else:
		mark_left -= 1
		marked_enemy.set_mark_turns(mark_left)
	_refresh_header()


func _power_block(power: Dictionary) -> Array:
	var id := str(power.id)
	if id == "presa" and _mark_available():
		return [I18n.pick("%d turnos" if mark_left != 1 else "%d turno", "%d turns" if mark_left != 1 else "%d turn") % mark_left,
			I18n.pick("Presa sigue activa sobre %s. Podrás volver a marcar cuando termine.", "Mark is still active on %s. You can mark again when it ends.") % _enemy_name(marked_enemy)]
	if id == "presa" and _alive_target() == null:
		return [I18n.pick("Sin objetivo", "No target"), I18n.pick("Elige un enemigo vivo antes de usar Presa.", "Choose a living enemy before using Mark.")]
	if id in MARK_POWERS and not _mark_available():
		return [I18n.pick("Falta Presa", "Needs Mark"), I18n.pick("Marca a un enemigo con Presa para activar este poder.", "Mark an enemy before using this power.")]
	if id in ["flecha_doble", "balsamo", "lluvia_flechas"] and not prepared.has("espinas"):
		return [I18n.pick("Falta Espinas", "Needs Thorns"), I18n.pick("Activa Espinas para preparar este poder. Úsalo antes de completar la segunda combinación.", "Activate Thorns before preparing this power. Use it before completing the second match.")]
	if id in SMITE_POWERS and not _counter_available():
		return [I18n.pick("Espera golpe", "Await a hit"), I18n.pick("Consigue Guardia con escudos. Cuando un enemigo consuma una carga al atacarte, podrás preparar la respuesta.", "Match shields to gain Guard. When an enemy spends a charge by attacking you, you can prepare your response.")]
	if id == "aullido" and hp >= hp_max:
		return [I18n.pick("Salud plena", "Full health"), I18n.pick("Ya tienes toda la salud. Podrás usar Aliento cuando te hieran.", "You are at full health. You can use Recover when you are hurt.")]
	if prepared.has(id) or (id == "bola_fuego" and is_instance_valid(ember_gem)) or (id == "furia" and furia_left > 0):
		var status := I18n.pick("Preparado", "Ready")
		if id == "espinas" and not combo_first.is_empty():
			status = I18n.pick("Otro tipo", "Match another")
		elif id == "furia":
			status = I18n.pick("%d golpes" if furia_left != 1 else "%d golpe", "%d hits" if furia_left != 1 else "%d hit") % furia_left
		return [status, I18n.pick("El poder ya está activo. Podrás volver a usarlo cuando termine.", "This power is already active. You can use it again when it ends.")]
	if id in BOARD_POWERS and board_power_used:
		return [I18n.pick("Haz jugada", "Make a move"), I18n.pick("Haz una jugada antes de volver a usar un poder de tablero.", "Make a move before using another board power.")]
	return []


func _draw_power_requirements() -> void:
	var all_powers: Array = Rules.get_hero(hero_id).runes + [subclass_rune, ultimate_rune]
	for slot in all_powers.size():
		rune_costs[slot].add_theme_font_size_override("font_size", 13)
		var power: Dictionary = all_powers[slot]
		if power.is_empty():
			continue
		var why := _power_block(power)
		if why.is_empty():
			continue
		var label := rune_costs[slot]
		label.text = why[0]
		var font_size := 13
		while font_size > 10 and sans.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > label.size.x - 3.0:
			font_size -= 1
		label.add_theme_font_size_override("font_size", font_size)
		var id := str(power.id)
		var is_active := (prepared.has(id) and (id != "balsamo" or prepared.has("espinas"))) or (id == "presa" and _mark_available()) or (id == "furia" and furia_left > 0) or (id == "bola_fuego" and is_instance_valid(ember_gem))
		var style: StyleBoxFlat = rune_panels[slot].get_theme_stylebox("panel")
		style.bg_color = Color(0.13, 0.24, 0.19) if is_active else Color(0.12, 0.10, 0.15)
		style.border_color = Color(0.55, 0.94, 0.63) if is_active else Color(0.39, 0.35, 0.47)
		style.set_border_width_all(4 if is_active else 2)
		rune_icons[slot].modulate = Color.WHITE if is_active else Color(0.48, 0.44, 0.53)
		rune_costs[slot].add_theme_color_override("font_color", Color(0.79, 1, 0.84) if is_active else Color(0.76, 0.72, 0.80))


func _activate_rune(slot: int, free := false) -> void:
	var tut_step_before := tutorial_step
	var r: Dictionary = ultimate_rune if slot == 3 else (subclass_rune if slot == 2 else Rules.get_hero(hero_id)["runes"][slot])
	if r.is_empty():
		return
	var rid: String = r["id"]
	var cost := 0 if free else _power_cost(r, slot)
	if r["type"] == "passive":
		_record_roll(r["desc"], "power")
		return
	if r["type"] == "reaction":
		shield_enabled = not shield_enabled
		_refresh_header()
		return
	if r["type"] == "toggle":
		reckless = not reckless
		sfx.play_cast()
		_refresh_header()
		if tutorial_active and tutorial_step == tut_step_before and _guide_expects_rune(slot):
			_advance_guide()
		return
	var why := _power_block(r)
	if not why.is_empty():
		_record_roll(why[1], "power")
		return
	if mana < cost:
		_record_roll(I18n.pick("Te faltan %d puntos de maná. Une gemas moradas para recuperarlos.", "You need %d more mana. Match purple gems to recover it.") % (cost - mana), "power")
		return
	if rid in BOARD_POWERS:
		_open_board_power(r, slot)
		return
	if slot == 3:
		spent_this_wave["ultimate"] = true

	if not free:
		_set_busy(true, I18n.pick("Lanzando %s…", "Casting %s…") % r["name"])
	mana -= cost
	_refresh_header()
	var icon := rune_icons[slot]
	var pop := create_tween()
	pop.tween_property(icon, "scale", Vector2.ONE * 1.4, 0.1).set_trans(Tween.TRANS_BACK)
	pop.tween_property(icon, "scale", Vector2.ONE, 0.2)
	sfx.play_cast()

	match rid:
		"furia":
			await _cast_furia_fx()
		"manos":
			var healed := mini(6, hp_max - hp)
			_heal_with(healed, str(r.name))
			_refresh_header()
			sfx.play_heal()
			fx.burst(hero.chest_point(), COLOURS["pocion"], 22, 240.0)
			fx.number("+%d" % healed, hero.head_point() + Vector2(0, -20), Color(0.45, 1.0, 0.5))
			_record_roll(I18n.pick("Hildur recupera %d puntos de salud.", "Hildur recovers %d health.") % healed, "heal power")
			await get_tree().create_timer(0.45).timeout
		"proyectil":
			var foe := _alive_target()
			if foe != null:
				hero.play("ataque")
				var total := 0
				var darts: Array[int] = []
				fx.combat_trace(hero.chest_point(), foe.chest_point(), Color.PLUM)
				for d in 3:
					var dmg := rng.randi_range(1, 3) + 1 + int(d == 0 and hero_level >= 7)
					total += dmg
					darts.append(dmg)
					fx.motes(hero.chest_point() + Vector2(30, -30), foe.chest_point(), Color(0.68, 0.45, 1.0), 6)
					await get_tree().create_timer(0.14).timeout
				foe.flash()
				foe.play("golpe")
				total = _river_damage(foe, total)
				foe.damage(total)
				sfx.play_hit(false)
				fx.number(str(total), foe.head_point(), Color(0.75, 0.6, 1.0))
				_record_roll(I18n.pick("Proyectil mágico: 3 dardos (%s) = %d daño", "Magic Missile: 3 bolts (%s) = %d dmg") % [str(darts), total], "hit power")
				if foe.hp == 0:
					await _defeat(foe)
		"presa":
			var foe := _alive_target()
			if foe != null:
				marked_enemy = foe
				mark_left = MARK_TURNS
				foe.set_mark_turns(mark_left)
				fx.burst(foe.chest_point(), Color(0.4, 0.9, 0.45), 18, 220.0)
				fx.combat_trace(hero.chest_point(), foe.chest_point(), Color(0.6, 0.96, 0.69))
				fx.combat_cue(I18n.pick("Presa marcada", "Prey marked"), foe.chest_point() + Vector2(0, 30), Color(0.6, 0.96, 0.69))
				_record_roll(I18n.pick("%s es tu presa durante tus próximas tres jugadas.", "%s is marked for your next three moves.") % _enemy_name(foe), "power")
				_refresh_header()
				await get_tree().create_timer(0.35).timeout
		"espinas", "tajo_salvaje", "luz_abrasadora", "flecha_doble", "balsamo", "resistir", "aura_solar", "lluvia_flechas":
			prepared[rid] = true
			if rid == "espinas":
				combo_first = ""
				thorns_extension_used = false
				mark_left = MARK_TURNS
				marked_enemy.set_mark_turns(mark_left)
				_record_roll(I18n.pick("Espinas ha renovado Presa. Vuelves a tener tres jugadas para combinar dos tipos de gema.", "Thorns renewed Mark. You have three moves again to match two gem types."), "power")
			else:
				_record_roll(str(r["desc"]), "power")
		"aullido":
			var recovered := mini(4, hp_max - hp)
			_heal_with(recovered, str(r.name))
			fx.combat_cue(I18n.pick("Aliento", "Recover"), hero.chest_point(), Color.PALE_GREEN)
			fx.number("+%d" % recovered, hero.head_point(), Color.PALE_GREEN)
			sfx.play_heal()
		"castigo":
			var aggressor := counter_target
			counter_target = null
			smite_ready = false
			var damage := rng.randi_range(1, 8) + 2 + int(hero_level >= 7)
			if prepared.erase("luz_abrasadora"):
				damage += 2
				fx.combat_cue(I18n.pick("Castigo con Luz", "Smite with Light"), aggressor.chest_point() + Vector2(0, 25), Color.WHEAT)
			var token := wave_token
			if prepared.erase("aura_solar"):
				for enemy in enemies.duplicate():
					if enemy != aggressor and enemy.hp > 0:
						fx.combat_trace(aggressor.chest_point(), enemy.chest_point(), Color.WHEAT)
						fx.combat_cue(I18n.pick("Aura solar", "Sun Aura"), enemy.chest_point() + Vector2(0, 25), Color.WHEAT)
						await _power_damage(enemy, maxi(1, damage / 2))
						if wave_token != token:
							return
			fx.combat_trace(hero.chest_point(), aggressor.chest_point(), Color.WHEAT)
			await _power_damage(aggressor, damage)
		"gran_bola_fuego":
			fx.combat_cue(I18n.pick("Bola Fuego", "Fireball"), Vector2(W * 0.5, ARENA_Y + 54), Color(1.0, 0.68, 0.3))
			hero.play("ataque")
			await get_tree().create_timer(0.25).timeout
			var total := 0
			for e in enemies:
				if e.hp > 0:
					var dmg := rng.randi_range(1, 6) + rng.randi_range(1, 6) + rng.randi_range(1, 6) + rng.randi_range(1, 6) + 2
					fx.combat_trace(hero.chest_point(), e.chest_point(), Color.ORANGE)
					fx.burst(e.chest_point(), Color(1.0, 0.35, 0.12), 24, 300.0)
					e.flash()
					e.play("golpe")
					dmg = _river_damage(e, dmg)
					total += dmg
					e.damage(dmg)
					fx.number(str(dmg), e.head_point(), Color(1.0, 0.5, 0.2))
			sfx.play_hit(true)
			_record_roll(I18n.pick("Bola de Fuego: 4d6+2 a todos (%d total).", "Fireball: 4d6+2 to all (%d total).") % total, "hit power")
			await get_tree().create_timer(0.35).timeout
			for e in enemies:
				if e.hp == 0 and e.modulate.a > 0.5:
					await _defeat(e)
	_refresh_header()
	if tutorial_active and tutorial_step == tut_step_before and _guide_expects_rune(slot):
		guide_idx += 1
	if not free:
		_set_busy(false)


func _cast_furia_fx() -> void:
	furia_left = 2
	fx.burst(rune_icons[0].get_global_rect().get_center(), Color(1, 0.35, 0.2), 22, 300.0, 0.55)
	fx.exclaim(I18n.pick("¡Furia!", "Rage!"), Vector2(W / 2, ARENA_Y + 110), [Color(1, 0.4, 0.25), Color(1, 0.75, 0.3), Color(1, 0.2, 0.15)])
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


# --- Match-3, Power-up Combos, Hints & Shuffle --------------------------------------------------------------

var thawed_gems := {}


func _matchable_gem(cell: Vector2i) -> bool:
	return gems.has(cell) and not thawed_gems.has(gems[cell])


func _frost_absorbs(cell: Vector2i) -> bool:
	if not gems.has(cell):
		return false
	var gem: Sprite2D = gems[cell]
	if thawed_gems.has(gem):
		return true
	if traps.get(cell, {}).get("kind") != "escarcha":
		return false
	thawed_gems[gem] = true
	_clear_cell_hazards(cell)
	fx.burst(_cell_centre(cell), Color(0.7, 0.9, 1.0), 9, 130)
	return true


func _active_match_kind(runs: Array) -> String:
	for line in runs:
		for cell in line.cells:
			if traps.get(cell, {}).get("kind") != "escarcha":
				return str(line.kind)
	return ""


func _find_matches() -> Array:
	var runs := []
	for r in 8:
		var c := 0
		while c < 8:
			if not _matchable_gem(Vector2i(c, r)):
				c += 1
				continue
			var k: String = gems[Vector2i(c, r)].get_meta("kind")
			var end := c + 1
			while end < 8 and _matchable_gem(Vector2i(end, r)) and gems[Vector2i(end, r)].get_meta("kind") == k:
				end += 1
			if end - c >= 3:
				var cells: Array[Vector2i] = []
				for x in range(c, end):
					cells.append(Vector2i(x, r))
				runs.append({"kind": k, "cells": cells, "dir": "h"})
			c = end
	for c in 8:
		var r := 0
		while r < 8:
			if not _matchable_gem(Vector2i(c, r)):
				r += 1
				continue
			var k: String = gems[Vector2i(c, r)].get_meta("kind")
			var end := r + 1
			while end < 8 and _matchable_gem(Vector2i(c, end)) and gems[Vector2i(c, end)].get_meta("kind") == k:
				end += 1
			if end - r >= 3:
				var cells: Array[Vector2i] = []
				for y in range(r, end):
					cells.append(Vector2i(c, y))
				runs.append({"kind": k, "cells": cells, "dir": "v"})
			r = end
	return runs


func _find_valid_move(preferred := "", target_cell := Vector2i(-1, -1)) -> Array[Vector2i]:
	var fallback: Array[Vector2i] = []
	for y in 8:
		for x in 8:
			var a := Vector2i(x, y)
			if not gems.has(a):
				continue
			if traps.has(a) and traps[a]["kind"] == "telarana":
				continue
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + dir
				if not gems.has(b):
					continue
				if traps.has(b) and traps[b]["kind"] == "telarana":
					continue
				if specials.get(a) == "destino" or specials.get(b) == "destino" or (specials.has(a) and specials.has(b)):
					return [a, b]
				var ka: String = gems[a].get_meta("kind")
				var kb: String = gems[b].get_meta("kind")
				if ka == kb:
					continue
				gems[a].set_meta("kind", kb)
				gems[b].set_meta("kind", ka)
				var found_runs := _find_matches()
				gems[a].set_meta("kind", ka)
				gems[b].set_meta("kind", kb)
				if not found_runs.is_empty():
					if target_cell.x >= 0:
						for line in found_runs:
							for cell in line.cells:
								var offset_to_mark: Vector2i = cell - target_cell
								if absi(offset_to_mark.x) + absi(offset_to_mark.y) <= 1:
									return [a, b]
						continue
					if preferred == "" or str(found_runs[0].kind) == preferred:
						return [a, b]
					if fallback.is_empty():
						fallback.assign([a, b])
	return fallback


func _pulse_hint(pair: Array[Vector2i]) -> void:
	for c in pair:
		if gems.has(c):
			var g: Sprite2D = gems[c]
			var b: float = g.get_meta("base")
			var tw := create_tween()
			tw.tween_property(g, "scale", Vector2.ONE * b * 1.24, 0.18).set_trans(Tween.TRANS_SINE)
			tw.tween_property(g, "scale", Vector2.ONE * b, 0.18).set_trans(Tween.TRANS_SINE)


func _shuffle_board() -> void:
	_set_busy(true, I18n.pick("Barajando tablero…", "Shuffling board…"))
	sfx.play_shuffle()
	fx.exclaim(I18n.pick("¡Tablero barajado!", "Board shuffled!"), Vector2(W / 2, BOARD_Y + CELL * 4), [Color(1, 0.88, 0.4), Color(0.65, 0.85, 1.0)])
	for r in 8:
		for c in 8:
			var p := Vector2i(c, r)
			if not gems.has(p) or specials.has(p) or traps.has(p) or bombs.has(p):
				continue
			var kind := _random_kind()
			var guard_loops := 0
			while guard_loops < 24 and (
				(gems.has(Vector2i(c - 1, r)) and gems.has(Vector2i(c - 2, r)) and gems[Vector2i(c - 1, r)].get_meta("kind") == kind and gems[Vector2i(c - 2, r)].get_meta("kind") == kind)
				or (gems.has(Vector2i(c, r - 1)) and gems.has(Vector2i(c, r - 2)) and gems[Vector2i(c, r - 1)].get_meta("kind") == kind and gems[Vector2i(c, r - 2)].get_meta("kind") == kind)
			):
				kind = _random_kind()
				guard_loops += 1
			gems[p].texture = gem_tex[kind]
			gems[p].set_meta("kind", kind)
	await get_tree().create_timer(0.45).timeout
	_relocate_river_marks()
	_set_busy(false)


func _try_swap(a: Vector2i, b: Vector2i) -> void:
	var tut_step_before := tutorial_step
	var token_before := wave_token
	_set_busy(true, I18n.pick("Resolviendo jugada…", "Resolving move…"))
	sfx.play_swap()
	var ga: Sprite2D = gems[a]
	var gb: Sprite2D = gems[b]
	ga.set_meta("busy", true)
	gb.set_meta("busy", true)
	var tw := create_tween()
	tw.tween_property(ga, "position", _cell_centre(b), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(gb, "position", _cell_centre(a), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	if wave_token != token_before or tutorial_step != tut_step_before or not gems.has(a) or not gems.has(b) or not is_instance_valid(ga) or not is_instance_valid(gb):
		return
	_swap_cell_data(a, b)

	# Combo of two adjacent power-ups!
	if specials.has(a) and specials.has(b):
		_break_power_sequence()
		ga.remove_meta("busy")
		gb.remove_meta("busy")
		await _fire_combo(a, b)
		if wave_token != token_before or tutorial_step != tut_step_before:
			return
		var post_runs := _find_matches()
		if not post_runs.is_empty():
			await _resolve_runs(post_runs, Vector2i(-1, -1))
		if wave_token != token_before or tutorial_step != tut_step_before:
			return
		await _after_player_turn()
		if wave_token != token_before:
			return
		if tutorial_active and tutorial_step == tut_step_before:
			guide_idx += 1
		_set_busy(false)
		return

	# Swapping a Dado del Destino with any neighbor clears all gems of that neighbor's kind.
	if specials.get(a) == "destino" or specials.get(b) == "destino":
		_break_power_sequence()
		var dcell := a if specials.get(a) == "destino" else b
		var ocell := b if dcell == a else a
		var target_kind: String = gems[ocell].get_meta("kind")
		ga.remove_meta("busy")
		gb.remove_meta("busy")
		await _fire_destino(dcell, target_kind)
		if wave_token != token_before or tutorial_step != tut_step_before:
			return
		var post_runs := _find_matches()
		if not post_runs.is_empty():
			await _resolve_runs(post_runs, Vector2i(-1, -1))
		if wave_token != token_before or tutorial_step != tut_step_before:
			return
		await _after_player_turn()
		if wave_token != token_before:
			return
		if tutorial_active and tutorial_step == tut_step_before:
			guide_idx += 1
		_set_busy(false)
		return

	var runs := _find_matches()
	if runs.is_empty():
		sfx.play_invalid()
		var back := create_tween()
		back.tween_property(ga, "position", _cell_centre(a), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		back.parallel().tween_property(gb, "position", _cell_centre(b), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await back.finished
		if wave_token != token_before or tutorial_step != tut_step_before:
			return
		_swap_cell_data(a, b)
		ga.remove_meta("busy")
		gb.remove_meta("busy")
		_set_busy(false)
		return
	ga.remove_meta("busy")
	gb.remove_meta("busy")
	await _signal_combo(runs)
	if wave_token != token_before:
		return
	await _resolve_runs(runs, b)
	if wave_token != token_before or tutorial_step != tut_step_before:
		return
	await _after_player_turn()
	if wave_token != token_before:
		return
	if tutorial_active and tutorial_step == tut_step_before:
		guide_idx += 1
	_set_busy(false)


func _swap_cell_data(a: Vector2i, b: Vector2i) -> void:
	var ga: Sprite2D = gems[a]
	gems[a] = gems[b]
	gems[b] = ga
	for dict in [specials, special_badges]:
		var va: Variant = dict.get(a)
		var vb: Variant = dict.get(b)
		dict.erase(a)
		dict.erase(b)
		if va != null:
			dict[b] = va
		if vb != null:
			dict[a] = vb
	for dict in [traps, bombs]:
		var ta: Variant = dict.get(a)
		var tb: Variant = dict.get(b)
		dict.erase(a)
		dict.erase(b)
		if ta != null:
			dict[b] = ta
			ta["node"].position = Vector2(board_ox, board_oy) + Vector2(b) * cell_px + Vector2(4, 4)
		if tb != null:
			dict[a] = tb
			tb["node"].position = Vector2(board_ox, board_oy) + Vector2(a) * cell_px + Vector2(4, 4)


var river_marks: Array[Dictionary] = []
var river_bread_used := false


func _clear_river_marks() -> void:
	for mark in river_marks:
		mark.label.queue_free()
	river_marks.clear()


func _place_river_mark(foe: Combatant, kind: String) -> void:
	for cell in _river_reachable_cells():
		if not gems.has(cell) or traps.has(cell) or bombs.has(cell) or specials.has(cell):
			continue
		if river_marks.any(func(mark):
			var distance: Vector2i = mark.cell - cell
			return absi(distance.x) + absi(distance.y) < 3
		):
			continue
		var countdown := 3
		var text := I18n.pick("Cesta", "Basket") if kind == "basket" else I18n.pick("Rueda %d", "Wheel %d") % countdown
		var badge := _label(self, text, _cell_centre(cell) + Vector2(-cell_px * 0.4, cell_px * 0.1), 16, Color.WHEAT, 3)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.z_index = 12
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load("res://assets/ui/river_%s.png" % kind)
		icon.position = Vector2(4, -25)
		icon.size = Vector2(26, 26)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(icon)
		river_marks.append({"cell": cell, "kind": kind, "owner": foe, "label": badge, "remaining": countdown})
		break


func _board_threats() -> Array:
	var threats := []
	for y in 8:
		for x in 8:
			var first := Vector2i(x, y)
			if not gems.has(first) or traps.get(first, {}).get("kind") == "telarana":
				continue
			for offset in [Vector2i.RIGHT, Vector2i.DOWN]:
				var second: Vector2i = first + offset
				if not gems.has(second) or traps.get(second, {}).get("kind") == "telarana":
					continue
				var first_kind: String = gems[first].get_meta("kind")
				var second_kind: String = gems[second].get_meta("kind")
				if first_kind == second_kind:
					continue
				gems[first].set_meta("kind", second_kind)
				gems[second].set_meta("kind", first_kind)
				var matches := _find_matches()
				gems[first].set_meta("kind", first_kind)
				gems[second].set_meta("kind", second_kind)
				for line in matches:
					if first in line.cells or second in line.cells:
						threats.append({"a":first, "b":second, "line":line})
	return threats


func _river_reachable_cells() -> Array[Vector2i]:
	var reachable := {}
	for threat in _board_threats():
		for matched in threat.line.cells:
			for direction in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				reachable[matched + direction] = true
	var cells: Array[Vector2i] = []
	for y in 8:
		for x in 8:
			var cell := Vector2i(x, y)
			if reachable.has(cell):
				cells.append(cell)
	return cells


func _start_river_marks() -> void:
	for foe in enemies:
		if foe.hp <= 0:
			continue
		if foe.intent == "basket":
			_place_river_mark(foe, "basket")
			_record_roll(I18n.pick("Combina gemas sobre la cesta o junto a ella para causar 6 puntos de daño al porteador.", "Match on or next to the basket to deal 6 damage to the porter."))
		elif foe.intent in ["gate", "mill"]:
			_place_river_mark(foe, "gate")
			_record_roll(I18n.pick("Combina gemas junto a la rueda en los próximos tres movimientos para que el rival no gane protección.", "Match beside the wheel within three moves to prevent the enemy gaining protection."))


func _show_river_intro(token: int) -> void:
	if token != wave_token or capture_path != "" or not expedition_active:
		return
	if is_instance_valid(dialogue_panel) and dialogue_panel.visible:
		return
	var current := str(Expedition.current_node(exp_state).get("id", ""))
	if current not in ["c3_dock", "c3_lock"]:
		return
	var key := "river_lesson_" + current
	if Expedition.has_seen_dialogue(exp_state, key):
		return
	Expedition.mark_dialogue_seen(exp_state, key)
	Expedition.save_state(exp_state)
	if current == "c3_dock":
		_show_tut_card(I18n.pick("Una cesta a la deriva", "A drifting basket"), [
			I18n.pick("La cesta marca una casilla del tablero. Combina gemas en esa casilla o en una que comparta un lado con ella. La corriente golpeará al porteador y le causará 6 puntos de daño antes de descontar su protección.", "The basket marks a square. Match gems on that square or on one that shares an edge with it. The current hits the porter for 6 damage before protection."),
			I18n.pick("Puedes ganar derrotando al porteador de la forma habitual. Mantén pulsada la cesta para volver a leer su ayuda.", "You can also win by defeating the porter as usual. Press and hold the basket to read its help again."),
		])
	else:
		_show_tut_card(I18n.pick("La rueda de la compuerta", "The lock wheel"), [
			I18n.pick("Cada jugada válida reduce el contador de la rueda en uno. Combina gemas sobre ella o junto a ella antes de que se agote el plazo.", "Each valid move lowers the wheel counter by one. Match gems on it or beside it before time runs out."),
			I18n.pick("Si la rueda sigue girando, el guardián absorberá los próximos %d puntos de daño. También puedes centrar tus ataques en derrotarlo antes.", "If the wheel keeps turning, the keeper will absorb the next %d damage. You can also focus your attacks on defeating it first.") % _gate_guard(),
		])


func _river_claims(cell: Vector2i) -> bool:
	return river_marks.any(func(mark): return mark.cell == cell)


func _relocate_river_marks() -> void:
	if river_marks.is_empty():
		return
	var reachable := _river_reachable_cells()
	for mark in river_marks.duplicate():
		if reachable.has(mark.cell) and not traps.has(mark.cell) and not bombs.has(mark.cell):
			continue
		var owner: Combatant = mark.owner
		mark.label.queue_free()
		river_marks.erase(mark)
		if owner.hp <= 0:
			continue
		var old_count: int = mark.remaining
		var previous_size := river_marks.size()
		_place_river_mark(owner, str(mark.kind))
		if river_marks.size() > previous_size:
			var replacement: Dictionary = river_marks.back()
			replacement.remaining = old_count
			if replacement.kind == "gate":
				replacement.label.text = I18n.pick("Rueda %d", "Wheel %d") % old_count


func _enemy_name(foe: Combatant) -> String:
	return str(Rules.get_enemy(str(foe.get_meta("enemy_id", "goblin"))).name)


func _mill_chapter() -> bool:
	return expedition_active and int(exp_state.get("chapter", 1)) == 3


func _gate_guard() -> int:
	return 12 if _mill_chapter() else 6


func _river_feedback(kind: String, cell: Vector2i, foe: Combatant) -> void:
	var basket := kind == "basket"
	var stops := kind == "stop"
	var tint := Color(0.58, 0.91, 1.0) if basket else (Color(0.63, 1.0, 0.71) if stops else Color.WHEAT)
	var source := _cell_centre(cell)
	fx.burst(source, tint, 9, 150)
	fx.combat_trace(source, foe.chest_point(), tint)
	var text := I18n.pick("Cesta", "Basket") if basket else (I18n.pick("Compuerta detenida", "Gate stopped") if stops else I18n.pick("Rueda: +%d de protección", "Wheel: +%d protection") % _gate_guard())
	fx.combat_cue(text, foe.chest_point() + Vector2(0, 34), tint)
	var recipient := _enemy_name(foe)
	if basket:
		var net := maxi(0, 6 - int(foe.get_meta("river_guard", 0)))
		_record_roll(I18n.pick("La cesta golpea a %s y le quita %d puntos de vida.", "The basket hits %s and takes off %d health.") % [recipient, net], "hit")
	elif stops:
		_record_roll(I18n.pick("Has parado la compuerta. %s no recibe protección de la rueda.", "You stopped the gate. %s gets no protection from the wheel.") % recipient)
	else:
		_record_roll(I18n.pick("La rueda protege a %s. Absorberá hasta %d puntos de daño. La rueda no te hace daño.", "The wheel protects %s. It will absorb up to %d damage. The wheel does not hurt you.") % [recipient, _gate_guard()])


func _river_contact(cleared: Dictionary) -> void:
	var token := wave_token
	for kind in ["gate", "basket"]:
		for mark in river_marks.duplicate():
			var foe: Combatant = mark.owner
			if mark.kind != kind or foe.hp <= 0:
				continue
			var cell: Vector2i = mark.cell
			var touched := cleared.has(cell)
			for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				touched = touched or cleared.has(cell + offset)
			if not touched:
				continue
			mark.label.queue_free()
			river_marks.erase(mark)
			sfx.play_river_fx("basket" if kind == "basket" else "stop")
			_river_feedback("basket" if kind == "basket" else "stop", cell, foe)
			if kind == "basket":
				if expedition_active and not river_bread_used and bool(exp_state.get("river_bread", false)):
					river_bread_used = true
					_heal_with(2, I18n.t("hp_bread"))
					_refresh_header()
				await _power_damage(foe, 6)
			if token != wave_token:
				return


func _river_special_contact(cells: Array[Vector2i]) -> bool:
	if river_marks.is_empty():
		return true
	var token := wave_token
	var cleared := {}
	for cell in cells:
		cleared[cell] = true
	await _river_contact(cleared)
	return token == wave_token and enemies.any(func(foe): return foe.hp > 0)


func _tick_river_marks() -> void:
	for mark in river_marks.duplicate():
		var foe: Combatant = mark.owner
		if foe.hp > 0 and mark.kind == "gate":
			mark.remaining -= 1
			mark.label.text = I18n.pick("Rueda %d", "Wheel %d") % mark.remaining
		if foe.hp <= 0 or mark.remaining == 0:
			mark.label.queue_free()
			river_marks.erase(mark)
			if foe.hp > 0:
				foe.set_river_protection(_gate_guard())
				sfx.play_river_fx("guard")
				_river_feedback("guard", mark.cell, foe)
	for foe in enemies:
		if foe.hp > 0 and foe.intent == "mill" and not bool(foe.get_meta("river_phase", false)) and foe.hp * 2 <= foe.hp_max:
			foe.set_meta("river_phase", true)
			sfx.play_river_fx("reverse")
			_clear_river_marks()
			_place_river_mark(foe, "gate")
			_place_river_mark(foe, "basket")
			if _mill_chapter():
				foe.set_meta("dmg_bonus", int(foe.get_meta("dmg_bonus")) + 2)
				fx.combat_cue(I18n.pick("El autómata golpea con más fuerza", "The automaton hits harder"), foe.chest_point(), Color.ORANGE)
				_record_roll(I18n.pick("La rueda cambia de sentido. Los golpes del autómata ganan dos puntos de daño.", "The wheel reverses. The automaton gains two damage per hit."))
			else:
				_record_roll(I18n.pick("La rueda ha cambiado de sentido.", "The wheel has changed direction."))


func _river_damage(foe: Combatant, damage: int) -> int:
	var absorbed := mini(damage, int(foe.get_meta("river_guard", 0)))
	if absorbed > 0:
		foe.set_river_protection(int(foe.get_meta("river_guard")) - absorbed)
		if int(foe.get_meta("river_guard")) == 0:
			sfx.play_river_fx("break")
		_record_roll(I18n.pick("La protección ha absorbido %d puntos de daño.", "Protection absorbed %d damage.") % absorbed)
	return damage - absorbed


func _initiative_step() -> float:
	var step := float(current_level_def.get("init_step", 0.34)) if level_mode else 0.38
	if expedition_active:
		var ch_s := int(exp_state.get("chapter", 1))
		var nd_t := str(Expedition.current_node(exp_state).get("type", "combate"))
		if ch_s == 3:
			step = 0.46 if nd_t in ["elite", "jefe"] else 0.39
		elif ch_s >= 2:
			step = 0.37 if nd_t in ["elite", "jefe"] else 0.33
		else:
			step = 0.32 if nd_t in ["elite", "jefe"] else 0.28
	return step


func _after_player_turn() -> void:
	# A winning move can finish the stage before end-of-turn hazards and saves.
	if level_result_panel.visible:
		return
	journal_move += 1
	thawed_gems.clear()
	_tick_mark()
	_tick_river_marks()
	board_power_used = false
	if quiet_mode:
		var step := _initiative_step()
		for e in enemies:
			if e.hp > 0:
				e.initiative += step
		await _tick_bombs()
		if dying and not auto_play:
			await _run_death_save()
	if level_mode:
		moves_left = maxi(0, moves_left - 1)
		_update_moves_badge()
		var any_alive := false
		for e in enemies:
			if e.hp > 0:
				any_alive = true
				break
		if moves_left <= 0 and any_alive and not dying and not celebrating:
			if level_mode and not river_practice:
				CombatLevels.record_defeat(level_progress, current_level_num)
			else:
				retry_losses += 1
			sfx.haptics.play("defeat")
			sfx.play_defeat()
			_record_roll(I18n.pick("¡Sin movimientos en el nivel %d!", "Out of moves on stage %d!") % current_level_num)
			_show_cosme_retry()


func _clear_cell_hazards(c: Vector2i) -> void:
	if traps.has(c):
		var t: Dictionary = traps[c]
		if t["kind"] == "escarcha":
			sfx.play_ice()
		if is_instance_valid(t["node"]):
			t["node"].queue_free()
		traps.erase(c)
	if bombs.has(c):
		var b: Dictionary = bombs[c]
		if is_instance_valid(b["node"]):
			b["node"].queue_free()
		bombs.erase(c)
		fx.number(I18n.pick("¡Desactivada!", "Defused!"), _cell_centre(c), Color(0.45, 1.0, 0.55))


func _attach_special_badge(c: Vector2i, stype: String) -> void:
	last_special_cell = c
	if special_badges.has(c) and is_instance_valid(special_badges[c]):
		special_badges[c].queue_free()
	var g: Sprite2D = gems[c]
	var tex_path := "res://assets/ui/potenciador_%s.png" % stype
	var tex: Texture2D = load(tex_path)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.z_index = 4
	var base_sc := (float(g.texture.get_width()) / maxf(1.0, float(tex.get_width()))) * 0.88
	spr.scale = Vector2.ONE * base_sc
	g.add_child(spr)
	var tw := spr.create_tween().set_loops()
	tw.tween_property(spr, "scale", Vector2.ONE * (base_sc * 1.09), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(spr, "scale", Vector2.ONE * base_sc, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	special_badges[c] = spr


func _clear_ember() -> void:
	if is_instance_valid(ember_gem):
		var badge := ember_gem.get_node_or_null("EmberBadge") as Node2D
		if is_instance_valid(badge):
			badge.hide()
			badge.queue_free()
	ember_gem = null


func _mark_ember(cell: Vector2i) -> void:
	_clear_ember()
	ember_gem = gems[cell]
	var badge := Node2D.new()
	badge.name = "EmberBadge"
	badge.scale = Vector2.ONE / maxf(float(ember_gem.get_meta("base", 1.0)), 0.001)
	badge.z_index = 6
	ember_gem.add_child(badge)
	var inset := cell_px * 0.43
	var border := _panel(badge, Vector2(-inset, -inset), Vector2.ONE * inset * 2.0, Color(0.23, 0.07, 0.03, 0.17), Color(1.0, 0.57, 0.22), 12, 4)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := _panel(badge, Vector2(-inset, inset - 21), Vector2(inset * 2.0, 22), Color(0.25, 0.08, 0.04, 0.98), Color(1.0, 0.69, 0.32), 7, 2)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := _label(caption, I18n.pick("Ascua", "Ember"), Vector2.ZERO, 15, Color(1.0, 0.89, 0.64), 3)
	title.size = caption.size
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_record_roll(I18n.pick("Esta gema lleva Ascua. Combínala para alcanzar a todos los enemigos.", "This gem carries Ember. Match it to hit every enemy."))


func _detonate_ember(cells: Array) -> bool:
	if not is_instance_valid(ember_gem):
		return true
	for cell in cells:
		if gems.get(cell) != ember_gem or traps.get(cell, {}).get("kind") == "escarcha" or thawed_gems.has(ember_gem):
			continue
		var token := wave_token
		var source := _cell_centre(cell)
		_clear_ember()
		var orange := Color(1.0, 0.64, 0.26)
		_refresh_header()
		sfx.play_cast()
		fx.burst(source, orange, 20, 220.0)
		fx.combat_cue(I18n.pick("Ascua estalla", "Ember bursts"), source + Vector2(0, -63 if cell.y > 0 else 41), orange, "ember_cast")
		_record_roll(I18n.pick("Ascua estalla y golpea a todos los enemigos vivos.", "Ember bursts and hits every living enemy."), "hit power")
		for foe in enemies:
			if foe.hp > 0:
				fx.combat_trace(source, foe.chest_point(), orange)
		await get_tree().create_timer(0.17).timeout
		if token != wave_token:
			return false
		for foe in enemies.duplicate():
			if foe.hp > 0:
				fx.burst(foe.chest_point(), orange, 12, 170.0)
				await _power_damage(foe, rng.randi_range(3, 8))
				if token != wave_token:
					return false
		await get_tree().create_timer(0.48).timeout
		return token == wave_token and enemies.any(func(foe): return foe.hp > 0)
	return true


func _resolve_runs(runs: Array, focus: Vector2i) -> void:
	var token_before := wave_token
	var tut_step_before := tutorial_step
	var cascade := 0
	while not runs.is_empty() and cascade < 25:
		cascade += 1
		sfx.play_match(cascade)
		if cascade == 2:
			fx.exclaim(I18n.pick("¡Impulso!", "Momentum!"), Vector2(W / 2, BOARD_Y + CELL * 3.5), [Color(1, 0.88, 0.35), Color(0.95, 0.55, 0.25)])

		var cleared := {}
		var thawed: Dictionary = {}
		var spawn_specials := {}
		var h_cells := {}
		var v_cells := {}
		var effect_cells: Array[Vector2i] = []
		var effect_kind := ""
		for r in runs:
			var live_cells: Array[Vector2i] = []
			for c in r.cells:
				if thawed.has(c) or _frost_absorbs(c):
					thawed[c] = true
					continue
				live_cells.append(c)
				cleared[c] = r.kind
			if not live_cells.is_empty() and effect_kind.is_empty():
				effect_kind = str(r.kind)
				effect_cells = live_cells
			if live_cells.size() == r.cells.size():
				for c in live_cells:
					if r.dir == "h":
						h_cells[c] = r.kind
					else:
						v_cells[c] = r.kind
		if not thawed.is_empty():
			fx.combat_cue(I18n.pick("Hielo roto. La gema se queda.", "Ice breaks. The gem stays."), _cell_centre(thawed.keys()[0]) + Vector2(0, 40), Color(0.72, 0.92, 1.0))
			_record_roll(I18n.pick("La escarcha absorbe la combinación de las gemas cubiertas. Podrás activarlas en tu próxima jugada.", "Frost absorbs the match for the frozen gems. You can activate them on your next move."))
		var sources := _show_sources(cleared.keys(), effect_cells)
		var contact := cleared.duplicate()
		contact.merge(thawed)
		await _river_contact(contact)
		if token_before != wave_token or celebrating:
			sources.queue_free()
			return
		await _crack_shells(cleared)
		if token_before != wave_token:
			sources.queue_free()
			return
		if not await _detonate_ember(cleared.keys()):
			sources.queue_free()
			return
		for c in h_cells:
			if v_cells.has(c) and h_cells[c] == v_cells[c] and not specials.has(c):
				spawn_specials[c] = "estallido"
				break
		for r in runs:
			if r.cells.any(func(cell): return thawed.has(cell)):
				continue
			var sz: int = r["cells"].size()
			if sz >= 5:
				var at: Vector2i = focus if r["cells"].has(focus) else r["cells"][2]
				if not specials.has(at):
					spawn_specials[at] = "destino"
			elif sz == 4:
				var at: Vector2i = focus if r["cells"].has(focus) else r["cells"][1]
				if not specials.has(at) and not spawn_specials.has(at):
					spawn_specials[at] = "filo_h" if r["dir"] == "h" else "filo_v"

		var triggered_sprites: Array[Sprite2D] = []
		for c in cleared.keys():
			if str(traps.get(c, {}).get("kind", "")) != "coraza":
				_clear_cell_hazards(c)
			if specials.has(c):
				if gems.has(c):
					triggered_sprites.append(gems[c])
				continue
			if spawn_specials.has(c):
				continue
			var g: Sprite2D = gems[c]
			var k: String = cleared[c]
			fx.burst(g.position, COLOURS[k], 7, 210.0, 0.35)
			var tw := create_tween()
			tw.tween_property(g, "self_modulate", Color(4, 4, 4), 0.05)
			tw.tween_property(g, "scale", Vector2.ZERO, 0.12)
			tw.tween_callback(g.queue_free)
			gems.erase(c)

		for c in spawn_specials:
			if gems.has(c):
				sfx.play_powerup()
				var fg: Sprite2D = gems[c]
				var mat := ShaderMaterial.new()
				mat.shader = POWER
				fg.material = mat
				var base_s: float = fg.get_meta("base")
				var pop := create_tween()
				pop.tween_property(fg, "scale", Vector2.ONE * base_s * 1.45, 0.1).set_trans(Tween.TRANS_BACK)
				pop.tween_property(fg, "scale", Vector2.ONE * base_s * 1.08, 0.2)
				specials[c] = spawn_specials[c]
				_attach_special_badge(c, spawn_specials[c])

		await get_tree().create_timer(0.16).timeout
		if wave_token != token_before or tutorial_step != tut_step_before:
			sources.queue_free()
			return
		_collapse_and_refill()

		if not effect_cells.is_empty():
			var extra_gems: int = maxi(0, cleared.size() - 3)
			await _resolve(effect_kind, _cell_centre(effect_cells[effect_cells.size() / 2]), extra_gems, cascade >= 2, false)
		sources.queue_free()
		if wave_token != token_before or tutorial_step != tut_step_before:
			return

		for sg in triggered_sprites:
			if not is_instance_valid(sg):
				continue
			for sc in specials.keys():
				if gems.get(sc) == sg:
					await _fire_special_cell(sc)
					if wave_token != token_before or tutorial_step != tut_step_before:
						return
					break

		runs = _find_matches()
		focus = Vector2i(-1, -1)


func _collapse_and_refill() -> void:
	for x in 8:
		var active_ys: Array[int] = []
		for y in range(7, -1, -1):
			if active_cells.has(Vector2i(x, y)):
				active_ys.append(y)
		var write_idx := 0
		for y in active_ys:
			var src := Vector2i(x, y)
			if gems.has(src):
				var dst_y: int = active_ys[write_idx]
				if y != dst_y:
					var dst := Vector2i(x, dst_y)
					var g: Sprite2D = gems[src]
					gems.erase(src)
					gems[dst] = g
					if specials.has(src):
						specials[dst] = specials[src]
						specials.erase(src)
						if last_special_cell == src:
							last_special_cell = dst
					if special_badges.has(src):
						special_badges[dst] = special_badges[src]
						special_badges.erase(src)
					for dict in [traps, bombs]:
						if dict.has(src):
							dict[dst] = dict[src]
							dict.erase(src)
							dict[dst]["node"].position = Vector2(board_ox, board_oy) + Vector2(dst) * cell_px + Vector2(4, 4)
					var fall := create_tween()
					fall.tween_property(g, "position", _cell_centre(dst), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				write_idx += 1
		for i in range(write_idx, active_ys.size()):
			_new_gem(Vector2i(x, active_ys[i]), _random_kind(), true)


func _trigger_special(c: Vector2i) -> void:
	_break_power_sequence()
	var tut_step_before := tutorial_step
	var token_before := wave_token
	_set_busy(true, I18n.pick("Activando potenciador…", "Activating booster…"))
	await _fire_special_cell(c)
	if wave_token != token_before or tutorial_step != tut_step_before:
		return
	var runs := _find_matches()
	if not runs.is_empty():
		await _resolve_runs(runs, Vector2i(-1, -1))
	if wave_token != token_before or tutorial_step != tut_step_before:
		return
	await _after_player_turn()
	if wave_token != token_before:
		return
	if tutorial_active and tutorial_step == tut_step_before:
		guide_idx += 1
	_set_busy(false)


func _fire_combo(a: Vector2i, b: Vector2i) -> void:
	var ta: String = specials[a]
	var tb: String = specials[b]
	var kind: String = gems[b].get_meta("kind")
	specials.erase(a)
	specials.erase(b)
	special_badges.erase(a)
	special_badges.erase(b)
	var targets := {}
	if (ta == "estallido" and tb == "estallido"):
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var p := b + Vector2i(dx, dy)
				if active_cells.has(p) and gems.has(p):
					targets[p] = true
	elif ta == "estallido" or tb == "estallido":
		for d in range(-1, 2):
			for i in 8:
				var ph := Vector2i(i, b.y + d)
				if active_cells.has(ph) and gems.has(ph):
					targets[ph] = true
				var pv := Vector2i(b.x + d, i)
				if active_cells.has(pv) and gems.has(pv):
					targets[pv] = true
	else:
		for i in 8:
			var ph := Vector2i(i, b.y)
			if active_cells.has(ph) and gems.has(ph):
				targets[ph] = true
			var pv := Vector2i(b.x, i)
			if active_cells.has(pv) and gems.has(pv):
				targets[pv] = true
	var cells: Array[Vector2i] = []
	for k in targets.keys():
		cells.append(k)
	sfx.play_powerup(true)
	fx.exclaim(I18n.pick("¡Combo!", "Combo!"), Vector2(W / 2, BOARD_Y + CELL * 3.5), [Color(1, 0.9, 0.3), Color(1, 0.5, 0.25)])
	await _sweep_cells(cells, kind, _cell_centre(b))


func _fire_special_cell(c: Vector2i) -> void:
	if not specials.has(c) or not gems.has(c):
		return
	var stype: String = specials[c]
	var kind: String = gems[c].get_meta("kind")
	if stype == "destino":
		await _fire_destino(c, kind)
		return
	specials.erase(c)
	special_badges.erase(c)
	var targets: Array[Vector2i] = []
	if stype == "filo_h":
		for x in 8:
			var p := Vector2i(x, c.y)
			if active_cells.has(p) and gems.has(p):
				targets.append(p)
	elif stype == "filo_v":
		for y in 8:
			var p := Vector2i(c.x, y)
			if active_cells.has(p) and gems.has(p):
				targets.append(p)
	else:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var p := c + Vector2i(dx, dy)
				if active_cells.has(p) and gems.has(p):
					targets.append(p)
	sfx.play_powerup()
	fx.shake(self, 4.5, 0.2)
	await _sweep_cells(targets, kind, _cell_centre(c))


func _sweep_cells(targets: Array[Vector2i], kind: String, origin: Vector2) -> void:
	var sources := _show_sources(targets, targets.filter(func(at): return gems.has(at) and gems[at].get_meta("kind") == kind))
	if not await _river_special_contact(targets):
		sources.queue_free()
		return
	if not await _detonate_ember(targets):
		sources.queue_free()
		return
	var extra := 0
	var consumed := 0
	for p in targets:
		if _frost_absorbs(p):
			continue
		_clear_cell_hazards(p)
		if not gems.has(p):
			continue
		consumed += 1
		var g: Sprite2D = gems[p]
		var gk: String = g.get_meta("kind")
		if gk == kind:
			extra += 1
		fx.burst(_cell_centre(p), COLOURS[gk], 6, 200.0, 0.35)
		var tw := create_tween()
		tw.tween_property(g, "self_modulate", Color(4, 4, 4), 0.04)
		tw.tween_property(g, "scale", Vector2.ZERO, 0.1)
		tw.tween_callback(g.queue_free)
		gems.erase(p)
		specials.erase(p)
		special_badges.erase(p)
	await get_tree().create_timer(0.25).timeout
	_collapse_and_refill()
	if consumed > 0:
		await _resolve(kind, origin, extra, false, true)
	sources.queue_free()


func _fire_destino(c: Vector2i, kind: String) -> void:
	specials.erase(c)
	special_badges.erase(c)
	sfx.play_powerup(true)
	var targets: Array[Vector2i] = [c]
	for p in gems.keys():
		if p != c and gems[p].get_meta("kind") == kind:
			targets.append(p)
	var sources := _show_sources(targets, targets.filter(func(at): return gems.has(at) and gems[at].get_meta("kind") == kind))
	if not await _river_special_contact(targets):
		sources.queue_free()
		return
	if not await _detonate_ember(targets):
		sources.queue_free()
		return
	fx.exclaim(I18n.pick("¡Dado del Destino!", "Fate Die!"), Vector2(W / 2, BOARD_Y + CELL * 3.5), [Color(1, 0.9, 0.3), Color(1, 0.6, 0.2)])
	var consumed := 0
	for p in targets:
		if _frost_absorbs(p):
			continue
		_clear_cell_hazards(p)
		if gems.has(p):
			consumed += 1
			var g: Sprite2D = gems[p]
			fx.burst(_cell_centre(p), COLOURS[kind], 8, 220.0, 0.4)
			g.queue_free()
			gems.erase(p)
			specials.erase(p)
			special_badges.erase(p)
	await get_tree().create_timer(0.25).timeout
	_collapse_and_refill()
	if consumed > 0:
		await _resolve(kind, _cell_centre(c), consumed, false, true)
	sources.queue_free()


# --- Action Resolution --------------------------------------------------------------------------------------

func _gain_xp(amount: int) -> void:
	if level_mode and river_practice:
		return
	if level_mode:
		var res := CombatLevels.add_hero_xp(level_progress, hero_id, amount)
		xp = int(res["xp"])
		var target_lvl := int(res["target_level"])
		_refresh_header()
		if target_lvl > hero_level and pending_levelup == 0 and capture_path == "":
			pending_levelup = hero_level + 1
		return
	xp += amount
	if tutorial_active:
		if not bool(BoardShapes.tutorial_step(tutorial_step).get("permite_nivel", false)):
			xp = mini(xp, Rules.LEVEL_XP[2] - 10)
		elif hero_level == 1:
			xp = maxi(xp, Rules.LEVEL_XP[2])
	var new_lvl := Rules.level_for_xp(xp)
	_refresh_header()
	if new_lvl > hero_level and pending_levelup == 0 and capture_path == "":
		pending_levelup = hero_level + 1


# Retain the actual symbols until the roll ends, even after gravity refills the board.
func _show_sources(cells: Array, primary: Array) -> Node2D:
	var layer := Node2D.new()
	layer.name = "MatchSources"
	layer.z_index = 23
	add_child(layer)
	for c in cells:
		if not gems.has(c) or traps.get(c, {}).get("kind") == "escarcha" or thawed_gems.has(gems[c]):
			continue
		var main := primary.has(c)
		var tint := Color(1, 0.88, 0.39) if main else Color(0.6, 0.84, 1)
		var box := _panel(layer, _cell_centre(c) - Vector2.ONE * (cell_px - 6) * 0.5, Vector2.ONE * (cell_px - 6), Color(0.12, 0.09, 0.15, 0.98), tint, 12, 4 if main else 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style: StyleBoxFlat = box.get_theme_stylebox("panel")
		style.shadow_color = Color(tint, 0.85 if main else 0.45)
		style.shadow_size = 12 if main else 5
		var icon := Sprite2D.new()
		icon.texture = gems[c].texture
		icon.scale = Vector2.ONE * (cell_px - 18.0) / icon.texture.get_width()
		icon.position = box.size * 0.5
		box.add_child(icon)
		if main:
			var pulse := box.create_tween().set_loops()
			pulse.tween_property(box, "modulate", Color(1.45, 1.45, 1.45), 0.22)
			pulse.tween_property(box, "modulate", Color.WHITE, 0.3)
	return layer


func _show_chimes() -> void:
	chime_strip.visible = orbit_ward or not chimes.is_empty()
	for i in chime_icons.size():
		var icon := chime_icons[i]
		icon.visible = i < chimes.size()
		if icon.visible:
			icon.texture = load("res://assets/gemas/%s.png" % chimes[i])


func _ring_chime(kind: String) -> void:
	if chimes.is_empty() or not (expedition_active or level_mode):
		return
	if expedition_active and exp_state.chapter == 5:
		if kind not in chimes:
			return
		orbit_ward = kind == chimes.back()
		chimes.clear()
		var result := I18n.pick("Órbita limpia","Orbit cleared")
		if orbit_ward:
			mana = mini(max_mana,mana + 3)
			result = I18n.pick("Barrera activa","Ward active")
			chime_strip.get_child(0).text = result
		else:
			for c in traps.keys():
				if traps[c].kind in ["escarcha","telarana","podredumbre"] and not bombs.has(c):
					_clear_cell_hazards(c)
		_show_chimes()
		_refresh_header()
		_record_roll(result)
		fx.exclaim(result,Vector2(W/2,BOARD_Y+240),[Color.GOLD,Color.AQUA])
		return
	if kind != chimes.front():
		return
	chimes.pop_front()
	_show_chimes()
	if not chimes.is_empty():
		return
	if level_mode:
		moves_left += 2
		_update_moves_badge()
		var reward := I18n.pick("Reto · +2 movimientos","Goal · +2 moves")
		fx.exclaim(reward,Vector2(W/2,BOARD_Y+240),[Color.GOLD,Color.AQUA])
		_record_roll(reward)
		return
	for c in traps.keys():
		if traps[c].kind in ["escarcha","telarana"] and not bombs.has(c):
			_clear_cell_hazards(c)
	for foe in enemies:
		if foe.hp > 0:
			foe.initiative = 0.0
	mana = mini(max_mana,mana + 3)
	_refresh_header()
	sfx.play_cast()
	var msg := I18n.pick("¡Repique! +3 maná", "Chimes! +3 mana")
	fx.exclaim(msg, Vector2(W/2,BOARD_Y+240), [Color.GOLD,Color.AQUA])
	_record_roll(msg)


func _resolve(kind: String, from: Vector2, extra_gems := 0, impulse := false, forced_crit := false) -> void:
	_ring_chime(kind)
	if kind != "espada":
		fx.combat_trace(from, _destination(kind), COLOURS[kind])
	match kind:
		"espada":
			await _hero_attack(from, extra_gems, impulse, forced_crit)
			if extra_attack and _alive_target() != null:
				await _hero_attack(from, 0, false, false)
		"pocion":
			var res := Rules.resolve_heal(rng, hero_id, extra_gems, impulse, forced_crit)
			var heal: int = res["heal"]
			var arrive := func() -> void:
				if dying:
					_revive_hero(heal)
				else:
					_heal_with(heal, I18n.t("hp_potion"))
				_refresh_header()
				sfx.play_heal()
				fx.number("+%d" % heal, hero.head_point() + Vector2(0, -20), Color(0.45, 1.0, 0.5))
				fx.burst(hero.chest_point(), COLOURS["pocion"], 16, 160.0)
				_record_roll(res["formula"], "heal roll")
			fx.motes(from, hero.chest_point(), COLOURS["pocion"], 9, arrive)
			await get_tree().create_timer(0.65).timeout
		"escudo":
			var arrive := func() -> void:
				guard = min(3, guard + (2 if forced_crit else 1))
				if extra_gems > 0 or forced_crit:
					var bonus := extra_gems + (int(Rules.get_hero(hero_id)["hit_die"]) if forced_crit else 0)
					temp_hp += bonus
					_refresh_header()
				guard_bubble.visible = true
				guard_bubble.modulate.a = 0.0
				var tw := create_tween()
				tw.tween_property(guard_bubble, "modulate:a", 1.0, 0.15)
				sfx.play_shield()
				_record_roll(I18n.pick("Escudo: guardia (%d cargas)%s", "Shield: guard (%d charges)%s") % [guard, (I18n.pick(" · +%d PG temp.", " · +%d temp HP") % temp_hp) if temp_hp > 0 else ""], "guard")
			fx.motes(from, hero.chest_point(), COLOURS["escudo"], 9, arrive)
			await get_tree().create_timer(0.65).timeout
		"mana":
			var gain := 3 + extra_gems
			var arrive := func() -> void:
				mana = min(max_mana, mana + gain)
				_refresh_header()
				sfx.play_cast()
				_record_roll(I18n.pick("Maná: +%d (%d/%d)", "Mana: +%d (%d/%d)") % [gain, mana, max_mana], "power")
			fx.motes(from, Vector2(144 + mana * 22, 65), COLOURS["mana"], 9, arrive)
			await get_tree().create_timer(0.65).timeout
			if forced_crit:
				await _activate_rune(0, true)
		"oro":
			var gain := (rng.randi_range(2, 4) + mini(extra_gems, 2)) * (2 if forced_crit else 1) if expedition_active else (rng.randi_range(3, 9) + extra_gems) * (2 if forced_crit else 1)
			var arrive := func() -> void:
				gold += gain
				_refresh_header()
				_record_roll(I18n.pick("Oro: +%d monedas", "Gold: +%d coins") % gain)
			fx.motes(from, Vector2(495, 30), COLOURS["oro"], 9, arrive)
			await get_tree().create_timer(0.65).timeout
		"estrella":
			var gain := (15 + extra_gems * 5) * (2 if forced_crit else 1)
			var arrive := func() -> void:
				_gain_xp(gain)
				_record_roll(I18n.pick("Estrella: +%d PX", "Star: +%d XP") % gain, "xp")
			fx.motes(from, Vector2(60, 50), COLOURS["estrella"], 9, arrive)
			await get_tree().create_timer(0.65).timeout


func _alive_target() -> Combatant:
	for i in enemies.size():
		var e: Combatant = enemies[(target + i) % enemies.size()]
		if e.hp > 0:
			return e
	return null


func _hero_attack(from: Vector2, extra_gems := 0, impulse := false, forced_crit := false) -> void:
	var foe := _alive_target()
	if foe == null:
		return
	var ed := Rules.get_enemy(foe.get_meta("enemy_id", "goblin"))
	fx.combat_trace(from, foe.chest_point(), COLOURS["espada"])
	fx.motes(from, hero.chest_point() + Vector2(60, -40), COLOURS["espada"], 9)
	await get_tree().create_timer(0.32).timeout
	var opts := {
		"forced_crit": forced_crit,
		"advantage": impulse or reckless,
		"furia": furia_left > 0,
		"castigo": false,
		"presa": mark_left > 0 and foe == marked_enemy,
		"bonus_atk": bonus_atk - (1 if auto_play else 0),
		"bonus_dmg": bonus_dmg + int(hero_id == "ulf" and hero_level >= 7),
	}
	var res := Rules.resolve_hero_attack(rng, hero_id, int(foe.get_meta("ac", int(ed["ac"]))), extra_gems, opts)
	if not forced_crit:
		sfx.play_dice()
		dice.position = Vector2((hero.position.x + foe.position.x) * 0.5 - Die3D.SIZE * 0.5, ARENA_Y + (H - ARENA_Y) * 0.3)
		await dice.roll(res["d20"], Color(0.96, 0.78, 0.24), fx)
		dice.fade(0.9)
	_record_roll(res["formula"], "hit roll" if res.hit else "roll")

	hero.play("ataque")
	await hero.impact
	var at := foe.chest_point()
	if not res["hit"]:
		sfx.play_miss()
		fx.number(I18n.pick("pifia", "fumble") if res["fumble"] else I18n.pick("falla", "miss"), foe.head_point(), Color(0.85, 0.85, 0.88))
		var dodge := create_tween()
		dodge.tween_property(foe.sprite, "position:x", foe.sprite.position.x + 30, 0.1)
		dodge.tween_property(foe.sprite, "position:x", foe.sprite.position.x, 0.2)
		return

	var crit: bool = res["crit"]
	var dmg: int = _clamp_tutorial_lethal(foe, res["damage"])
	if furia_left > 0:
		furia_left -= 1
		if furia_left == 0 and aura != null:
			var off := create_tween()
			off.tween_property(aura, "modulate:a", 0.0, 0.4)
	_refresh_header()

	sfx.play_hit(crit)
	if crit:
		sfx.play_hero_crit()
	else:
		sfx.play_hero_attack()
	fx.hit_stop([hero.sprite, foe.sprite], 0.1 if crit else 0.06)
	fx.slash(at, Color(1, 0.45, 0.3) if furia_left > 0 else Color(1, 0.95, 0.75), crit)
	fx.burst(at, Color(1, 0.85, 0.5), 18 if crit else 12, 320.0)
	fx.shake(arena, 9.0 if crit else 4.0)
	foe.flash()
	foe.knockback(18)
	foe.play("golpe")
	if prepared.erase("tajo_salvaje"):
		for other in enemies:
			if other != foe and other.hp > 0:
				fx.combat_trace(foe.chest_point(), other.chest_point(), Color(1.0, 0.66, 0.42))
				fx.combat_cue(I18n.pick("Tajo salvaje", "Cleave"), other.chest_point() + Vector2(0, 25), Color.WHEAT)
				await _power_damage(other, maxi(1, dmg / 2))
				break
	dmg = _river_damage(foe, dmg)
	foe.damage(dmg)
	fx.number(str(dmg), foe.head_point(), Color(1, 0.86, 0.3) if crit else Color(1, 0.97, 0.9), crit, I18n.pick("¡Crítico!", "Critical!") if crit else "")
	if crit:
		fx.exclaim(I18n.pick("¡Crítico!", "Critical!"), Vector2(W / 2, ARENA_Y + 120), [Color(1, 0.85, 0.3), Color(1, 0.6, 0.2), Color(1, 1, 0.7)])
	if foe.hp == 0:
		if foe.get_meta("enemy_id", "") == "esqueleto" and not crit and not bool(foe.get_meta("revived", false)):
			foe.set_meta("revived", true)
			foe.hp = 6
			foe.damage(0)
			foe.play("golpe")
			sfx.play_skeleton_bones()
			fx.exclaim(I18n.pick("¡Reanimado!", "Reanimated!"), foe.head_point(), [Color(0.85, 0.9, 1.0), Color(0.55, 0.75, 0.95)])
			_record_roll(I18n.pick("¡El Esqueleto se reanima con 6 PG!", "The Skeleton revives with 6 HP!"))
		else:
			await _defeat(foe)


func _defeat(foe: Combatant) -> void:
	if foe == marked_enemy:
		_clear_mark()
		_refresh_header()
	if foe == counter_target:
		counter_target = null
		smite_ready = false
		prepared.erase("luz_abrasadora")
		prepared.erase("aura_solar")
		_refresh_header()
	var ed := Rules.get_enemy(foe.get_meta("enemy_id", "goblin"))
	var g_drop := int(ed["gold"])
	if expedition_active:
		g_drop = maxi(1, int(round(float(g_drop) * 0.45)))
	gold += g_drop
	_gain_xp(int(ed["xp"]))
	var last_alive := enemies.all(func(e: Combatant): return e.hp == 0)
	if last_alive and capture_path == "" and not fast_combat:
		var previous_scale := Engine.time_scale
		Engine.time_scale = 0.35
		await get_tree().create_timer(0.25, true, false, true).timeout
		Engine.time_scale = previous_scale
	foe.play("muerte")
	sfx.play_enemy_death(str(foe.get_meta("enemy_id", "goblin")))
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_property(foe, "modulate:a", 0.0, 0.35)
	if foe.has_meta("shadow"):
		var sh: Polygon2D = foe.get_meta("shadow")
		tw.parallel().tween_property(sh, "modulate:a", 0.0, 0.35)
	await tw.finished
	if enemies.all(func(e: Combatant): return e.hp == 0):
		await _victory()
	elif _alive_target() != null:
		_select_target(enemies.find(_alive_target()))


func _victory() -> void:
	if celebrating:
		return
	celebrating = true
	if level_mode:
		_clear_death_saves()
	retry_losses = 0
	_set_busy(true, I18n.pick("¡Victoria!", "Victory!"))
	if expedition_active:
		exp_state["hero_id"] = hero_id
		exp_state["level"] = hero_level
		exp_state["xp"] = xp
		exp_state["hp"] = hp
		exp_state["max_hp"] = hp_max
		Expedition.save_state(exp_state)
	sfx.haptics.play("victory")
	sfx.play_victory()
	sfx.play_hero_victory()
	_record_roll(I18n.pick("¡Victoria en la oleada %d!", "Victory on wave %d!") % wave)
	hero.play("victoria")
	fx.exclaim(I18n.pick("¡Victoria!", "Victory!"), Vector2(W / 2, ARENA_Y + 130), [Color(1, 0.85, 0.3), Color(0.45, 1.0, 0.5), Color(0.6, 0.8, 1.0)])
	fx.confetti(Rect2(0, ARENA_Y - 40, W, H - ARENA_Y), 90, COLOURS.values())
	await get_tree().create_timer(2.8).timeout
	if tutorial_active:
		if tutorial_step < BoardShapes.tutorial_steps().size():
			var next_step := tutorial_step + 1
			hero.play("reposo")
			celebrating = false
			_set_busy(false)
			_start_tutorial_step(next_step)
			return
		tutorial_active = false
		if guide_overlay != null:
			guide_overlay.visible = false
		exp_state["tutorial_passed"] = true
		exp_state["tutorial_done"] = true
		Expedition.save_state(exp_state)
		hero.play("reposo")
		celebrating = false
		_set_busy(false)
		_refresh_header()
		_open_map(true)
		if bool(exp_state.get("victory", false)) and capture_path == "":
			var vscene := Expedition.victory_scene(exp_state)
			if not Expedition.has_seen_dialogue(exp_state, vscene):
				Expedition.mark_dialogue_seen(exp_state, vscene)
				Expedition.save_state(exp_state)
				_start_dialogue(vscene, func():
					if vscene == "victoria_cap3":
						sfx.play_river_fx("flow")
					if vscene == "victoria_cap5" and not wave_hard:
						_show_tut_card(I18n.pick("¡Historia completada!", "Story complete!"), [I18n.pick("¿Te apetece otro desafío? Vuelve a jugar en Difícil: Puedes cambiar la dificultad desde el menú de pausa.", "Ready for another challenge? Play again on Hard: Change the difficulty in the pause menu.")], false)
				)
		return
	if level_mode and river_practice:
		hero.play("reposo")
		celebrating = false
		_set_busy(false)
		_show_level_result(0)
		return
	if level_mode:
		var clear_xp := CombatLevels.victory_xp_bonus(current_level_num)
		_gain_xp(clear_xp)
		_record_roll(I18n.pick("Bono de fase: +%d PX", "Stage clear bonus: +%d XP") % clear_xp, "xp")
		level_progress["gold"] = gold
		var stars := CombatLevels.calc_stars(moves_left, moves_max, hp, hp_max)
		CombatLevels.record_victory(level_progress, current_level_num, stars)
		hero.play("reposo")
		celebrating = false
		_set_busy(false)
		_refresh_header()
		_show_level_result(stars)
		return
	if expedition_active:
		if exp_wave_idx + 1 < exp_wave_total:
			exp_wave_idx += 1
			hero.play("reposo")
			celebrating = false
			_set_busy(false)
			fx.exclaim(I18n.pick("¡Oleada %d/%d!", "Wave %d/%d!") % [exp_wave_idx + 1, exp_wave_total], Vector2(W / 2, ARENA_Y + 120), [Color(1, 0.78, 0.3), Color(1, 0.45, 0.35)])
			_spawn_wave()
			_refresh_header()
			return
		var node := Expedition.current_node(exp_state)
		gold += 8 + int(node.get("bonus_gold", 0))
		if node.get("id", "") == "c3_sawmill":
			exp_state["river_bread"] = true
			_record_roll(I18n.pick("El Pan de viaje recupera hasta 2 puntos de vida con la primera cesta de cada oleada.", "Trail bread restores up to 2 health from the first basket of each wave."))
		exp_state.erase("ink")
		exp_state.erase("ambush")
		var relic_lbl := Expedition.apply_node_relic(exp_state, node)
		if relic_lbl != "":
			bonus_atk = int(exp_state.get("bonus_atk", bonus_atk))
			bonus_dmg = int(exp_state.get("bonus_damage", bonus_dmg))
			var hd_r := Rules.get_hero(hero_id)
			hp_max = int(hd_r["hp"]) + int(exp_state.get("bonus_max_hp", 0))
			hp = hp_max
			_record_roll(I18n.pick("Reliquia obtenida: %s", "Relic earned: %s") % relic_lbl)
		exp_state["hero_id"] = hero_id
		exp_state["hp"] = hp
		exp_state["max_hp"] = hp_max
		exp_state["gold"] = gold
		exp_state["xp"] = xp
		exp_state["level"] = hero_level
		Expedition.set_hero_subclass(exp_state, hero_id, hero_subclass)
		exp_state["bonus_atk"] = bonus_atk
		exp_state["bonus_ac"] = bonus_ac
		exp_state["extra_attack"] = extra_attack
		Expedition.complete_node(exp_state, int(exp_state.get("node_index", 0)))
		Expedition.save_state(exp_state)
		expedition_active = false
		hero.play("reposo")
		celebrating = false
		_set_busy(false)
		_refresh_header()
		_open_map(true)
		if bool(exp_state.get("victory", false)) and capture_path == "":
			var vscene := Expedition.victory_scene(exp_state)
			if not Expedition.has_seen_dialogue(exp_state, vscene):
				Expedition.mark_dialogue_seen(exp_state, vscene)
				Expedition.save_state(exp_state)
				_start_dialogue(vscene, func():
					if vscene == "victoria_cap3":
						sfx.play_river_fx("flow")
					if vscene == "victoria_cap5" and not wave_hard:
						_show_tut_card(I18n.pick("¡Historia completada!", "Story complete!"), [I18n.pick("¿Te apetece otro desafío? Vuelve a jugar en Difícil: Puedes cambiar la dificultad desde el menú de pausa.", "Ready for another challenge? Play again on Hard: Change the difficulty in the pause menu.")], false)
				)
		return
	wave += 1
	_spawn_wave()
	hero.play("reposo")
	celebrating = false
	_set_busy(false)


func _update_arena_bg() -> void:
	if not is_instance_valid(arena_bg):
		return
	var bg_key := "musgoviejo"
	if level_mode:
		bg_key = str(current_level_def.get("bg", "musgoviejo"))
	elif expedition_active:
		bg_key = str(Expedition.current_node(exp_state).get("bg", "musgoviejo"))
	elif _wave_roster(wave).has("rasca") or (not tutorial_active and wave % 3 == 0):
		bg_key = "mazmorra"
	reflection_surface = "water" if bg_key == "lock" else ("stone" if bg_key == "bastion" else "")
	if is_instance_valid(hero):
		hero.set_reflection_surface(reflection_surface)
	for foe in enemies:
		if is_instance_valid(foe):
			foe.set_reflection_surface(reflection_surface)
	var bg_path := "res://assets/fondos/arena_%s.png" % bg_key
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://assets/fondos/arena_musgoviejo.png"
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://assets/fondos/musgoviejo.png"
	if not ResourceLoader.exists(bg_path):
		return
	var tex: Texture2D = load(bg_path)
	var k := maxf(arena_clip_size.x / tex.get_width(), arena_clip_size.y / tex.get_height())
	arena_bg.texture = tex
	arena_bg.size = tex.get_size() * k
	arena_bg.position = Vector2((arena_clip_size.x - arena_bg.size.x) * 0.5, arena_clip_size.y - arena_bg.size.y)


func _spawn_wave() -> void:
	chimes.clear()
	orbit_ward = false
	chime_strip.get_child(0).text = I18n.pick("Repique","Chimes")
	if level_mode and not river_practice:
		chimes.assign(CombatLevels.contract(current_level_num))
		chime_strip.get_child(0).text = I18n.pick("Reto","Goal")
	elif expedition_active and int(exp_state.chapter) == 5:
		var pair := (int(exp_state.node_index) + exp_wave_idx) % 3
		chimes.assign([["escudo","mana"],["oro","espada"],["pocion","escudo"]][pair])
		chime_strip.get_child(0).text = I18n.pick("Órbita","Orbit")
	elif expedition_active and int(exp_state.chapter) == 4:
		var sequence := ["escudo","espada","oro","mana","pocion","estrella"]
		var tide := int(exp_state.get("tide",1))
		var note := (int(exp_state.node_index) + tide + exp_wave_idx) % sequence.size()
		chimes.assign([sequence[note],sequence[(note + 1 + (tide-1)/3) % sequence.size()]])
	_show_chimes()
	health_history.clear()
	thawed_gems.clear()
	_clear_river_marks()
	river_bread_used = false
	prepared.clear()
	spent_this_wave.clear()
	combo_first = ""
	counter_target = null
	smite_ready = false
	_clear_mark()
	furia_left = 0
	_clear_ember()
	board_power_used = false
	if hero_id == "theobald" and not tutorial_active:
		mana = maxi(2, mana)
	wave_token += 1
	wave_hard = hard_difficulty
	_update_arena_bg()
	var menu_open := (title_overlay != null and title_overlay.visible) or (levels_overlay != null and levels_overlay.visible) or (map_overlay != null and map_overlay.visible) or (selector_overlay != null and selector_overlay.visible)
	if not menu_open:
		var wr := _wave_roster(wave)
		var is_boss_wave := (str(current_level_def.get("tag", "")) == "jefe") if level_mode else (wr.has("rasca") or wr.has("caballero_cripta") or wr.has("morduk") or wr.has("bell") or wr.has("eclipse"))
		var river_arena := str(current_level_def.get("bg", "")) if level_mode else str(Expedition.current_node(exp_state).get("bg", "")) if expedition_active else ""
		if river_arena in ["river", "lock", "mill"] and not wr.has("caballero_cripta") and not (level_mode and current_level_num == 60):
			var mill_boss := wr.has("wheel") or (level_mode and current_level_num == 70)
			sfx.play_river_music(mill_boss)
		elif is_boss_wave:
			sfx.play_boss_music()
		else:
			sfx.play_normal_music()
	for c in traps.keys():
		_clear_cell_hazards(c)
	for c in bombs.keys():
		_clear_cell_hazards(c)
	journal.clear()
	roll_history.clear()
	journal_move = 1
	var fails_now := CombatLevels.get_level_fails(level_progress, current_level_num) if level_mode else retry_losses
	var hp_assist := CombatLevels.enemy_hp_scale_for_fails(fails_now)
	if level_mode and not current_level_def.is_empty():
		var target_shape := str(current_level_def.get("shape", "cuadro8"))
		var target_colors := int(current_level_def.get("colors", 6))
		_apply_board_shape(target_shape, target_colors)
		var l_enemies: Array = current_level_def.get("enemies", [])
		for i in enemies.size():
			if i < l_enemies.size():
				var ed_lvl: Dictionary = l_enemies[i]
				_configure_enemy(i, str(ed_lvl["id"]))
				enemies[i].visible = true
				if enemies[i].has_meta("shadow"):
					var sh_lvl: Polygon2D = enemies[i].get_meta("shadow")
					sh_lvl.visible = true
				enemies[i].hp_max = maxi(8, int(round(float(ed_lvl["hp"]) * hp_assist * (1.0 if wave_hard else 0.5))))
				enemies[i].hp = enemies[i].hp_max
				enemies[i].set_meta("ac", int(ed_lvl["ac"]))
				enemies[i].set_meta("atk", int(ed_lvl["atk"]))
				enemies[i].set_meta("dmg_sides", int(ed_lvl["dmg_sides"]))
				enemies[i].set_meta("dmg_bonus", int(ed_lvl["dmg_bonus"]))
				enemies[i].damage(0)
			else:
				enemies[i].hp = 0
				enemies[i].visible = false
				if enemies[i].has_meta("shadow"):
					var sh_off: Polygon2D = enemies[i].get_meta("shadow")
					sh_off.visible = false
		_layout_plates()
		_select_target(0)
		_refresh_header()
		for _f in int(current_level_def.get("init_frost", 0)):
			_apply_single_hazard("escarcha")
		for _w in int(current_level_def.get("init_webs", 0)):
			_apply_single_hazard("telarana")
		for _b in int(current_level_def.get("init_bombs", 0)):
			_place_bomb()
		if str(current_level_def.get("tag", "")) == "jefe":
			var boss_eid := str(enemies[0].get_meta("enemy_id", "rasca")) if not enemies.is_empty() else "rasca"
			var bname := str(Rules.get_enemy(boss_eid)["name"]).replace(" (Jefe)", "").replace(" (Boss)", "")
			fx.exclaim(I18n.pick("¡Jefe: %s!", "Boss: %s!") % bname, Vector2(W / 2, ARENA_Y + 120), [Color(1, 0.45, 0.25), Color(1, 0.85, 0.3)])
		if hp_assist < 0.999:
			_record_roll(I18n.pick("Ánimo de Cosme: Enemigos debilitados (-%d %% PG) tras tu último intento.", "Cosmo's Cheer: Enemies weakened (-%d%% HP) after your last try.") % int(round((1.0 - hp_assist) * 100.0)))
		_start_river_marks()
		return
	if not tutorial_active and force_forma == "":
		var target_shape := current_shape
		if expedition_active:
			var nd := Expedition.current_node(exp_state)
			target_shape = str(nd.get("forma", "cuadro8"))
		else:
			target_shape = BoardShapes.pick_wave_shape(wave, current_shape)
		if target_shape != current_shape or active_colors != 6 or (expedition_active and exp_wave_idx == 0):
			_apply_board_shape(target_shape, 6)
		else:
			_sanitize_initial_board()
	var roster := _wave_roster(wave)
	for i in enemies.size():
		_configure_enemy(i, roster[i % roster.size()])
		if tutorial_active and i < roster.size():
			enemies[i].visible = true
			if enemies[i].has_meta("shadow"):
				var sh_on: Polygon2D = enemies[i].get_meta("shadow")
				sh_on.visible = true
			var hp_cap := int(BoardShapes.tutorial_step(tutorial_step).get("hp_enemigo", 0))
			if hp_cap > 0:
				enemies[i].hp_max = hp_cap
				enemies[i].hp = hp_cap
				enemies[i].damage(0)
		elif (tutorial_active or expedition_active) and i >= roster.size():
			enemies[i].hp = 0
			enemies[i].visible = false
			if enemies[i].has_meta("shadow"):
				var sh: Polygon2D = enemies[i].get_meta("shadow")
				sh.visible = false
		else:
			enemies[i].visible = true
			if enemies[i].has_meta("shadow"):
				var sh: Polygon2D = enemies[i].get_meta("shadow")
				sh.visible = true
			if expedition_active:
				var ch_exp := int(exp_state.get("chapter", 1))
				var exp_node := Expedition.current_node(exp_state)
				var hp_m := 1.28 if ch_exp == 3 else (1.20 if ch_exp >= 2 else 1.05)
				if ch_exp >= 2:
					enemies[i].set_meta("atk", int(enemies[i].get_meta("atk", 4)) + (2 if ch_exp == 3 else 1))
					enemies[i].set_meta("dmg_bonus", int(enemies[i].get_meta("dmg_bonus", 1)) + (2 if ch_exp == 3 else 1))
				elif str(exp_node.get("type", "")) in ["elite", "jefe"]:
					enemies[i].set_meta("atk", int(enemies[i].get_meta("atk", 4)) + 1)
				if retry_losses >= 1:
					enemies[i].set_meta("atk", maxi(1, int(enemies[i].get_meta("atk", 4)) - (2 if retry_losses >= 3 else 1)))
				if retry_losses >= 2:
					enemies[i].set_meta("dmg_bonus", maxi(0, int(enemies[i].get_meta("dmg_bonus", 1)) - (2 if retry_losses >= 3 else 1)))
				enemies[i].hp_max = maxi(10, int(round(float(enemies[i].hp_max) * hp_m)))
				enemies[i].hp = enemies[i].hp_max
				enemies[i].damage(0)
			if not tutorial_active and not wave_hard:
				enemies[i].hp_max = maxi(1, int(round(enemies[i].hp_max * (0.72 if expedition_active and int(exp_state.get("chapter", 1)) >= 3 else 0.5))))
				enemies[i].hp = enemies[i].hp_max
				enemies[i].damage(0)
			if not tutorial_active and hp_assist < 0.999:
				enemies[i].hp_max = maxi(8, int(round(float(enemies[i].hp_max) * hp_assist)))
				enemies[i].hp = enemies[i].hp_max
				enemies[i].damage(0)
	if expedition_active and capture_path == "":
		var ch_h := int(exp_state.get("chapter", 1))
		var nd_h := Expedition.current_node(exp_state)
		if exp_state.get("ambush", false) and exp_wave_idx == 0:
			_apply_trap("escarcha")
		if ch_h == 2:
			_apply_single_hazard("podredumbre")
			if exp_wave_idx >= 1:
				_place_bomb()
		elif ch_h == 1 and str(nd_h.get("type", "")) in ["elite", "jefe"]:
			_apply_single_hazard("telarana" if exp_wave_idx == 0 else "escarcha")
	_layout_plates()
	_select_target(0)
	_refresh_header()
	if not tutorial_active and hp_assist < 0.999:
		_record_roll(I18n.pick("Ánimo de Cosme: Enemigos debilitados (-%d %% PG) tras tu último intento.", "Cosmo's Cheer: Enemies weakened (-%d%% HP) after your last try.") % int(round((1.0 - hp_assist) * 100.0)))
	_start_river_marks()
	_show_river_intro.call_deferred(wave_token)
	for boss_eid in ["rasca", "caballero_cripta", "morduk", "wheel", "bell", "eclipse", "queen"]:
		if roster.has(boss_eid):
			var bname := str(Rules.get_enemy(boss_eid)["name"]).replace(" (Jefe)", "").replace(" (Boss)", "")
			fx.exclaim(I18n.pick("¡Jefe: %s!", "Boss: %s!") % bname, Vector2(W / 2, ARENA_Y + 120), [Color(1, 0.45, 0.25), Color(1, 0.85, 0.3)])
			break
	if not roster.is_empty():
		sfx.play_enemy_taunt(roster[0])


# --- Enemy Actions, Traps, Bombs & Death Saves --------------------------------------------------------------

# Score actual legal swaps. Web a moving piece, freeze a stationary part of the line.
func _counterplay(e: Combatant) -> void:
	var beat := int(e.get_meta("beats", 0))
	e.set_meta("beats", beat + 1)
	var caster := str(e.get_meta("enemy_id"))
	var boss := caster in ["bell","queen","eclipse"]
	var fast: bool = boss and e.hp * 2 <= e.hp_max
	if beat % 2 and not fast:
		return
	if orbit_ward:
		e.set_meta("casts",int(e.get_meta("casts",0)) + 1)
		orbit_ward = false
		_show_chimes()
		var blocked := I18n.pick("Hechizo bloqueado","Spell blocked")
		_record_roll(blocked)
		fx.combat_cue(blocked,e.chest_point(),Color.AQUA)
		return
	var casts := int(e.get_meta("casts",0))
	e.set_meta("casts",casts + 1)
	var second := casts % 2 == 1 if caster != "bell" else (beat if fast else beat / 2) % 2 == 1
	var role := caster
	if caster == "queen":
		role = "bishop" if second else "rook"
	elif caster == "eclipse":
		role = "diver" if second else "oracle"
	if role == "rook" and _levy_sword(e,"espada","escudo"):
		return
	if role == "bishop" and _levy_sword(e,"mana"):
		return
	if role == "diver" and _levy_sword(e,"pocion"):
		return
	if caster == "bell" and fast and beat % 2 and _levy_sword(e):
		return
	if traps.size() >= 4:
		return
	var web: bool = role in ["scribe","bishop"] or (caster == "bell" and second)
	var kind := "podredumbre" if role == "oracle" else "telarana" if web else "escarcha"
	var targets := {}
	for threat in _board_threats():
		var line: Dictionary = threat.line
		var priority := 9 if line.kind == "espada" else 4
		if line.kind == "pocion" and hp * 2 <= hp_max:
			priority = 12
		if line.kind == "mana" and mana < 3:
			priority = 8
		for c in ([threat.a, threat.b] if web else line.cells):
			if not web and c in [threat.a, threat.b]:
				continue
			if traps.has(c) or bombs.has(c) or specials.has(c) or _river_claims(c):
				continue
			targets[c] = int(targets.get(c, 0)) + priority + 6 * (line.cells.size() - 3)
	var ranked := targets.keys()
	ranked.sort_custom(func(a,b): return targets[a] > targets[b])
	for cell in ranked:
		if web:
			traps[cell] = {"kind":kind}
			var safe := not _find_valid_move().is_empty()
			traps.erase(cell)
			if not safe:
				continue
		traps[cell] = _make_trap_entry(cell, kind)
		var point := _cell_centre(cell)
		fx.combat_trace(e.chest_point(), point, Color.AQUA)
		fx.burst(point, Color.AQUA, 12, 150)
		var spell := I18n.pick("Red de brea", "Tar web") if web else I18n.pick("Sal helada", "Frozen salt")
		if role == "oracle":
			spell = I18n.pick("Marea verde","Green tide")
		fx.combat_cue(spell, point, Color.AQUA)
		_record_roll("%s · %s · %d,%d" % [_enemy_name(e),spell,cell.x+1,cell.y+1])
		return


# Transform only gems that break a real match and leave a stable, playable board.
func _levy_sword(e: Combatant, source := "espada", target := "oro") -> bool:
	var checked := {}
	for threat in _board_threats():
		if threat.line.kind != source:
			continue
		for c in threat.line.cells:
			if checked.has(c) or _river_claims(c) or c in [threat.a,threat.b] or traps.has(c) or bombs.has(c) or specials.has(c):
				continue
			checked[c] = true
			_set_gem_kind(c,target)
			if not _find_matches().is_empty() or _find_valid_move().is_empty():
				_set_gem_kind(c,source)
				continue
			var point := _cell_centre(c)
			fx.combat_trace(e.chest_point(),point,Color.GOLD)
			fx.burst(point,Color.GOLD,16,160)
			fx.combat_cue(I18n.pick("Diezmo","Tithe"),point,Color.GOLD)
			_record_roll("%s · %s → %s" % [_enemy_name(e),I18n.t("gem_name_" + source),I18n.t("gem_name_" + target)])
			return true
	return false


func _enemy_act(e: Combatant) -> void:
	if e.intent == "spell":
		_counterplay(e)
	_set_busy(true, I18n.pick("Acción enemiga…", "Enemy action…"))
	var hd := Rules.get_hero(hero_id)
	var eid: String = e.get_meta("enemy_id", "goblin")
	var ed := Rules.get_enemy(eid)
	var is_boss_unit := eid in ["rasca", "caballero_cripta", "morduk"]
	if is_boss_unit and e.hp <= e.hp_max / 2 and not rasca_phase2:
		rasca_phase2 = true
		e.sprite.self_modulate = Color(1.35, 0.72, 0.68)
		var fury_msg := I18n.pick("¡Furia de %s!", "%s's Fury!") % str(ed["name"]).replace(" (Jefe)", "")
		fx.exclaim(fury_msg, e.head_point(), [Color(1, 0.35, 0.2), Color(1, 0.85, 0.3)])
		_record_roll(I18n.pick("¡%s entra en Fase 2 (+1 ataque y daño)!", "%s enters Phase 2 (+1 attack & damage)!") % str(ed["name"]))
	var e_atk := int(e.get_meta("atk", int(ed["atk"]))) + (1 if (is_boss_unit and rasca_phase2) else 0)
	var e_dmg_bonus := int(e.get_meta("dmg_bonus", int(ed["dmg_bonus"]))) + (1 if (is_boss_unit and rasca_phase2) else 0)
	var e_dmg_sides := int(e.get_meta("dmg_sides", int(ed["dmg_sides"])))
	var opts := {
		"damage_multiplier": 2 if wave_hard else 1,
		"advantage": reckless,
		"disadvantage": guard > 0,
		"resistance": prepared.has("resistir"),
		"arcane_shield_ready": hero_id == "theobald" and shield_enabled and mana >= Rules.SHIELD_COST,
	}
	var res := Rules.resolve_enemy_attack(rng, ed["name"], e_atk, e_dmg_sides, e_dmg_bonus, int(hd["ac"]) + bonus_ac, opts)
	if is_boss_unit and rasca_phase2:
		rasca_lair_counter += 1
		if rasca_lair_counter % 2 == 0:
			if eid == "morduk" and bombs.size() < 2:
				_place_bomb()
			elif eid == "caballero_cripta":
				_apply_trap("telarana")
			else:
				_apply_trap("escarcha")
	dice.position = Vector2((hero.position.x + e.position.x) * 0.5 - Die3D.SIZE * 0.5, ARENA_Y + (H - ARENA_Y) * 0.3)
	e.play("ataque")
	fx.combat_trace(e.chest_point(), hero.chest_point(), Color.SALMON)
	sfx.play_dice()
	sfx.play_enemy_attack(str(e.get_meta("enemy_id", "goblin")))
	var lunge := create_tween()
	lunge.tween_property(e.sprite, "position:x", e.sprite.position.x - 60, 0.18).set_ease(Tween.EASE_OUT)
	lunge.tween_property(e.sprite, "position:x", e.sprite.position.x, 0.3)
	await dice.roll(res["d20"], Color(0.9, 0.42, 0.36), fx)
	dice.fade(0.7)
	_record_roll(res["formula"], "guard roll" if res.shielded else ("hurt roll" if res.hit else "roll"))

	if guard > 0:
		guard -= 1
		if hero_id == "hildur":
			counter_target = e
			smite_ready = true
			if ultimate_rune.get("id") == "santuario" and not spent_this_wave.has("santuario"):
				spent_this_wave["santuario"] = true
				_heal_with(4 if hero_level >= 8 else 3, str(ultimate_rune.name))
				fx.combat_cue(I18n.pick("Santuario", "Sanctuary"), hero.chest_point() + Vector2(0, 26), Color(0.66, 1.0, 0.78))
			_refresh_header()
		if guard == 0:
			var tw := create_tween()
			tw.tween_property(guard_bubble, "modulate:a", 0.0, 0.2)
			tw.tween_callback(func(): guard_bubble.visible = false)

	if res["shielded"]:
		mana -= Rules.SHIELD_COST
		_health_note(I18n.t("hp_block", [ed.name, Rules.SHIELD_COST]))
		_refresh_header()
		sfx.play_shield()
		fx.burst(hero.chest_point(), Color(0.68, 0.45, 1.0), 22, 260.0)
		fx.number(I18n.pick("¡Escudo!", "Shield!"), hero.head_point(), Color(0.75, 0.55, 1.0))
	elif not res["hit"]:
		if hero_id == "hildur":
			hero.play("golpe")
			sfx.play_shield()
			fx.burst(hero.chest_point(), Color(0.85, 0.92, 1.0), 16, 220.0)
			fx.number(I18n.pick("¡Bloqueo!", "Blocked!"), hero.head_point(), Color(0.85, 0.92, 1.0))
		else:
			sfx.play_miss()
			fx.number(I18n.pick("falla", "miss"), hero.head_point(), Color(0.7, 0.85, 1.0))
	else:
		if prepared.erase("resistir"):
			fx.combat_cue(I18n.pick("Resistir redujo el daño", "Endure reduced damage"), hero.chest_point() + Vector2(0, 26), Color(0.72, 0.94, 1.0))
		_apply_hero_damage(int(res["damage"]), str(ed.name))

	if not dying:
		await _tick_bombs()
		if dying and not auto_play:
			await _run_death_save()
		if eid == "golem" and not traps.values().any(func(t): return t.kind == "coraza"):
			_apply_trap("coraza")
			_record_roll(I18n.pick("El gólem ha formado una coraza. Combina gemas junto a ella dos veces para romperla y herirlo.", "The golem formed a stone shell. Match beside it twice to break it and hurt the golem."))
		elif e.intent in ["escarcha", "telarana", "podredumbre"]:
			_apply_trap(e.intent)
			sfx.play_enemy_taunt(e.get_meta("enemy_id", "goblin"))
		elif e.intent == "bomba" and bombs.size() < 2:
			_place_bomb()
			sfx.play_enemy_taunt(e.get_meta("enemy_id", "goblin"))

	if _mill_chapter() and e.intent == "gate" and not dying:
		var strikes := int(e.get_meta("gate_attacks", 0)) + 1
		e.set_meta("gate_attacks", strikes)
		if strikes == 3 and not river_marks.any(func(m): return m.owner == e and m.kind == "gate"):
			var before := river_marks.size()
			_place_river_mark(e, "gate")
			if river_marks.size() > before:
				fx.combat_trace(e.chest_point(), _cell_centre(river_marks.back().cell), Color.WHEAT)
				_record_roll(I18n.pick("El guardián vuelve a mover la rueda. Tienes tres jugadas para pararla.", "The keeper restarts the wheel. You have three moves to stop it."))
	e.initiative = clampf(e.initiative - 1.0, 0.0, 0.49) if _mill_chapter() and quiet_mode else 0.0
	await get_tree().create_timer(0.45).timeout
	_set_busy(false)


func _apply_hero_damage(dmg: int, source := "") -> void:
	sfx.play_hurt()
	sfx.play_hero_hit()
	hero.play("golpe")
	if hero_id == "hildur":
		fx.burst(hero.chest_point(), Color(0.95, 0.9, 0.7), 12, 200.0)
	hero.flash(Color(2.2, 0.8, 0.8))
	fx.shake(arena, 5.0)
	var rem := dmg
	if temp_hp > 0:
		var absorbed := mini(temp_hp, rem)
		temp_hp -= absorbed
		rem -= absorbed
	if rem != dmg:
		_health_note(I18n.t("hp_absorb", [dmg - rem]))
	if rem > 0 and not source.is_empty():
		_health_note(I18n.t("hp_hit", [source, mini(rem, hp)]))
	hp = maxi(0, hp - rem)
	_refresh_header(true)
	if rem != dmg:
		fx.combat_cue(I18n.pick("La protección absorbe %d de daño", "Protection absorbs %d damage") % (dmg - rem), hero.chest_point(), Color.SKY_BLUE)
	fx.number("-%d" % rem, hero.head_point(), Color(1, 0.42, 0.38))
	if hp == 0:
		_enter_dying()


func _place_bomb() -> void:
	var candidates: Array[Vector2i] = []
	for c in gems.keys():
		if not traps.has(c) and not bombs.has(c) and not specials.has(c) and not _river_claims(c):
			candidates.append(c)
	if candidates.is_empty():
		return
	var pick: Vector2i = candidates[rng.randi() % candidates.size()]
	_place_bomb_at(pick, 3)


func _place_bomb_at(pick: Vector2i, turns := 3) -> void:
	if not gems.has(pick):
		return
	if bombs.has(pick):
		_clear_cell_hazards(pick)
	var p := _panel(hazards_layer, Vector2(board_ox, board_oy) + Vector2(pick) * cell_px + Vector2(4, 4), Vector2(cell_px - 8, cell_px - 8), Color(0.85, 0.22, 0.15, 0.38), Color(1.0, 0.55, 0.2, 0.95), 10, 3)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := _label(p, "B%d" % turns, Vector2(20, 16), 24, Color(1, 0.92, 0.55), 5)
	lbl.add_theme_font_override("font", serif)
	bombs[pick] = {"turns": turns, "node": p, "label": lbl}
	fx.burst(_cell_centre(pick), Color(1, 0.5, 0.2), 10, 180.0, 0.35)


func _set_gem_kind(c: Vector2i, kind: String) -> void:
	if not gems.has(c):
		return
	var g: Sprite2D = gems[c]
	g.texture = gem_tex[kind]
	g.set_meta("kind", kind)


func _setup_tutorial_bomb() -> void:
	# Deterministically prepare a 3-match defusal around (3,4) with a bomb on (2,4),
	# ensuring zero pre-existing matches on the board before the player swaps (3,3) -> (3,4).
	var target_k := "pocion"
	var swap_k := "escudo"
	var alt_a := "mana"
	var alt_b := "oro"
	var c_bomb := Vector2i(2, 4)
	var c_mid := Vector2i(3, 4)
	var c_right := Vector2i(4, 4)
	var c_top := Vector2i(3, 3)
	# Clear any hazards/specials on the 4 core cells so the swap is always valid.
	for cc: Vector2i in [c_bomb, c_mid, c_right, c_top]:
		_clear_cell_hazards(cc)
		if specials.has(cc):
			specials.erase(cc)
		if special_badges.has(cc):
			if is_instance_valid(special_badges[cc]):
				special_badges[cc].queue_free()
			special_badges.erase(cc)
	_set_gem_kind(c_bomb, target_k)
	_set_gem_kind(c_right, target_k)
	_set_gem_kind(c_top, target_k)
	_set_gem_kind(c_mid, swap_k)
	# Ensure immediate neighbors don't accidentally form a 3-in-a-row with the prepared gems.
	var guard_cells := {
		Vector2i(1, 4): alt_a,
		Vector2i(5, 4): alt_b,
		Vector2i(2, 3): alt_b,
		Vector2i(2, 5): alt_a,
		Vector2i(4, 3): alt_a,
		Vector2i(4, 5): alt_b,
		Vector2i(3, 2): alt_b,
		Vector2i(3, 5): alt_a,
	}
	for gc: Vector2i in guard_cells.keys():
		if gems.has(gc):
			var cur_k: String = gems[gc].get_meta("kind")
			if cur_k == target_k or cur_k == swap_k:
				_set_gem_kind(gc, guard_cells[gc])
	# If any accidental match still exists elsewhere, resolve its middle gem safely.
	for _it in 8:
		var pre := _find_matches()
		if pre.is_empty():
			break
		for r in pre:
			var r_cells: Array = r["cells"]
			for rc: Vector2i in r_cells:
				if rc != c_bomb and rc != c_mid and rc != c_right and rc != c_top:
					var rk: String = gems[rc].get_meta("kind")
					var next_k := alt_a if rk != alt_a else alt_b
					if next_k == target_k or next_k == swap_k:
						next_k = "estrella"
					_set_gem_kind(rc, next_k)
					break
	_place_bomb_at(c_bomb, 3)
	for e in enemies:
		if str(e.get_meta("enemy_id", "")) == "artificiero":
			e.initiative = 0.0
	sfx.play_enemy_taunt("artificiero")
	bomb_guide_from = c_top
	bomb_guide_to = c_mid


func _tick_bombs() -> void:
	for c in bombs.keys():
		if not bombs.has(c):
			continue
		var b: Dictionary = bombs[c]
		b["turns"] -= 1
		if b["turns"] <= 0:
			if is_instance_valid(b["node"]):
				b["node"].queue_free()
			bombs.erase(c)
			var res := Rules.resolve_bomb_damage(rng, 2 if wave_hard else 1)
			sfx.play_bomb()
			fx.burst(_cell_centre(c), Color(1, 0.45, 0.15), 24, 300.0, 0.55)
			_record_roll(res["formula"], "hurt roll")
			_apply_hero_damage(int(res["damage"]), I18n.t("hp_bomb"))
		else:
			b["label"].text = "B%d" % b["turns"]
	for c in traps.keys().duplicate():
		var t: Dictionary = traps[c]
		if str(t.get("kind", "")) != "podredumbre":
			continue
		t["turns"] = int(t.get("turns", 2)) - 1
		if int(t["turns"]) <= 0:
			_clear_cell_hazards(c)
			fx.burst(_cell_centre(c), Color(0.45, 1.0, 0.42), 18, 220.0, 0.4)
			_record_roll(I18n.pick("¡Maldición sin purificar! Sufres 3 de daño.", "Uncleansed curse! You take 3 damage."), "hurt")
			_apply_hero_damage(3, I18n.t("hp_curse"))
		elif t.has("label") and is_instance_valid(t["label"]):
			t["label"].text = str(int(t["turns"]))


func _make_trap_entry(pick: Vector2i, kind: String) -> Dictionary:
	var bg := Color(0.45, 0.8, 1.0, 0.38) if kind == "escarcha" else (Color(0.18, 0.68, 0.25, 0.22) if kind == "podredumbre" else Color(0.95, 0.95, 0.98, 0.25))
	var bd := Color(0.75, 0.94, 1.0, 0.9) if kind == "escarcha" else (Color(0.45, 1.0, 0.45, 0.95) if kind == "podredumbre" else Color(0.92, 0.92, 0.96, 0.85))
	var p := _panel(hazards_layer, Vector2(board_ox, board_oy) + Vector2(pick) * cell_px + Vector2(4, 4), Vector2(cell_px - 8, cell_px - 8), bg, bd, 10, 3)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr_rect := TextureRect.new()
	var tex_path := "res://assets/ui/intencion_podredumbre.png" if kind == "podredumbre" else ("res://assets/ui/trampa_%s.png" % kind)
	if ResourceLoader.exists(tex_path):
		tr_rect.texture = load(tex_path)
	tr_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_rect.stretch_mode = TextureRect.STRETCH_SCALE
	if kind == "podredumbre":
		var sz := cell_px * 0.68
		var off := (cell_px - 8 - sz) * 0.5
		tr_rect.position = Vector2(off, off)
		tr_rect.size = Vector2(sz, sz)
		tr_rect.modulate.a = 0.88
		var tw := p.create_tween().set_loops()
		tw.tween_interval(1.1)
		tw.tween_property(tr_rect, "modulate:a", 0.14, 0.6)
		tw.tween_interval(0.8)
		tw.tween_property(tr_rect, "modulate:a", 0.88, 0.6)
	else:
		tr_rect.position = Vector2(2, 2)
		tr_rect.size = Vector2(cell_px - 12, cell_px - 12)
	tr_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tr_rect)
	var entry := {"kind": kind, "node": p}
	if kind == "escarcha":
		var frost_tag := _label(p, I18n.pick("Hielo", "Ice"), Vector2(4, 3), 15, Color(0.84, 0.94, 1.0), 4)
		frost_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "coraza":
		entry["layers"] = 2
		entry["label"] = _label(p, "◆ 2", Vector2(6, 4), 20, Color.GOLD, 3)
	if kind == "podredumbre":
		entry["turns"] = 2
		entry["label"] = _label(p, "2", Vector2(cell_px - 28, cell_px - 28), 14, Color(0.8, 1.0, 0.75), 3)
	return entry


func _apply_trap(kind: String) -> void:
	var candidates: Array[Vector2i] = []
	for c in gems.keys():
		if not traps.has(c) and not bombs.has(c) and not specials.has(c) and not _river_claims(c):
			candidates.append(c)
	if candidates.is_empty():
		return
	var count := 1 if kind in ["podredumbre", "coraza"] else 2
	for i in mini(count, candidates.size()):
		var pick: Vector2i = candidates[rng.randi() % candidates.size()]
		candidates.erase(pick)
		traps[pick] = _make_trap_entry(pick, kind)
		var bd := Color(0.75, 0.94, 1.0, 0.9) if kind == "escarcha" else (Color(0.45, 1.0, 0.45, 0.95) if kind == "podredumbre" else Color(0.92, 0.92, 0.96, 0.85))
		fx.burst(_cell_centre(pick), bd, 8, 160.0, 0.3)
	_relocate_river_marks()
	if kind == "podredumbre":
		_maybe_show_cursed_tip()


func _enter_dying() -> void:
	dying = true
	death_successes = 0
	death_failures = 0
	death_timer = 3.0
	arena_dim.visible = true
	death_box.visible = true
	_refresh_death_pips()
	_record_roll(I18n.pick("¡0 PG! Combina Pociones para levantarte o resiste las salvaciones.", "0 HP! Match Potions to get back up or endure death saves."))


func _clear_death_saves() -> void:
	dying = false
	death_successes = 0
	death_failures = 0
	death_timer = 0.0
	arena_dim.hide()
	death_box.hide()
	fx.clear_combat_cue("death_save")


func _revive_hero(heal: int) -> void:
	_save_banner(I18n.pick("¡Vuelves a luchar!", "You are back in the fight!"), Color.PALE_GREEN)
	dying = false
	hp = clampi(heal, 1, hp_max)
	_health_note(I18n.t("hp_heal", [hp, I18n.t("hp_revive")]))
	arena_dim.visible = false
	death_box.visible = false
	_refresh_header()


func _refresh_death_pips() -> void:
	for i in 3:
		var ok_sb: StyleBoxFlat = death_pips_ok[i].get_theme_stylebox("panel")
		ok_sb.bg_color = Color(0.35, 0.95, 0.45) if i < death_successes else Color(0.15, 0.2, 0.15)
		var f_sb: StyleBoxFlat = death_pips_fail[i].get_theme_stylebox("panel")
		f_sb.bg_color = Color(0.95, 0.3, 0.3) if i < death_failures else Color(0.2, 0.12, 0.12)


func _save_banner(message: String, tint: Color) -> void:
	fx.combat_cue(message, Vector2(W * 0.5, BOARD_Y + 74), tint, "death_save")


func _run_death_save() -> void:
	_save_banner(I18n.pick("¡Salvación de la muerte!", "Death saving throw!"), Color.WHEAT)
	_set_busy(true, I18n.pick("Salvación contra muerte…", "Death saving throw…"))
	var res := Rules.resolve_death_save(rng)
	sfx.play_dice()
	dice.position = Vector2(290, ARENA_Y + 90)
	await dice.roll(res["roll"], Color(0.85, 0.85, 0.95), fx)
	dice.fade(0.8)
	_record_roll(res["formula"], "failed roll" if res["failures"] else "heal roll")
	if not res["failures"]:
		sfx.haptics.play("heal")
	if res["revived"]:
		_revive_hero(1)
	else:
		death_successes = mini(3, death_successes + int(res["successes"]))
		if res["failures"]:
			sfx.haptics.play("failure")
		death_failures = mini(3, death_failures + int(res["failures"]))
		_refresh_death_pips()
		if int(res.successes) > 0:
			_save_banner(I18n.pick("Ganas un punto verde. Llevas %d de 3.", "You gain a green point. You have %d of 3.") % death_successes, Color.PALE_GREEN)
		else:
			var fail := I18n.pick("Ganas dos puntos rojos.", "You gain two red points.") if int(res.failures) == 2 else I18n.pick("Ganas un punto rojo.", "You gain a red point.")
			_save_banner(fail + I18n.pick(" Llevas %d de 3.", " You have %d of 3.") % death_failures, Color.SALMON)
		if death_successes >= 3 or death_failures >= 3:
			await get_tree().create_timer(Fx.save_read_time(), true, false, true).timeout
		if death_successes >= 3:
			_revive_hero(1)
		elif death_failures >= 3:
			if level_mode and not river_practice:
				CombatLevels.record_defeat(level_progress, current_level_num)
			else:
				retry_losses += 1
			sfx.haptics.play("defeat")
			sfx.play_defeat()
			_show_cosme_retry()
	death_timer = maxf(4.0, Fx.save_read_time())
	_set_busy(false)


func _retry_combat() -> void:
	cosme_dim.visible = false
	cosme_panel.visible = false
	dying = false
	arena_dim.visible = false
	death_box.visible = false
	hp = hp_max
	temp_hp = 0
	guard = 0
	guard_bubble.hide()
	furia_left = 0
	smite_ready = false
	if level_mode:
		_start_procedural_level(current_level_num)
		return
	if expedition_active and exp_wave_idx == 0:
		mana = mini(max_mana, 2 + int(exp_state.get("ink", 0)))
	if tutorial_active:
		_start_tutorial_step(tutorial_step)
		return
	_spawn_wave()
	_refresh_header()


# --- Visual Helpers -----------------------------------------------------------------------------------------

func _destination(kind: String) -> Vector2:
	match kind:
		"pocion", "escudo":
			return hero.chest_point()
		"mana":
			return Vector2(144 + mana * 22, 65)
		"oro":
			return Vector2(495, 30)
	return Vector2(60, 50)


func _player_move() -> void:
	_set_busy(true, I18n.pick("Resolviendo jugada…", "Resolving move…"))
	var token := wave_token
	var slot := _auto_power_slot()
	if slot >= 0:
		await _activate_rune(slot)
		if token != wave_token or celebrating or dying or level_result_panel.visible:
			return
		_set_busy(true)
	for cell in specials:
		if gems.has(cell) and str(traps.get(cell, {}).get("kind", "")) != "telarana":
			await _trigger_special(cell)
			next_move = rng.randf_range(4.2, 5.5)
			return
	var pair: Array[Vector2i] = []
	for mark in river_marks:
		if mark.kind == "gate" and int(mark.remaining) <= 2:
			pair = _find_valid_move("", mark.cell)
			if not pair.is_empty():
				break
	if pair.is_empty() and hero_id == "elowen" and prepared.has("espinas"):
		var options := _combo_options()
		options.erase(combo_first)
		var preference := ["pocion", "espada", "mana"] if prepared.has("balsamo") or hp * 2 < hp_max else ["espada", "mana", "pocion"]
		for kind in preference + options.keys():
			if options.has(kind):
				pair.assign(options[kind])
				break
	if pair.is_empty():
		pair = _find_valid_move(_preferred_gem())
	if pair.is_empty():
		await _shuffle_board()
		pair = _find_valid_move(_preferred_gem())
	if not pair.is_empty():
		_set_busy(false)
		await _try_swap(pair[0], pair[1])
		next_move = rng.randf_range(4.2, 5.5)
		return
	_set_busy(false)
	next_move = rng.randf_range(4.2, 5.5)


func _player_move_legacy_unused() -> void:
	var kind := _random_kind()
	var row := rng.randi_range(0, 7)
	var col := rng.randi_range(0, 5)
	if mana >= 4 and furia_left == 0 and rng.randf() < 0.15:
		_set_busy(false)
		await _activate_rune(0)
		_set_busy(true, I18n.pick("Resolviendo jugada…", "Resolving move…"))
	var cells: Array[Vector2i] = [Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col + 2, row)]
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
	_swap_cell_data(mid, nb)
	var bump := create_tween()
	for c in cells:
		var g: Sprite2D = gems[c]
		g.set_meta("busy", true)
		bump.parallel().tween_property(g, "scale", Vector2.ONE * g.get_meta("base") * 1.3, 0.12).set_trans(Tween.TRANS_BACK)
	bump.tween_interval(0.05)
	await bump.finished
	var sources := _show_sources(cells, cells)
	for c in cells:
		_clear_cell_hazards(c)
		var g: Sprite2D = gems[c]
		fx.burst(g.position, COLOURS[kind], 8, 220.0, 0.4)
		var tw := create_tween()
		tw.tween_property(g, "self_modulate", Color(4, 4, 4), 0.05)
		tw.tween_property(g, "scale", Vector2.ZERO, 0.12)
		tw.tween_callback(g.queue_free)
		gems.erase(c)
	await get_tree().create_timer(0.14).timeout
	_collapse_and_refill()
	await _resolve(kind, _cell_centre(cells[1]))
	sources.queue_free()
	var post_runs := _find_matches()
	if not post_runs.is_empty():
		await _resolve_runs(post_runs, Vector2i(-1, -1))
	await _after_player_turn()
	next_move = rng.randf_range(4.2, 5.5)
	_set_busy(false)


func _on_enemy_looped(e: Combatant) -> void:
	if e.sprite.animation == "reposo" and visual_rng.randf() < 0.3:
		e.play("reposo_parpadeo")


func _on_hero_looped() -> void:
	if hero.sprite.animation == "reposo" and visual_rng.randf() < 0.35:
		hero.play("reposo_parpadeo")


# --- La Posada del Musgoviejo & Capítulo 1 -------------------------------------------------------------------

func _build_map_overlays() -> void:
	map_overlay = Control.new()
	map_overlay.size = Vector2(W, H)
	map_overlay.visible = false
	overlay_layer.add_child(map_overlay)

	map_bg_rect = TextureRect.new()
	map_bg_rect.size = Vector2(W, H)
	map_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/fondos/mapa_cap1.png"):
		map_bg_rect.texture = load("res://assets/fondos/mapa_cap1.png")
	elif ResourceLoader.exists("res://assets/fondos/posada_musgoviejo.png"):
		map_bg_rect.texture = load("res://assets/fondos/posada_musgoviejo.png")
	map_overlay.add_child(map_bg_rect)
	map_bg_rect.draw.connect(_draw_sky)

	var top_scrim := ColorRect.new()
	top_scrim.size = Vector2(W, 130)
	top_scrim.color = Color(0.05, 0.04, 0.09, 0.48)
	map_overlay.add_child(top_scrim)

	var hdr := _panel(map_overlay, Vector2(18, 16), Vector2(W - 36, 96), Color(0.1, 0.08, 0.15, 0.90), Color(0.88, 0.7, 0.34), 16, 2)
	map_title_lbl = _label(hdr, I18n.pick("Cap. 1 · Bosque de Musgoviejo", "Ch. 1 · Oldmoss Forest"), Vector2(18, 12), 23, Color(1, 0.9, 0.58), 5)
	map_title_lbl.add_theme_font_override("font", serif)
	map_status_lbl = _label(hdr, "", Vector2(18, 50), 16, Color(0.96, 0.88, 0.62), 3)

	var map_hero_btn := _panel(hdr, Vector2(W - 36 - 216, 16), Vector2(204, 62), Color(0.16, 0.13, 0.25), Color(0.85, 0.68, 0.34), 12, 2)
	map_hero_portrait = TextureRect.new()
	map_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_hero_portrait.position = Vector2(8, 8)
	map_hero_portrait.size = Vector2(46, 46)
	map_hero_btn.add_child(map_hero_portrait)
	map_hero_lbl = _label(map_hero_btn, "", Vector2(62, 10), 17, Color(1, 0.94, 0.8), 4)
	map_hero_lbl.add_theme_font_override("font", serif)
	_label(map_hero_btn, I18n.pick("Cambiar ▸", "Switch ▸"), Vector2(62, 36), 13, Color(1, 0.84, 0.38), 3)

	map_paths_node = Node2D.new()
	map_overlay.add_child(map_paths_node)
	map_nodes_layer = Control.new()
	map_nodes_layer.size = Vector2(W, H)
	map_nodes_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_overlay.add_child(map_nodes_layer)

	map_hero_token = _panel(map_overlay, Vector2(0.32 * W - 27, 0.78 * H - 27), Vector2(54, 54), Color(0.18, 0.14, 0.28), Color(1, 0.86, 0.34), 27, 3)
	map_hero_token_img = TextureRect.new()
	map_hero_token_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_hero_token_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_hero_token_img.position = Vector2(4, 4)
	map_hero_token_img.size = Vector2(46, 46)
	map_hero_token.add_child(map_hero_token_img)

	var mhw := (W - 64) * 0.5
	var reset_btn := _panel(map_overlay, Vector2(24, H - 74), Vector2(mhw, 52), Color(0.24, 0.14, 0.18, 0.95), Color(0.9, 0.55, 0.45), 14, 2)
	map_reset_lbl = _label(reset_btn, I18n.pick("Nueva expedición", "New expedition"), Vector2(0, 13), 19, Color(1, 0.92, 0.86), 4)
	map_reset_lbl.add_theme_font_override("font", serif)
	map_reset_lbl.size = Vector2(mhw, 28)
	map_reset_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back_btn := _panel(map_overlay, Vector2(40 + mhw, H - 74), Vector2(mhw, 52), Color(0.14, 0.18, 0.26, 0.95), Color(0.6, 0.78, 0.95), 14, 2)
	var bl := _label(back_btn, I18n.pick("Volver a portada", "Back to title"), Vector2(0, 13), 19, Color(0.92, 0.96, 1), 4)
	bl.add_theme_font_override("font", serif)
	bl.size = Vector2(mhw, 28)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rebuild_map_nodes(1)

	road_dim = ColorRect.new()
	road_dim.size = Vector2(W,H)
	road_dim.color = Color(0.02,0.01,0.07,0.76)
	road_dim.hide()
	overlay_layer.add_child(road_dim)
	event_panel = _panel(overlay_layer, Vector2(48, BOARD_Y + 40), Vector2(W - 96, 440), Color(0.1, 0.08, 0.16, 0.97), Color(0.92, 0.76, 0.36), 20, 3)
	event_panel.visible = false
	var ev_art := TextureRect.new()
	if ResourceLoader.exists("res://assets/fondos/escena_campamento.png"):
		ev_art.texture = load("res://assets/fondos/escena_campamento.png")
	ev_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ev_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ev_art.position = Vector2(18, 16)
	ev_art.size = Vector2(W - 132, 234)
	road_art = ev_art
	event_panel.add_child(ev_art)
	var ev_npc := _panel(event_panel, Vector2(26, 98), Vector2(68, 68), Color(0.14, 0.11, 0.22), Color(0.92, 0.76, 0.36), 12, 2)
	var ev_npc_img := TextureRect.new()
	ev_npc_img.texture = load("res://assets/ui/retrato_cosme.png")
	ev_npc_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ev_npc_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ev_npc_img.position = Vector2(4, 4)
	ev_npc_img.size = Vector2(60, 60)
	road_portrait = ev_npc_img
	ev_npc.add_child(ev_npc_img)
	var et := _label(event_panel, I18n.pick("Puente de Piedra", "Stone Bridge"), Vector2(108, 146), 24, Color(1, 0.9, 0.58), 5)
	et.add_theme_font_override("font", serif)
	event_body = _label(event_panel, "", Vector2(26, 180), 18, Color(0.92, 0.9, 0.86))
	RuneUi.reading_label(event_body)
	event_body.size = Vector2(W - 148, 140)
	event_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ebtn := _panel(event_panel, Vector2(40, 356), Vector2(W - 176, 56), Color(0.18, 0.24, 0.18), Color(0.55, 0.9, 0.58), 14, 2)
	event_btn_lbl = _label(ebtn, I18n.t("road_roll"), Vector2(0, 14), 20, Color(1, 0.96, 0.88), 4)
	event_btn_lbl.add_theme_font_override("font", serif)
	event_btn_lbl.size = Vector2(W - 176, 28)
	event_btn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	camp_panel = _panel(overlay_layer, Vector2(48, BOARD_Y + 60), Vector2(W - 96, 400), Color(0.11, 0.08, 0.14, 0.97), Color(0.96, 0.64, 0.3), 20, 3)
	camp_panel.visible = false
	var cp_art := TextureRect.new()
	if ResourceLoader.exists("res://assets/fondos/escena_campamento.png"):
		cp_art.texture = load("res://assets/fondos/escena_campamento.png")
	cp_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cp_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cp_art.position = Vector2(18, 16)
	cp_art.size = Vector2(W - 132, 120)
	camp_panel.add_child(cp_art)
	var cp_npc := _panel(camp_panel, Vector2(26, 98), Vector2(68, 68), Color(0.14, 0.11, 0.22), Color(0.96, 0.64, 0.3), 12, 2)
	var cp_npc_img := TextureRect.new()
	cp_npc_img.texture = load("res://assets/ui/retrato_cosme.png")
	cp_npc_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cp_npc_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cp_npc_img.position = Vector2(4, 4)
	cp_npc_img.size = Vector2(60, 60)
	cp_npc.add_child(cp_npc_img)
	var ct := _label(camp_panel, I18n.pick("Hoguera del Viejo Roble", "Old Oak Campfire"), Vector2(108, 146), 24, Color(1, 0.86, 0.48), 5)
	ct.add_theme_font_override("font", serif)
	camp_body = _label(camp_panel, "", Vector2(26, 180), 18, Color(0.92, 0.9, 0.86))
	RuneUi.reading_label(camp_body)
	camp_body.size = Vector2(W - 148, 108)
	camp_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cbtn := _panel(camp_panel, Vector2(40, 316), Vector2(W - 176, 56), Color(0.26, 0.16, 0.12), Color(0.98, 0.68, 0.34), 14, 2)
	camp_btn_lbl = _label(cbtn, I18n.pick("Descansar junto al fuego", "Rest by the fire"), Vector2(0, 14), 20, Color(1, 0.96, 0.88), 4)
	camp_btn_lbl.add_theme_font_override("font", serif)
	camp_btn_lbl.size = Vector2(W - 176, 28)
	camp_btn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	road_titles = {event_panel:et, camp_panel:ct}
	for panel in [event_panel, camp_panel]:
		panel.size.y = 1020
		for child in panel.get_children():
			if child is TextureRect:
				child.size.y = 234
			else:
				child.position.y += 114
		var first: Panel = ebtn if panel == event_panel else cbtn
		first.position.y = 860
		var alt := _panel(panel, Vector2(40,936), first.size, Color("35234b"), Color("cda4ff"),14,2)
		var caption := _label(alt,"",Vector2(0,14),20,Color.WHITE,4)
		caption.size = event_btn_lbl.size
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		road_choices[panel] = [first,alt]
		var copy: Label = event_body if panel == event_panel else camp_body
		copy.size.y = 548
		for i in 3:
			var token := TextureRect.new()
			token.texture = load("res://assets/gemas/%s.png" % (["oro","estrella","mana"] if panel == event_panel else ["mana","estrella","mana"])[i])
			token.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			token.size = Vector2(64,64)
			token.position = Vector2(353 + 75*i, 175)
			panel.add_child(token)

	pulleys.position = Vector2(24,544)
	pulleys.size = Vector2(576,560)
	pulleys.hide()
	event_panel.add_child(pulleys)
	pulleys.completed.connect(_finish_balance)
	pulleys.changed.connect(sfx.play_swap)

	shop_panel = _panel(overlay_layer, Vector2(40, BOARD_Y + 10), Vector2(W - 80, 580), Color(0.1, 0.08, 0.16, 0.97), Color(0.88, 0.74, 0.36), 20, 3)
	shop_panel.visible = false
	var sh_art := TextureRect.new()
	if ResourceLoader.exists("res://assets/fondos/escena_campamento.png"):
		sh_art.texture = load("res://assets/fondos/escena_campamento.png")
	sh_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sh_art.position = Vector2(18, 14)
	sh_art.size = Vector2(W - 116, 92)
	shop_panel.add_child(sh_art)
	var sh_npc := _panel(shop_panel, Vector2(24, 72), Vector2(68, 68), Color(0.14, 0.11, 0.22), Color(0.88, 0.74, 0.36), 12, 2)
	var sh_npc_img := TextureRect.new()
	sh_npc_img.texture = load("res://assets/ui/retrato_brom.png")
	sh_npc_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_npc_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_npc_img.position = Vector2(4, 4)
	sh_npc_img.size = Vector2(60, 60)
	sh_npc.add_child(sh_npc_img)
	var sht := _label(shop_panel, I18n.pick("Puesto de Brom", "Brom's Stall"), Vector2(106, 110), 23, Color(1, 0.9, 0.56), 5)
	sht.add_theme_font_override("font", serif)
	shop_gold_lbl = _label(shop_panel, "", Vector2(106, 138), 16, Color(1, 0.86, 0.42), 3)
	shop_item_btns.clear()
	shop_item_lbls.clear()
	var cat := Expedition.shop_catalog()
	for idx in cat.size():
		var sb := _panel(shop_panel, Vector2(24, 168 + idx * 88), Vector2(W - 128, 76), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95), 14, 2)
		var ipath := str(cat[idx].get("icon", ""))
		if ipath != "" and ResourceLoader.exists(ipath):
			var ire := TextureRect.new()
			ire.texture = load(ipath)
			ire.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ire.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ire.position = Vector2(14, 12)
			ire.size = Vector2(52, 52)
			sb.add_child(ire)
		var sl := _label(sb, "", Vector2(78, 10), 17, Color(1, 0.95, 0.88), 3)
		sl.size = Vector2(W - 224, 56)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		shop_item_btns.append(sb)
		shop_item_lbls.append(sl)
	var scb := _panel(shop_panel, Vector2(40, 498), Vector2(W - 160, 56), Color(0.18, 0.24, 0.18), Color(0.55, 0.9, 0.58), 14, 2)
	shop_continue_lbl = _label(scb, I18n.pick("Continuar hacia Rasca", "Continue toward Scratch"), Vector2(0, 14), 20, Color(1, 0.96, 0.88), 4)
	shop_continue_lbl.add_theme_font_override("font", serif)
	shop_continue_lbl.size = Vector2(W - 160, 28)
	shop_continue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	node_preview_panel = _panel(overlay_layer, Vector2(48, BOARD_Y + 20), Vector2(W - 96, 444), Color(0.10, 0.08, 0.16, 0.98), Color(0.92, 0.78, 0.36), 20, 3)
	node_preview_panel.visible = false
	var np_ico_box := _panel(node_preview_panel, Vector2(24, 22), Vector2(72, 72), Color(0.16, 0.13, 0.25), Color(0.92, 0.78, 0.36), 14, 2)
	node_preview_icon = TextureRect.new()
	node_preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node_preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node_preview_icon.position = Vector2(6, 6)
	node_preview_icon.size = Vector2(60, 60)
	np_ico_box.add_child(node_preview_icon)
	node_preview_title = _label(node_preview_panel, "", Vector2(110, 22), 23, Color(1, 0.92, 0.62), 5)
	node_preview_title.add_theme_font_override("font", serif)
	node_preview_title.size = Vector2(W - 224, 34)
	node_preview_type = _label(node_preview_panel, "", Vector2(110, 58), 16, Color(0.76, 0.86, 1.0), 3)
	node_preview_type.size = Vector2(W - 224, 26)
	var np_body_box := _panel(node_preview_panel, Vector2(24, 110), Vector2(W - 144, 232), Color(0.14, 0.11, 0.22, 0.95), Color(0.45, 0.42, 0.62), 14, 1)
	node_preview_body = _label(np_body_box, "", Vector2(18, 16), 17, Color(0.94, 0.92, 0.88), 3)
	RuneUi.reading_label(node_preview_body)
	node_preview_body.size = Vector2(W - 180, 200)
	node_preview_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var np_hw := (W - 148) * 0.5 - 8
	var np_go := _panel(node_preview_panel, Vector2(26, 362), Vector2(np_hw, 56), Color(0.18, 0.28, 0.18), Color(0.55, 0.92, 0.58), 14, 2)
	var np_go_lbl := _label(np_go, I18n.pick("Entrar", "Enter"), Vector2(0, 14), 20, Color(1, 0.96, 0.88), 4)
	np_go_lbl.add_theme_font_override("font", serif)
	np_go_lbl.size = Vector2(np_hw, 28)
	np_go_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var np_bk := _panel(node_preview_panel, Vector2(26 + np_hw + 16, 362), Vector2(np_hw, 56), Color(0.22, 0.14, 0.18), Color(0.86, 0.52, 0.56), 14, 2)
	preview_actions.assign([np_go,np_bk])
	var np_bk_lbl := _label(np_bk, I18n.pick("Volver al mapa", "Back to map"), Vector2(0, 14), 19, Color(1, 0.94, 0.9), 4)
	np_bk_lbl.add_theme_font_override("font", serif)
	np_bk_lbl.size = Vector2(np_hw, 28)
	np_bk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _show_cosme_retry() -> void:
	if cosme_quote_lbl != null:
		var losses := CombatLevels.get_level_fails(level_progress, current_level_num) if level_mode else retry_losses
		cosme_quote_lbl.text = Dialogues.cosme_retry_line(rng)
		if losses >= 2 and (level_mode or expedition_active):
			var reduction := roundi(100 * (1 - CombatLevels.enemy_hp_scale_for_fails(losses)))
			var tip := I18n.pick("Enemigos hasta −%d%% PG", "Enemies up to −%d%% HP") % reduction
			if expedition_active:
				tip += I18n.pick(", −%d ataque y daño", ", −%d attack and damage") % (2 if losses >= 3 else 1)
			cosme_quote_lbl.text = tip + I18n.pick(". Mantén pulsado al rival y prepara escudos.", ". Hold a foe to check timing. Prepare shields.")
	sfx.play_cosme_lute()
	overlay_layer.move_child(cosme_dim, -1)
	overlay_layer.move_child(cosme_panel, -1)
	cosme_dim.visible = true
	cosme_panel.visible = true


func _start_dialogue(scene_id: String, on_finish: Callable = Callable()) -> void:
	if dialogue_panel == null:
		return
	var lines := Dialogues.scene(scene_id, hero_id)
	if lines.is_empty():
		return
	var bread := dialogue_panel.get_node_or_null("RiverBread") as TextureRect
	if bread == null:
		bread = TextureRect.new()
		bread.name = "RiverBread"
		bread.texture = load("res://assets/ui/river_bread.png")
		bread.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bread.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bread.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dialogue_panel.add_child(bread)
	bread.visible = scene_id in ["intro_cap3", "victoria_cap3"]
	var bread_size := 175.0 if scene_id == "victoria_cap3" else 60.0
	bread.size = Vector2.ONE * bread_size
	bread.position = Vector2((dialogue_panel.size.x - bread_size) * 0.5, -bread_size + 8.0)
	dialogue_queue = lines
	dialogue_idx = 0
	dialogue_on_finish = on_finish
	overlay_layer.move_child(dialogue_dim, -1)
	overlay_layer.move_child(dialogue_panel, -1)
	dialogue_dim.visible = true
	dialogue_panel.visible = true
	_render_dialogue_line()


func _render_dialogue_line() -> void:
	if dialogue_idx < 0 or dialogue_idx >= dialogue_queue.size():
		_close_dialogue()
		return
	var line: Dictionary = dialogue_queue[dialogue_idx]
	var spk := str(line.get("speaker", ""))
	if spk == "Cosme":
		sfx.play_cosme_lute()
	dialogue_speaker_lbl.text = spk
	dialogue_role_lbl.text = str(line.get("role", ""))
	dialogue_body_lbl.text = str(line.get("text", ""))
	var pfile := str(line.get("portrait", "retrato_cosme.png"))
	dialogue_portrait.texture = load("res://assets/ui/%s" % pfile)
	dialogue_next_lbl.text = I18n.pick("Continuar", "Continue") if dialogue_idx >= dialogue_queue.size() - 1 else I18n.pick("Siguiente", "Next")


func _advance_dialogue() -> void:
	dialogue_idx += 1
	if dialogue_idx >= dialogue_queue.size():
		_close_dialogue()
	else:
		_render_dialogue_line()


func _close_dialogue() -> void:
	if dialogue_dim != null:
		dialogue_dim.visible = false
	if dialogue_panel != null:
		dialogue_panel.visible = false
	var cb := dialogue_on_finish
	dialogue_on_finish = Callable()
	if cb.is_valid():
		cb.call()


func _open_map(show_it: bool) -> void:
	if show_it:
		level_mode = false
		river_practice = false
		_update_moves_badge()
		_clear_river_marks()
	map_overlay.visible = show_it
	if show_it:
		sfx.play_menu_music()
		_refresh_map()
		if not Expedition.has_seen_dialogue(exp_state, "intro_historia") and capture_path == "":
			Expedition.mark_dialogue_seen(exp_state, "intro_historia")
			Expedition.save_state(exp_state)
			_start_dialogue("intro_historia")


func _draw_sky() -> void:
	if map_chapter_loaded != 5:
		return
	var stars := RandomNumberGenerator.new()
	stars.seed = 1313
	map_bg_rect.draw_rect(Rect2(0,0,W,H),Color(0.03,0.05,0.24,0.68))
	var moon := Vector2(W/2,H*0.16)
	for radius in [83,101,150,240,390,630,900]:
		map_bg_rect.draw_arc(moon,radius,0,TAU,160,Color(0.55,0.9,1,0.44),2,true)
	map_bg_rect.draw_circle(moon,76,Color("fff0bc"))
	map_bg_rect.draw_circle(moon + Vector2(14,-6),69,Color("171933"))
	for i in 200:
		var point := Vector2(stars.randf()*W,stars.randf()*H)
		var light := Color(0.78,0.94,1,stars.randf_range(0.3,1))
		map_bg_rect.draw_circle(point,stars.randf_range(1,3),light)
		if i % 8 == 0:
			map_bg_rect.draw_line(point-Vector2(7,0),point+Vector2(7,0),light,2)
			map_bg_rect.draw_line(point-Vector2(0,10),point+Vector2(0,10),light,2)


func _rebuild_map_nodes(ch: int) -> void:
	map_chapter_loaded = ch
	if map_bg_rect != null:
		var mpath := Expedition.chapter_map(ch)
		if ResourceLoader.exists(mpath):
			map_bg_rect.texture = load(mpath)
			map_bg_rect.modulate = Color(0.9,0.94,1.0) if ch == 4 else Color.WHITE
			map_bg_rect.queue_redraw()
	if map_title_lbl != null:
		map_title_lbl.text = Expedition.chapter_title(ch)
	if map_paths_node != null:
		for c in map_paths_node.get_children():
			c.queue_free()
	if map_nodes_layer != null:
		for c in map_nodes_layer.get_children():
			c.queue_free()
	map_path_lines.clear()
	map_path_edges.clear()
	var nodes := Expedition.chapter_nodes(ch)
	for i in nodes.size():
		var p_from: Vector2 = nodes[i].get("pos", Vector2(0.5, 0.5))
		var from_px := Vector2(p_from.x * W, p_from.y * H)
		for nxt in nodes[i].get("next", []):
			var ni := int(nxt)
			var p_to: Vector2 = nodes[ni].get("pos", Vector2(0.5, 0.5))
			var to_px := Vector2(p_to.x * W, p_to.y * H)
			var ln := Line2D.new()
			ln.add_point(from_px)
			ln.add_point(to_px)
			ln.width = 6.0
			ln.default_color = Color(0.95, 0.9, 0.78, 0.42)
			ln.antialiased = true
			map_paths_node.add_child(ln)
			map_path_lines.append(ln)
			map_path_edges.append(Vector2i(i, ni))

	map_node_centers.clear()
	map_node_panels.clear()
	map_node_titles.clear()
	map_node_subs.clear()
	map_node_badges.clear()
	var type_icons := {
		"combate": "⚔",
		"elite": "⚔⚔",
		"suceso": "?",
		"hoguera": "▲",
		"tienda": "✦",
		"jefe": "★",
	}
	for i in nodes.size():
		var nd: Dictionary = nodes[i]
		var np: Vector2 = nd.get("pos", Vector2(0.5, 0.5))
		var ctr := Vector2(np.x * W, np.y * H)
		map_node_centers.append(ctr)

		var med := _panel(map_nodes_layer, ctr - Vector2(36, 36), Vector2(72, 72), Color(0.14, 0.11, 0.22, 0.94), Color(0.85, 0.7, 0.35), 36, 3)
		var npc_file := str(nd.get("npc", ""))
		var fallback_icon := "menu_tienda.png" if str(nd["type"]) == "tienda" else ("menu_hoguera.png" if str(nd["type"]) == "hoguera" else "")
		if npc_file != "" and ResourceLoader.exists("res://assets/ui/%s" % npc_file):
			var nimg := TextureRect.new()
			nimg.texture = load("res://assets/ui/%s" % npc_file)
			nimg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			nimg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			nimg.position = Vector2(6, 6)
			nimg.size = Vector2(60, 60)
			med.add_child(nimg)
		elif fallback_icon != "" and ResourceLoader.exists("res://assets/ui/%s" % fallback_icon):
			var fimg := TextureRect.new()
			fimg.texture = load("res://assets/ui/%s" % fallback_icon)
			fimg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fimg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fimg.position = Vector2(10, 10)
			fimg.size = Vector2(52, 52)
			med.add_child(fimg)
		else:
			var ilbl := _label(med, str(type_icons.get(str(nd["type"]), "•")), Vector2(0, 14), 28, Color(1, 0.92, 0.65), 4)
			ilbl.size = Vector2(72, 42)
			ilbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var pill := _panel(map_nodes_layer, ctr + Vector2(-78, 38), Vector2(156, 26), Color(0.08, 0.06, 0.14, 0.9), Color(0.55, 0.45, 0.3), 10, 1)
		var nt := _label(pill, str(nd["title"]), Vector2(4, 3), 12, Color(1, 0.95, 0.85), 3)
		nt.size = Vector2(148, 20)
		nt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var nb := _label(med, "", Vector2(44, -6), 14, Color(0.55, 1.0, 0.62), 3)
		map_node_panels.append(med)
		map_node_titles.append(nt)
		map_node_subs.append(nt)
		map_node_badges.append(nb)


func _refresh_map() -> void:
	var ch := int(exp_state.get("chapter", 1))
	if ch != map_chapter_loaded:
		_rebuild_map_nodes(ch)
	var hd := Rules.get_hero(hero_id)
	if map_hero_portrait != null:
		map_hero_portrait.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
	if map_hero_lbl != null:
		map_hero_lbl.text = str(hd["name"])
	var base_max := int(hd["hp"]) + int(exp_state.get("bonus_max_hp", 0))
	exp_state["hp"] = base_max
	exp_state["max_hp"] = base_max
	var cur_hp := int(exp_state.get("hp", hp))
	var cur_gold := int(exp_state.get("gold", gold))
	var cur_bdmg := int(exp_state.get("bonus_damage", bonus_dmg))
	var vic := bool(exp_state.get("victory", false))
	if ch == 4:
		map_title_lbl.text = Expedition.chapter_title(ch) + " · %d/12" % int(exp_state.get("tide", 1))
	var state_tag := I18n.pick(" · Victoria", " · Victory") if vic else ""
	if exp_state.get("ambush",false):
		state_tag = I18n.pick(" · Hielo", " · Frost")
	elif int(exp_state.get("ink",0)) > 0:
		state_tag = I18n.pick(" · +%d maná"," · +%d mana") % int(exp_state.ink)
	map_status_lbl.text = I18n.pick("%s Nv.%d · %d/%d PG · %d oro · +%d daño%s", "%s Lv.%d · %d/%d HP · %d gold · +%d dmg%s") % [hd["name"], int(exp_state.level), cur_hp, base_max, cur_gold, cur_bdmg, state_tag]
	if map_reset_lbl != null:
		if ch == 4 and vic and int(exp_state.get("tide", 1)) < 12:
			map_reset_lbl.text = I18n.pick("Marea %d de 12", "Tide %d of 12") % (int(exp_state.get("tide", 1)) + 1)
		elif ch == 4 and vic:
			map_reset_lbl.text = I18n.pick("Ir al capítulo 5", "Go to chapter 5")
		elif ch == 3 and vic:
			map_reset_lbl.text = I18n.pick("Ir al capítulo 4", "Go to chapter 4")
		elif ch == 2 and vic:
			map_reset_lbl.text = I18n.pick("Continuar hacia el río", "Continue to the river")
		elif ch == 1 and vic:
			map_reset_lbl.text = I18n.pick("Ir al Capítulo 2 →", "Continue to Chapter 2 →")
		else:
			map_reset_lbl.text = I18n.pick("Nueva expedición", "New expedition")

	var completed: Array = exp_state.get("completed", [])
	var avail := Expedition.available_node_indices(exp_state)
	for ei in map_path_lines.size():
		var edge: Vector2i = map_path_edges[ei]
		var ln := map_path_lines[ei]
		if completed.has(edge.x) and completed.has(edge.y):
			ln.default_color = Color(0.45, 0.9, 0.55, 0.85)
		elif avail.has(edge.y) and (completed.has(edge.x) or int(exp_state.get("last_node", -1)) == edge.x):
			ln.default_color = Color(1.0, 0.85, 0.35, 0.95)
		else:
			ln.default_color = Color(0.95, 0.9, 0.78, 0.35)

	for i in map_node_panels.size():
		var med := map_node_panels[i]
		var badge := map_node_badges[i]
		var sb := med.get_theme_stylebox("panel") as StyleBoxFlat
		if completed.has(i):
			badge.text = "✓"
			badge.add_theme_color_override("font_color", Color(0.55, 0.96, 0.62))
			sb.bg_color = Color(0.12, 0.22, 0.16, 0.95)
			sb.border_color = Color(0.45, 0.88, 0.55)
			med.modulate.a = 0.92
		elif avail.has(i) and not vic:
			badge.text = "!"
			badge.add_theme_color_override("font_color", Color(1, 0.88, 0.34))
			sb.bg_color = Color(0.22, 0.16, 0.30, 0.98)
			sb.border_color = Color(1, 0.86, 0.32)
			med.modulate.a = 1.0
		else:
			badge.text = ""
			sb.bg_color = Color(0.11, 0.09, 0.16, 0.85)
			sb.border_color = Color(0.42, 0.38, 0.5)
			med.modulate.a = 0.55

	if map_hero_token != null and map_hero_token_img != null:
		map_hero_token_img.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
		var last_n := int(exp_state.get("last_node", -1))
		if last_n >= 0 and last_n < map_node_centers.size():
			map_hero_token.position = map_node_centers[last_n] + Vector2(-46, -10) - Vector2(27, 27)
		else:
			map_hero_token.position = Vector2(0.32 * W - 27, 0.78 * H - 27)


func _confirm_new_expedition() -> void:
	var body := _new_power_dialog(I18n.pick("¿Empezar una expedición nueva?", "Start a new expedition?"), 470)
	body.add_child(RuneUi.label_text(I18n.pick("Si confirmas, volverás al primer capítulo y perderás el avance, el oro y las mejoras de esta expedición.", "If you confirm, you will return to chapter one and lose this expedition’s progress, gold and upgrades."), 22, Color.WHITE))
	_power_button(body, I18n.pick("Empezar de nuevo", "Start over"), func():
		_close_power_dialog()
		_reset_expedition()
	)


func _reset_expedition() -> void:
	exp_state = Expedition.new_run(hero_id)
	var hd := Rules.get_hero(hero_id)
	hp_max = int(hd["hp"])
	hp = hp_max
	gold = int(exp_state["gold"])
	xp = 0
	hero_level = 1
	hero_subclass = ""
	subclass_rune = {}
	ultimate_rune = {}
	retry_losses = 0
	bonus_dmg = 0
	bonus_atk = 0
	bonus_ac = 0
	extra_attack = false
	exp_state["hp"] = hp
	exp_state["max_hp"] = hp_max
	Expedition.save_state(exp_state)
	_refresh_header()
	_refresh_map()


func _enter_map_node(idx: int) -> void:
	var avail := Expedition.available_node_indices(exp_state)
	if bool(exp_state.get("victory", false)) or not avail.has(idx):
		return
	Storage._replace(LAST, JSON.stringify({"mode":"story","index":idx}))
	exp_state["node_index"] = idx
	Expedition.save_state(exp_state)
	retry_losses = 0
	var node := Expedition.current_node(exp_state)
	if node.is_empty():
		return
	if exp_state.has("hero_id") and Rules.HEROES.has(str(exp_state["hero_id"])) and str(exp_state["hero_id"]) != hero_id:
		_apply_hero(str(exp_state["hero_id"]))
	var hd := Rules.get_hero(hero_id)
	xp = int(exp_state.get("xp", xp))
	hero_level = maxi(1, int(exp_state.get("level", hero_level)))
	hero_subclass = Expedition.get_hero_subclass(exp_state, hero_id)
	subclass_rune = {}
	if hero_subclass != "":
		for sub in Rules.get_subclasses(hero_id):
			if str(sub["id"]) == hero_subclass:
				subclass_rune = sub["rune"]
				break
		if subclass_rune.is_empty():
			hero_subclass = ""
	ultimate_rune = Rules.get_ultimate_rune(hero_id, hero_subclass) if hero_level >= 5 else {}
	bonus_dmg = int(exp_state.get("bonus_damage", 0))
	bonus_atk = int(exp_state.get("bonus_atk", 0))
	bonus_ac = int(exp_state.get("bonus_ac", 0))
	extra_attack = bool(exp_state.get("extra_attack", false))
	hp_max = int(hd["hp"]) + int(exp_state.get("bonus_max_hp", 0))
	if int(exp_state.get("hp", -1)) > 0:
		hp = mini(hp_max, int(exp_state["hp"]))
	gold = int(exp_state.get("gold", gold))
	if capture_path == "":
		if hero_level >= 3 and hero_subclass == "":
			pending_levelup = hero_level
		elif Rules.level_for_xp(xp) > hero_level:
			pending_levelup = hero_level + 1
	match str(node["type"]):
		"combate", "elite", "jefe":
			expedition_active = true
			hp = hp_max
			temp_hp = 0
			guard = 0
			guard_bubble.hide()
			mana = mini(max_mana, 2 + int(exp_state.get("ink", 0)))
			last_expedition_mode = true
			exp_wave_idx = 0
			var warr: Array = node.get("waves", [])
			exp_wave_total = maxi(1, warr.size())
			wave = int(node.get("wave_base", 1))
			n_enemies = int(node.get("enemies", 3))
			_open_map(false)
			_spawn_wave()
			_refresh_header()
			if str(node["id"]) == "c2_cripta" and not Expedition.has_seen_dialogue(exp_state, "jefe_cripta") and capture_path == "":
				Expedition.mark_dialogue_seen(exp_state, "jefe_cripta")
				Expedition.save_state(exp_state)
				_start_dialogue("jefe_cripta")
			elif str(node["type"]) == "jefe" and capture_path == "":
				var chapter_boss := int(exp_state.get("chapter", 1))
				var jscene: String = ["jefe_rasca", "jefe_morduk", "jefe_wheel", "jefe_bell","jefe_eclipse"][clampi(chapter_boss, 1, 5) - 1]
				if not Expedition.has_seen_dialogue(exp_state, jscene):
					Expedition.mark_dialogue_seen(exp_state, jscene)
					Expedition.save_state(exp_state)
					_start_dialogue(jscene)
		"suceso", "hoguera":
			var camp: bool = node.type == "hoguera"
			var panel := camp_panel if camp else event_panel
			event_resolved = false
			camp_resolved = false
			pulleys.hide()
			road_titles[panel].text = node.title
			road_choices[panel][0].show()
			road_choices[panel][1].show()
			road_choices[panel][1].get_child(0).text = I18n.pick("Entrenar", "Train") if camp else I18n.t("road_pair")
			if camp:
				camp_body.text = _road_terms(node)
				camp_btn_lbl.text = I18n.pick("Preparar tinta lunar", "Brew moon ink")
			else:
				road_art.texture = load("res://assets/fondos/arena_%s.png" % ["musgoviejo","fragua","river","belfry","river"][int(exp_state.chapter)-1])
				if int(exp_state.chapter) in [1,3]:
					road_art.texture = load("res://assets/fondos/road_cart.png" if exp_state.chapter == 1 else "res://assets/fondos/road_ferry.png")
				road_portrait.texture = load("res://assets/ui/" + str(node.get("npc","retrato_zarza.png")))
				event_body.text = _road_terms(node)
				event_btn_lbl.text = I18n.t("road_roll")
			_layout_road(panel)
			road_dim.show()
			panel.show()
			panel.modulate.a = 0
			create_tween().tween_property(panel,"modulate:a",1.0,0.25)
		"tienda":
			if exp_state.get("shop_stock",{}).is_empty():
				Expedition.reset_shop_stock(exp_state)
			_refresh_shop()
			shop_panel.visible = true


func _layout_road(panel: Panel) -> void:
	var copy: Label = event_body if panel == event_panel else camp_body
	copy.size.y = maxf(120,copy.get_minimum_size().y)
	var y := copy.position.y + copy.size.y + 32
	road_choices[panel][0].position.y = y
	road_choices[panel][1].position.y = y + 76
	panel.size.y = y + (160 if road_choices[panel][1].visible else 88)
	panel.position.y = floorf((H-panel.size.y)*0.5)


func _road_terms(node: Dictionary, preview := false) -> String:
	if node.type == "hoguera":
		return I18n.t("road_camp_short" if preview else "road_camp")
	var scene := I18n.t("road_" + str(node.id))
	var target := int(node.dc) - 2
	if preview:
		return scene + "\n\n" + I18n.t("road_preview",[target,node.success_gold,node.success_xp])
	return scene + "\n\n" + I18n.t("road_dice",[target,node.success_gold,node.success_xp]) + "\n\n" + I18n.t("road_scales")


func _finish_road(panel: Panel, ink: int, coins: int, experience: int) -> void:
	exp_state.ink = int(exp_state.get("ink",0)) + ink
	gold = int(exp_state.gold) + coins
	exp_state.gold = gold
	if experience:
		_gain_xp(experience)
	exp_state.xp = xp
	Expedition.complete_node(exp_state, int(exp_state.node_index))
	Expedition.save_state(exp_state)
	road_choices[panel][1].hide()
	_layout_road(panel)
	_refresh_header()


func _start_balance() -> void:
	for button in road_choices[event_panel]:
		button.hide()
	pulleys.start(rng,int(exp_state.get("chapter",1)),int(exp_state.get("tide",1)))
	event_body.text = I18n.t("pulley_intro",[pulleys.puzzle.goal])
	event_body.size.y = 178
	event_panel.size.y = 1128
	event_panel.position.y = floorf((H-event_panel.size.y)*0.5)


func _finish_balance(won: bool) -> void:
	road_choices[event_panel][0].show()
	event_btn_lbl.text = I18n.pick("Continuar", "Continue")
	event_body.text = I18n.t("road_won" if won else "road_lost")
	if won:
		sfx.play_coins()
	event_resolved = true
	_finish_road(event_panel,2,25 if won else 0,0)


func _on_event_action(option := 0) -> void:
	if pulleys.visible:
		return
	if event_resolved:
		event_panel.hide()
		road_dim.hide()
		_refresh_map()
		return
	var node := Expedition.current_node(exp_state)
	event_resolved = true
	event_btn_lbl.text = I18n.pick("Continuar", "Continue")
	if option:
		event_resolved = false
		_start_balance()
		return
	var res := Expedition.resolve_skill_check(rng, 2, node.dc)
	sfx.play_dice()
	event_body.text = I18n.t("road_result",[res.roll,node.dc-2])
	if res.success:
		sfx.play_event_success()
		event_body.text += I18n.t("road_success") % [node.success_gold,node.success_xp]
		_finish_road(event_panel,4,node.success_gold,node.success_xp)
	else:
		exp_state.ambush = true
		event_body.text += I18n.t("road_ice")
		_finish_road(event_panel,0,0,0)


func _on_camp_action(option := 0) -> void:
	if camp_resolved:
		camp_panel.hide()
		road_dim.hide()
		_refresh_map()
		return
	sfx.play_campfire()
	camp_resolved = true
	camp_btn_lbl.text = I18n.pick("Continuar","Continue")
	camp_body.text = I18n.t("road_training") if option else I18n.pick("La tinta está lista. Tendrás 5 de maná extra en el próximo combate.", "Your ink is ready. You get 5 extra mana next fight.")
	if option:
		_finish_road(camp_panel,0,30,85)
	else:
		_finish_road(camp_panel,5,0,0)


func _open_node_preview(idx: int) -> void:
	var ch := int(exp_state.get("chapter", 1))
	var nodes := Expedition.chapter_nodes(ch)
	if idx < 0 or idx >= nodes.size():
		return
	var nd: Dictionary = nodes[idx]
	node_preview_idx = idx
	node_preview_title.text = str(nd.get("title", ""))
	var t := str(nd.get("type", "combate"))
	var type_labels := {
		"combate": I18n.pick("Combate", "Combat"),
		"elite": I18n.pick("Combate élite", "Elite combat"),
		"jefe": I18n.pick("Jefe del capítulo", "Chapter boss"),
		"suceso": I18n.t("road_type"),
		"hoguera": I18n.pick("Hoguera · Descanso", "Campfire · Rest"),
		"tienda": I18n.pick("Puesto de Brom · Tienda", "Brom's Stall · Shop"),
	}
	node_preview_type.text = str(type_labels.get(t, t))
	var preview_txt := str(nd.get("preview", nd.get("subtitle", "")))
	if t in ["suceso","hoguera"]:
		preview_txt = _road_terms(nd,true)
	if int(exp_state.chapter) == 5 and t in ["combate","elite","jefe"]:
		preview_txt += "\n\n" + I18n.t("guide_orbit")
	if int(exp_state.chapter) == 4 and t in ["combate","elite","jefe"]:
		preview_txt += "\n\n" + I18n.t("guide_chime")
	if nd.get("id", "") == "c3_sawmill":
		preview_txt += "\n\n" + I18n.pick("Si vences, ganarás 35 monedas adicionales y el Pan de viaje. La primera cesta de cada oleada posterior te curará hasta 2 puntos de vida.", "If you win, you earn 35 extra gold and Trail Bread. The first basket in each later wave restores up to 2 health.")
	var avail := Expedition.available_node_indices(exp_state)
	if avail.size() > 1 and int(exp_state.chapter) < 4 and t not in ["suceso","hoguera"]:
		preview_txt += "\n\n" + I18n.pick(
			"Disyuntiva: Puedes elegir entre dos caminos en el mapa antes de continuar.",
			"Fork in the road: You can compare both paths on the map before committing."
		)
	node_preview_body.text = preview_txt
	var extra := maxf(0, node_preview_body.get_minimum_size().y - 200)
	node_preview_body.get_parent().size.y = 232 + extra
	node_preview_panel.size.y = 444 + extra
	for action in preview_actions:
		action.position.y = 362 + extra
	var npc_file := str(nd.get("npc", ""))
	var icon_path := ""
	if npc_file != "" and ResourceLoader.exists("res://assets/ui/%s" % npc_file):
		icon_path = "res://assets/ui/%s" % npc_file
	elif t == "suceso":
		icon_path = "res://assets/ui/retrato_zarza.png"
	elif t in ["combate", "elite", "jefe"] and ResourceLoader.exists("res://assets/gemas/espada.png"):
		icon_path = "res://assets/gemas/espada.png"
	elif t == "hoguera" and ResourceLoader.exists("res://assets/ui/menu_hoguera.png"):
		icon_path = "res://assets/ui/menu_hoguera.png"
	elif t == "tienda" and ResourceLoader.exists("res://assets/ui/menu_tienda.png"):
		icon_path = "res://assets/ui/menu_tienda.png"
	node_preview_icon.texture = load(icon_path) if icon_path != "" else null
	overlay_layer.move_child(node_preview_panel, -1)
	node_preview_panel.visible = true


func _close_node_preview() -> void:
	node_preview_idx = -1
	if node_preview_panel != null:
		node_preview_panel.visible = false


func _confirm_node_preview() -> void:
	var idx := node_preview_idx
	_close_node_preview()
	if idx < 0:
		return
	sfx.play_map_step()
	exp_state["node_index"] = idx
	retry_losses = 0
	_with_loading(func(): _enter_map_node(idx))


func _refresh_shop() -> void:
	var ch := int(exp_state.get("chapter", 1))
	var cur_gold := int(exp_state.get("gold", gold))
	shop_gold_lbl.text = I18n.pick("Oro disponible: %d", "Available gold: %d") % cur_gold
	var cat := Expedition.shop_catalog(ch)
	for i in cat.size():
		var it: Dictionary = cat[i]
		var rem := Expedition.shop_item_stock(exp_state, str(it["id"]))
		var max_s := int(it.get("max_stock", 1))
		var stock_tag := I18n.pick("Agotado", "Sold out") if rem <= 0 else I18n.pick("Disp.: %d/%d", "Stock: %d/%d") % [rem, max_s]
		shop_item_lbls[i].text = I18n.pick("%s (%d oro · %s)\n%s", "%s (%d gold · %s)\n%s") % [it["name"], int(it["cost"]), stock_tag, it["desc"]]
		shop_item_btns[i].modulate.a = 0.48 if rem <= 0 else 1.0
	if shop_continue_lbl != null:
		shop_continue_lbl.text = I18n.pick("Continuar hacia Morduk", "Continue toward Morduk") if ch == 2 else I18n.pick("Continuar hacia Rasca", "Continue toward Scratch")
		if ch == 5:
			shop_continue_lbl.text = I18n.pick("Hacia el eclipse","To the eclipse")
		elif ch == 4:
			shop_continue_lbl.text = I18n.pick("Subir al campanario", "Climb the belfry")
		elif ch == 3:
			shop_continue_lbl.text = I18n.pick("Continuar hacia el dique", "Continue toward the dam")


func _on_shop_buy(item_id: String) -> void:
	var hd := Rules.get_hero(hero_id)
	var base_max := int(hd["hp"])
	var res := Expedition.buy_shop_item(exp_state, item_id, base_max)
	if bool(res["ok"]):
		sfx.play_coins()
		gold = int(exp_state.get("gold", gold))
		bonus_dmg = int(exp_state.get("bonus_damage", bonus_dmg))
		hp_max = int(exp_state.get("max_hp", hp_max))
		hp = int(exp_state.get("hp", hp))
		Expedition.save_state(exp_state)
		_refresh_header()
		_refresh_shop()
	else:
		shop_gold_lbl.text = I18n.pick("Oro disponible: %d (%s)", "Available gold: %d (%s)") % [int(exp_state.get("gold", gold)), str(res["reason"])]


func _on_shop_continue() -> void:
	Expedition.complete_node(exp_state, int(exp_state.get("node_index", 0)))
	Expedition.save_state(exp_state)
	shop_panel.visible = false
	_refresh_map()


const Storage = preload("res://scripts/sim/secure_save.gd")
const LAST := "user://resume.json"
var resume_button: Button
var details: Array[Label] = []
var last := {}
var news: RuneDialog
var updated_game := false


func _refresh_title() -> void:
	var casual := CasualSave.new().progress
	var stage := int(level_progress.get("unlocked_until",1))
	var story := I18n.pick("Capítulo %d · Paso %d","Chapter %d · Stop %d") % [exp_state.chapter,int(exp_state.node_index)+1]
	var stage_name := I18n.pick("Nivel %d","Stage %d") % stage
	var casual_name := I18n.pick("Nivel %d","Level %d") % casual.data.en_curso.get("nivel",casual.data.nivel)
	details[0].text = casual_name + I18n.pick(" · %d estrellas"," · %d stars") % casual.total_stars()
	details[1].text = I18n.pick("Aprende a combatir","Learn to fight")
	if exp_state.get("tutorial_done", false):
		details[1].text = I18n.pick("Repetir","Replay")
		if exp_state.has("tutorial_passed"):
			details[1].text = I18n.pick("Completado","Completed") if exp_state.tutorial_passed else I18n.pick("Omitido","Skipped")
	details[2].text = story + " · " + Rules.get_hero(exp_state.hero_id).name
	details[3].text = stage_name + I18n.pick(" · %d estrellas"," · %d stars") % CombatLevels.total_stars(level_progress)
	last = Storage.read(LAST, func(d): return d.get("mode") in ["story","stage","casual"])
	resume_button.visible = not last.is_empty()
	if last.is_empty():
		return
	var caption := "Casual · " + casual_name
	if last.mode == "story":
		caption = Rules.get_hero(exp_state.hero_id).name + " · " + story
	elif last.mode == "stage":
		var hid := str(level_progress.get("hero_id","ulf"))
		caption = Rules.get_hero(hid).name + I18n.pick(" · Combate %d"," · Stage %d") % clampi(int(last.index),1,stage)
	resume_button.text = I18n.pick("Continuar · ","Continue · ") + caption


func _resume_last() -> void:
	if last.mode == "casual":
		get_tree().change_scene_to_file("res://scenes/casual.tscn")
		return
	title_overlay.hide()
	if last.mode == "story":
		_show_cheat_chapter(exp_state)
		if int(last.index) in Expedition.available_node_indices(exp_state):
			_enter_map_node(int(last.index))
	else:
		_apply_hero(str(level_progress.get("hero_id","ulf")))
		_choose_level(clampi(int(last.index),1,int(level_progress.unlocked_until)))


func _news() -> void:
	if is_instance_valid(news):
		return
	news = RuneDialog.new()
	title_overlay.add_child(news)
	news.build(I18n.t("news_title"), I18n.t("news_body"), I18n.t("news_close"))
	news.confirmed.connect(news.queue_free)


func _build_title_overlay() -> void:
	title_overlay = Control.new()
	title_overlay.size = Vector2(W, H)
	title_overlay.visible = false
	overlay_layer.add_child(title_overlay)

	var bg_rect := TextureRect.new()
	bg_rect.size = Vector2(W, H)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/fondos/posada_musgoviejo.png"):
		bg_rect.texture = load("res://assets/fondos/posada_musgoviejo.png")
	bg_rect.modulate = Color(0.55, 0.5, 0.62, 1.0)
	title_overlay.add_child(bg_rect)

	var scrim := ColorRect.new()
	scrim.size = Vector2(W, H)
	scrim.color = Color(0.05, 0.04, 0.09, 0.52)
	title_overlay.add_child(scrim)

	var lang_box := _panel(title_overlay, Vector2(W - 144, 24), Vector2(120, 44), Color(0.12, 0.1, 0.2, 0.92), Color(0.9, 0.74, 0.36), 12, 2)
	var llng := _label(lang_box, I18n.pick("Idioma: ES", "Lang: EN"), Vector2(0, 10), 16, Color(1, 0.94, 0.8), 4)
	llng.add_theme_font_override("font", serif)
	llng.size = Vector2(120, 24)
	llng.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var logo_box := _panel(title_overlay, Vector2(56, 82), Vector2(W - 112, 210), Color(0.09, 0.07, 0.14, 0.84), Color(0.95, 0.78, 0.34), 24, 3)
	var logo_tex := TextureRect.new()
	logo_tex.texture = load("res://assets/marca/logo.png")
	logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_tex.position = Vector2(24, 10)
	logo_tex.size = Vector2(W - 160, 134)
	logo_box.add_child(logo_tex)
	var sub_t := _label(logo_box, I18n.pick("Un match-3 de dados y mazmorras", "A dice & dungeon match-3"), Vector2(0, 154), 22, Color(0.92, 0.9, 0.86), 4)
	sub_t.size = Vector2(W - 112, 36)
	sub_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var casual := _panel(title_overlay, CASUAL_BUTTON.position, CASUAL_BUTTON.size, Color("#352449"), Color("#d6a9fa"), 16, 3)
	var casual_label := _label(casual, I18n.t("casual_title"), Vector2(70, 18), 24, Color.WHITE)
	casual_label.add_theme_font_override("font", serif)
	_menu_icon(casual, "menu_casual")
	var help_btn := _panel(title_overlay, TITLE_HELP_BUTTON.position, TITLE_HELP_BUTTON.size,
		Color(0.14, 0.11, 0.22, 0.94), Color(0.85, 0.68, 0.34), 14, 2)
	var help_lbl := _label(help_btn, "?", Vector2(0, 11), 26, Color(1, 0.9, 0.58), 5)
	help_lbl.add_theme_font_override("font", serif)
	help_lbl.size = Vector2(56, 34)
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var btn_tut := _panel(title_overlay, Vector2(90, 500), Vector2(W - 180, 70), Color(0.24, 0.18, 0.1, 0.96), Color(0.95, 0.78, 0.34), 16, 3)
	_menu_icon(btn_tut, "retrato_cosme")
	var ltut := _label(btn_tut, I18n.pick("Tutorial paso a paso", "Step-by-step Tutorial"), Vector2(0, 18), 24, Color(1, 0.94, 0.8), 5)
	ltut.add_theme_font_override("font", serif)
	ltut.size = Vector2(W - 180, 34)
	ltut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var btn_exp := _panel(title_overlay, Vector2(90, 588), Vector2(W - 180, 70), Color(0.16, 0.24, 0.18, 0.96), Color(0.95, 0.72, 0.25), 16, 3)
	if ResourceLoader.exists("res://assets/ui/menu_historia.png"):
		var iexp := TextureRect.new()
		iexp.texture = load("res://assets/ui/menu_historia.png")
		iexp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		iexp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		iexp.position = Vector2(14, 13)
		iexp.size = Vector2(44, 44)
		btn_exp.add_child(iexp)
	var lexp := _label(btn_exp, I18n.pick("Modo Historia · Expedición", "Story Mode · Expedition"), Vector2(0, 10), 22, Color(1, 0.96, 0.88), 5)
	lexp.add_theme_font_override("font", serif)
	lexp.size = Vector2(W - 180, 30)
	lexp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lexp_sub := _label(btn_exp, I18n.pick("Capítulos 1–3", "Chapters 1–3"), Vector2(0, 40), 13, Color(1, 0.84, 0.34), 3)
	lexp_sub.size = Vector2(W - 180, 22)
	lexp_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var btn_free := _panel(title_overlay, Vector2(90, 676), Vector2(W - 180, 70), Color(0.16, 0.14, 0.24, 0.96), Color(0.68, 0.8, 0.96), 16, 3)
	if ResourceLoader.exists("res://assets/ui/menu_combate.png"):
		var icmb := TextureRect.new()
		icmb.texture = load("res://assets/ui/menu_combate.png")
		icmb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icmb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icmb.position = Vector2(14, 13)
		icmb.size = Vector2(44, 44)
		btn_free.add_child(icmb)
	var lfree := _label(btn_free, I18n.pick("Combate por niveles", "Combat Stages"), Vector2(0, 18), 24, Color(0.94, 0.96, 1.0), 5)
	lfree.add_theme_font_override("font", serif)
	lfree.size = Vector2(W - 180, 34)
	lfree.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	casual_mode_cards.assign([casual, btn_tut, btn_exp, btn_free])
	for label in [casual_label, ltut, lfree]:
		label.position.y = 4
		label.position.x = 0
		label.size.x = 540
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lexp.position.y = 4
	lexp_sub.hide()
	for card in casual_mode_cards:
		var detail := _label(card, "", Vector2(50, 37), 17, RuneUi.CREAM)
		detail.size = Vector2(440, 28)
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		details.append(detail)
	resume_button = _power_button(title_overlay, "", _resume_last)
	resume_button.position = Vector2(90, 313)
	resume_button.size = Vector2(540, 78)
	var news_button := _power_button(title_overlay, I18n.pick("Novedades", "What's new"), _news)
	news_button.position = Vector2(120, 906)
	news_button.size = Vector2(480, 58)
	title_overlay.visibility_changed.connect(_refresh_title)
	_refresh_title()

	var btn_options := _panel(title_overlay, Vector2(120, 764), Vector2(W - 240, 54), RuneUi.BUTTON, RuneUi.BLUE, 14, 2)
	var lrst := _label(btn_options, I18n.t("options"), Vector2(0, 13), 19, Color(1, 0.9, 0.86), 4)
	lrst.add_theme_font_override("font", serif)
	lrst.size = Vector2(W - 240, 28)
	lrst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	if not OS.has_feature("web"):
		var btn_quit := _panel(title_overlay, Vector2(120, 834), Vector2(W - 240, 54), Color(0.15, 0.12, 0.2, 0.94), Color(0.68, 0.62, 0.78), 14, 2)
		var lquit := _label(btn_quit, I18n.pick("Salir del juego", "Quit game"), Vector2(0, 13), 19, Color(0.95, 0.92, 0.96), 4)
		lquit.add_theme_font_override("font", serif)
		lquit.size = Vector2(W - 240, 28)
		lquit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_build_reset_overlay()

	var btn_copy := _panel(title_overlay, Vector2(140, H - 76), Vector2(W - 280, 48), Color(0.08, 0.06, 0.12, 0.85), Color(0.75, 0.64, 0.38, 0.85), 14, 2)
	var lcopy := _label(btn_copy, "(C) GeeseBumps.com 2026", Vector2(0, 11), 19, Color(0.96, 0.88, 0.66), 3)
	lcopy.size = Vector2(W - 280, 28)
	lcopy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# --- Guided Tutorial ----------------------------------------------------------------------------------------

func _build_guide_overlay() -> void:
	guide_overlay = Control.new()
	guide_overlay.size = Vector2(W, H)
	guide_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_overlay.visible = false
	fx_layer.add_child(guide_overlay)

	guide_hl_a = _panel(guide_overlay, Vector2.ZERO, Vector2(80, 80), Color(1, 0.86, 0.3, 0.14), Color(1, 0.88, 0.35), 10, 4)
	guide_hl_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_hl_b = _panel(guide_overlay, Vector2.ZERO, Vector2(80, 80), Color(1, 0.86, 0.3, 0.14), Color(1, 0.88, 0.35), 10, 4)
	guide_hl_b.mouse_filter = Control.MOUSE_FILTER_IGNORE

	guide_arrow = Line2D.new()
	guide_arrow.width = 7.0
	guide_arrow.default_color = Color(1, 0.88, 0.32, 0.96)
	guide_overlay.add_child(guide_arrow)

	guide_arrow_head = Polygon2D.new()
	guide_arrow_head.color = Color(1, 0.88, 0.32, 0.98)
	guide_overlay.add_child(guide_arrow_head)

	guide_pill = _panel(guide_overlay, Vector2(36, BOARD_Y - 14), Vector2(W - 72, 76), Color(0.09, 0.07, 0.14, 0.94), Color(0.95, 0.78, 0.34), 14, 2)
	guide_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_pill_lbl = _label(guide_pill, "", Vector2(12, 4), 15, Color(1, 0.95, 0.84), 3)
	guide_pill_lbl.size = Vector2(W - 96, 68)
	guide_pill_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	guide_skip_btn = _panel(guide_overlay, Vector2(W - 216, RUNES_Y - 50), Vector2(176, 38), Color(0.16, 0.12, 0.22, 0.92), Color(0.8, 0.7, 0.5), 12, 2)
	guide_skip_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lskip := _label(guide_skip_btn, I18n.pick("Saltar tutorial", "Skip tutorial"), Vector2(0, 7), 16, Color(0.95, 0.9, 0.8), 3)
	lskip.size = Vector2(176, 26)
	lskip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	tut_card_dim = ColorRect.new()
	tut_card_dim.size = Vector2(W, H)
	tut_card_dim.color = Color(0.03, 0.02, 0.07, 0.72)
	tut_card_dim.visible = false
	overlay_layer.add_child(tut_card_dim)

	tut_card_panel = _panel(overlay_layer, Vector2(44, 210), Vector2(W - 88, 560), Color(0.1, 0.08, 0.16, 0.97), Color(0.95, 0.78, 0.34), 20, 3)
	tut_card_panel.visible = false
	tut_card_title = _label(tut_card_panel, "", Vector2(24, 24), 28, Color(1, 0.9, 0.56), 5)
	tut_card_title.add_theme_font_override("font", serif)
	tut_card_title.size = Vector2(W - 136, 44)
	tut_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	tut_card_body = _label(tut_card_panel, "", Vector2(28, 84), 19, Color(0.96, 0.94, 0.88), 3)
	RuneUi.reading_label(tut_card_body)
	tut_card_body.size = Vector2(W - 144, 360)
	tut_card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_card_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	tut_card_btn_ok = _panel(tut_card_panel, Vector2(64, 468), Vector2(W - 216, 60), Color(0.24, 0.18, 0.1, 0.98), Color(0.95, 0.78, 0.34), 14, 3)
	tut_card_btn_ok_lbl = _label(tut_card_btn_ok, I18n.pick("Continuar", "Continue"), Vector2(0, 15), 22, Color(1, 0.95, 0.82), 4)
	tut_card_btn_ok_lbl.add_theme_font_override("font", serif)
	tut_card_btn_ok_lbl.size = Vector2(W - 216, 32)
	tut_card_btn_ok_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	tut_card_btn_skip = _panel(tut_card_panel, Vector2(144, 538), Vector2(W - 376, 42), Color(0.14, 0.11, 0.2, 0.92), Color(0.75, 0.65, 0.48), 12, 2)
	tut_card_btn_skip.visible = false
	var ltskip := _label(tut_card_btn_skip, I18n.pick("Saltar tutorial", "Skip tutorial"), Vector2(0, 9), 17, Color(0.92, 0.88, 0.8), 3)
	ltskip.size = Vector2(W - 376, 26)
	ltskip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _show_tut_card(title_txt: String, paragraphs: Array, is_intro := false) -> void:
	var joined := ""
	for pi in paragraphs.size():
		if pi > 0:
			joined += "\n\n"
		joined += _format_guide_text(str(paragraphs[pi]))
	tut_card_is_intro = is_intro
	tut_card_title.text = _format_guide_text(title_txt)
	tut_card_body.text = joined
	tut_card_btn_ok_lbl.text = I18n.pick("Empezar tutorial", "Start tutorial") if is_intro else I18n.pick("Continuar", "Continue")
	tut_card_btn_skip.visible = is_intro
	var extra := maxf(0,tut_card_body.get_minimum_size().y - 360)
	tut_card_btn_ok.position.y = 468 + extra
	tut_card_btn_skip.position.y = 538 + extra
	tut_card_panel.size.y = (602 if is_intro else 554) + extra
	tut_card_panel.position.y = minf(210, H - tut_card_panel.size.y - 20)
	tut_card_dim.visible = true
	tut_card_panel.visible = true


func _hide_tut_card() -> void:
	if tut_card_dim != null:
		tut_card_dim.visible = false
	if tut_card_panel != null:
		tut_card_panel.visible = false
	tut_card_is_intro = false


func _start_tutorial_intro() -> void:
	level_mode = false
	expedition_active = false
	_update_moves_badge()
	if dialogue_panel != null:
		dialogue_panel.visible = false
	if levels_overlay != null:
		levels_overlay.visible = false
	if selector_overlay != null:
		selector_overlay.visible = false
	if pause_panel != null:
		_open_pause(false)
	var intro_data := BoardShapes.tutorial_intro()
	if intro_data.is_empty():
		_start_tutorial_step(1)
		return
	_show_tut_card(str(intro_data.get("titulo", I18n.pick("Bienvenido a Rune & Roll", "Welcome to Rune & Roll"))), intro_data.get("parrafos", []), true)


func _on_tut_card_ok() -> void:
	var was_intro := tut_card_is_intro
	_hide_tut_card()
	if was_intro:
		_start_tutorial_step(1)
	elif tutorial_active:
		_advance_guide()


func _on_tut_card_skip() -> void:
	_hide_tut_card()
	_skip_tutorial()


func _start_tutorial_step(step_num: int) -> void:
	var step_data := BoardShapes.tutorial_step(step_num)
	if step_data.is_empty():
		return
	tutorial_active = true
	tutorial_step = step_num
	retry_losses = 0
	expedition_active = false
	level_mode = false
	_update_moves_badge()
	if dialogue_panel != null:
		dialogue_panel.visible = false
	if levels_overlay != null:
		levels_overlay.visible = false
	if selector_overlay != null:
		selector_overlay.visible = false
	if pause_panel != null:
		_open_pause(false)
	if map_overlay != null:
		map_overlay.visible = false
	if title_overlay != null:
		title_overlay.visible = false
	quiet_mode = true
	_refresh_pause_labels()
	wave = step_num
	var st := BoardShapes.tutorial_step(step_num)
	var tr: Array = st.get("enemigos", ["goblin"])
	n_enemies = maxi(1, tr.size())
	var hd := Rules.get_hero(hero_id)
	if step_num == 1:
		xp = 0
		hero_level = 1
		pending_levelup = 0
		bonus_atk = 0
		bonus_dmg = 0
		extra_attack = false
		subclass_rune = {}
		ultimate_rune = {}
		hp_max = int(hd["hp"])
	hp = hp_max
	temp_hp = 0
	guard = 0
	guard_bubble.hide()
	dying = false
	death_successes = 0
	death_failures = 0
	if death_box != null:
		death_box.visible = false
	if arena_dim != null:
		arena_dim.visible = false
	mana = int(step_data.get("mana_inicial", 1))
	if step_data.has("xp_inicial"):
		xp = int(step_data["xp_inicial"])
		hero_level = 1
		pending_levelup = 0
	guide_steps = step_data.get("guia", []).duplicate(true)
	guide_idx = 0
	bomb_guide_from = Vector2i(-1, -1)
	bomb_guide_to = Vector2i(-1, -1)
	tut_card_bomb_dropped = false
	_hide_tut_card()
	_apply_board_shape(str(step_data.get("forma", "mini5")), int(step_data.get("colores", 4)), step_data.get("preset", []))
	_spawn_wave()
	if bool(step_data.get("empieza_moribundo", false)):
		hp = 0
		dying = true
		death_successes = 1
		death_failures = 1
		death_timer = 999.0
		if arena_dim != null:
			arena_dim.visible = true
		if death_box != null:
			death_box.visible = true
			_refresh_death_pips()
	_refresh_header()
	_record_roll("Tutorial %d/%d: %s" % [step_num, BoardShapes.tutorial_steps().size(), str(step_data.get("titulo", ""))])
	_refresh_guide_overlay()


func _clamp_tutorial_lethal(foe: Combatant, dmg: int) -> int:
	# Never let the setup move of a multi-part tutorial step kill the last enemy before testing the forged power-up/rune.
	if tutorial_active and guide_idx < guide_steps.size() - 1:
		var others_alive := 0
		for e in enemies:
			if e != foe and e.hp > 0:
				others_alive += 1
		if others_alive == 0 and foe.hp - dmg <= 0:
			return maxi(0, foe.hp - 1)
	return dmg


func _format_guide_text(raw: String) -> String:
	var hd := Rules.get_hero(hero_id)
	var rlist: Array = hd.get("runes", [])
	var r_txts := ["", ""]
	for ri in mini(2, rlist.size()):
		var r: Dictionary = rlist[ri]
		var cost_i := int(r.get("cost", 0))
		var cost_str := I18n.pick("Gratis", "Free") if cost_i <= 0 else ("%d %s" % [cost_i, I18n.pick("Maná", "Mana")])
		r_txts[ri] = "%s (%s: %s)" % [str(r["name"]), cost_str, str(r["desc"])]
	return raw.replace("{heroe}", str(hd.get("name", hero_id))).replace("{runa1}", r_txts[0]).replace("{runa2}", r_txts[1])


func _current_guide_targets() -> Array:
	if not tutorial_active or guide_idx >= guide_steps.size():
		return []
	var st: Dictionary = guide_steps[guide_idx]
	if bool(st.get("tarjeta", false)):
		return ["card"]
	if bool(st.get("desactivar_bomba", false)):
		if bomb_guide_from.x >= 0 and bomb_guide_to.x >= 0 and active_cells.has(bomb_guide_from) and active_cells.has(bomb_guide_to):
			return ["swap", bomb_guide_from, bomb_guide_to]
		return []
	if st.has("runa"):
		return ["rune", int(st["runa"])]
	if st.has("toca") or st.has("tocar"):
		var t_raw: Variant = st.get("toca", st.get("tocar"))
		if typeof(t_raw) == TYPE_STRING and str(t_raw) == "nuevo":
			if last_special_cell.x >= 0 and specials.has(last_special_cell):
				return ["tap", last_special_cell]
			for sc in specials.keys():
				return ["tap", sc]
			return []
		if t_raw is Array and t_raw.size() >= 2:
			return ["tap", Vector2i(int(t_raw[0]), int(t_raw[1]))]
		return []
	var de_raw: Variant = st.get("de", [])
	var a_raw: Variant = st.get("a", [])
	var from_c := Vector2i(-1, -1)
	if typeof(de_raw) == TYPE_STRING and str(de_raw) == "nuevo":
		if last_special_cell.x >= 0 and specials.has(last_special_cell):
			from_c = last_special_cell
		else:
			for sc in specials.keys():
				from_c = sc
				break
	elif de_raw is Array and de_raw.size() >= 2:
		from_c = Vector2i(int(de_raw[0]), int(de_raw[1]))
	if from_c.x < 0:
		return []
	var to_c := Vector2i(-1, -1)
	if typeof(a_raw) == TYPE_STRING and str(a_raw) == "abajo":
		var down := from_c + Vector2i(0, 1)
		if active_cells.has(down):
			to_c = down
		else:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				if active_cells.has(from_c + d):
					to_c = from_c + d
					break
	elif a_raw is Array and a_raw.size() >= 2:
		to_c = Vector2i(int(a_raw[0]), int(a_raw[1]))
	if to_c.x < 0:
		return []
	return ["swap", from_c, to_c]


func _guide_allows_swap(a: Vector2i, b: Vector2i) -> bool:
	var tgt := _current_guide_targets()
	if tgt.is_empty():
		return true
	if tgt[0] != "swap":
		return false
	return (a == tgt[1] and b == tgt[2]) or (a == tgt[2] and b == tgt[1])


func _guide_allows_special_tap(c: Vector2i) -> bool:
	var tgt := _current_guide_targets()
	if tgt.is_empty():
		return true
	return str(tgt[0]) == "tap" and c == tgt[1]


func _guide_allows_rune(slot: int) -> bool:
	var tgt := _current_guide_targets()
	if tgt.is_empty():
		return true
	return str(tgt[0]) == "rune" and int(tgt[1]) == slot


func _guide_expects_rune(slot: int) -> bool:
	var tgt := _current_guide_targets()
	return not tgt.is_empty() and str(tgt[0]) == "rune" and int(tgt[1]) == slot


func _advance_guide() -> void:
	if not tutorial_active or guide_idx >= guide_steps.size():
		return
	guide_idx += 1
	_refresh_guide_overlay()


func _skip_tutorial() -> void:
	tutorial_active = false
	guide_steps.clear()
	guide_idx = 0
	if guide_overlay != null:
		guide_overlay.visible = false
	exp_state["tutorial_passed"] = exp_state.get("tutorial_passed",false)
	exp_state["tutorial_done"] = true
	Expedition.save_state(exp_state)
	_open_map(true)


func _refresh_guide_overlay() -> void:
	if guide_overlay == null:
		return
	for d in guide_dim_rects:
		if is_instance_valid(d):
			d.queue_free()
	guide_dim_rects.clear()
	if not tutorial_active:
		guide_overlay.visible = false
		return
	var step_data := BoardShapes.tutorial_step(tutorial_step)
	var total_steps := BoardShapes.tutorial_steps().size()
	guide_overlay.visible = true
	if busy or celebrating:
		guide_hl_a.visible = false
		guide_hl_b.visible = false
		guide_arrow.visible = false
		guide_arrow_head.visible = false


		if celebrating:
			guide_pill_lbl.text = I18n.pick("¡Paso %d/%d completado!", "Step %d/%d complete!") % [tutorial_step, total_steps]
		elif tutorial_step <= 2:
			guide_pill_lbl.text = I18n.pick("Resolviendo jugada… El tablero se oscurece hasta que no queden grupos de 3.", "Resolving move… The board dims until no 3-matches remain.")
		else:
			guide_pill_lbl.text = I18n.pick("Resolviendo jugada… Espera a que terminen todas las cascadas.", "Resolving move… Wait for all cascades to finish.")
		return
	while guide_idx < guide_steps.size() and _current_guide_targets().is_empty():
		guide_idx += 1
	if guide_idx >= guide_steps.size():
		guide_hl_a.visible = false
		guide_hl_b.visible = false
		guide_arrow.visible = false
		guide_arrow_head.visible = false


		var free_txt := _format_guide_text(str(step_data.get("texto_libre", "")))
		if free_txt == "":
			free_txt = I18n.pick("%s. ¡Derrota al enemigo para continuar!", "%s. Defeat the enemy to continue!") % str(step_data.get("titulo", ""))
		guide_pill_lbl.text = I18n.pick("Paso %d/%d: %s", "Step %d/%d: %s") % [tutorial_step, total_steps, free_txt]
		return

	var st: Dictionary = guide_steps[guide_idx]
	if bool(st.get("tarjeta", false)):
		guide_hl_a.visible = false
		guide_hl_b.visible = false
		guide_arrow.visible = false
		guide_arrow_head.visible = false


		guide_pill_lbl.text = I18n.pick("Paso %d/%d: %s", "Step %d/%d: %s") % [tutorial_step, total_steps, str(st.get("titulo", step_data.get("titulo", "")))]
		if bool(st.get("soltar_bomba", false)) and not tut_card_bomb_dropped:
			tut_card_bomb_dropped = true
			_setup_tutorial_bomb()
		if tut_card_panel != null and not tut_card_panel.visible:
			_show_tut_card(str(st.get("titulo", step_data.get("titulo", ""))), st.get("parrafos", []), false)
		return
	guide_pill_lbl.text = I18n.pick("Paso %d/%d: %s", "Step %d/%d: %s") % [tutorial_step, total_steps, _format_guide_text(str(st.get("texto", step_data.get("titulo", ""))))]
	var tgt := _current_guide_targets()
	var is_rune_tgt: bool = not tgt.is_empty() and str(tgt[0]) == "rune"
	var keep := {}
	if not is_rune_tgt:
		if tgt.size() >= 2:
			keep[tgt[1]] = true
		if tgt.size() >= 3:
			keep[tgt[2]] = true

	if not tgt.is_empty():
		for c in active_cells.keys():
			if keep.has(c):
				continue
			var dim := ColorRect.new()
			dim.position = Vector2(board_ox + c.x * cell_px, board_oy + c.y * cell_px)
			dim.size = Vector2(cell_px, cell_px)
			dim.color = Color(0.03, 0.02, 0.07, 0.56)
			dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			guide_overlay.add_child(dim)
			guide_overlay.move_child(dim, 0)
			guide_dim_rects.append(dim)

	if is_rune_tgt:
		var rslot: int = int(tgt[1])
		guide_hl_a.visible = true
		guide_hl_a.position = Vector2(BOARD_X + rslot * 164.0 - 4, RUNES_Y - 4)
		guide_hl_a.size = Vector2(160, 80)
		guide_hl_b.visible = false
		guide_arrow.visible = false
		guide_arrow_head.visible = false


		return

	if tgt.size() >= 2:
		var ca: Vector2i = tgt[1]
		guide_hl_a.visible = true
		guide_hl_a.position = Vector2(board_ox, board_oy) + Vector2(ca) * cell_px + Vector2(2, 2)
		guide_hl_a.size = Vector2(cell_px - 4, cell_px - 4)
	else:
		guide_hl_a.visible = false

	if tgt.size() >= 3:
		var cb: Vector2i = tgt[2]
		guide_hl_b.visible = true
		guide_hl_b.position = Vector2(board_ox, board_oy) + Vector2(cb) * cell_px + Vector2(2, 2)
		guide_hl_b.size = Vector2(cell_px - 4, cell_px - 4)
		var pa := _cell_centre(tgt[1])
		var pb := _cell_centre(cb)
		var dir := (pb - pa).normalized()
		var tip := pb - dir * (cell_px * 0.18)
		var base := pa + dir * (cell_px * 0.18)
		guide_arrow.visible = true
		guide_arrow.points = PackedVector2Array([base, tip - dir * 12.0])
		var perp := Vector2(-dir.y, dir.x)
		guide_arrow_head.visible = true
		guide_arrow_head.polygon = PackedVector2Array([tip, tip - dir * 18.0 + perp * 11.0, tip - dir * 18.0 - perp * 11.0])
	else:
		guide_hl_b.visible = false
		guide_arrow.visible = false
		guide_arrow_head.visible = false


# --- Candy Crush Procedural Levels Mode ---------------------------------------------------------------------

func _apply_single_hazard(kind: String) -> void:
	var candidates: Array[Vector2i] = []
	for c in gems.keys():
		if not traps.has(c) and not bombs.has(c) and not specials.has(c) and not _river_claims(c):
			candidates.append(c)
	if candidates.is_empty():
		return
	var pick: Vector2i = candidates[rng.randi() % candidates.size()]
	traps[pick] = _make_trap_entry(pick, kind)
	if kind == "podredumbre":
		_maybe_show_cursed_tip()


func _maybe_show_cursed_tip() -> void:
	if capture_path != "" or cursed_tip_shown or river_practice:
		return
	if bool(level_progress.get("seen_cursed_tip", false)) or bool(exp_state.get("seen_cursed_tip", false)):
		cursed_tip_shown = true
		return
	cursed_tip_shown = true
	level_progress["seen_cursed_tip"] = true
	if level_mode:
		CombatLevels.save_progress(level_progress)
	exp_state["seen_cursed_tip"] = true
	if expedition_active:
		Expedition.save_state(exp_state)
	_show_tut_card(
		I18n.pick("¡Gemas malditas!", "Cursed Gems!"),
		[
			I18n.t("guide_curse"),
			I18n.t("guide_curse_action"),
			I18n.pick("Recuerda: Mantén pulsado sobre cualquier gema, peligro, poder o enemigo si tienes alguna duda.", "Remember: Press and hold any gem, hazard, power, or enemy whenever you have a question."),
		],
		false
	)


func _update_moves_badge() -> void:
	if moves_badge == null or moves_label == null:
		return
	moves_badge.visible = level_mode
	if not level_mode:
		return
	moves_label.text = I18n.pick("Mov: %d", "Moves: %d") % moves_left
	var col := Color(1, 0.94, 0.75)
	if moves_left <= 2:
		col = Color(1.0, 0.42, 0.38)
	elif moves_left <= 5:
		col = Color(1.0, 0.78, 0.32)
	moves_label.add_theme_color_override("font_color", col)


func _build_levels_overlay() -> void:
	levels_overlay = Control.new()
	levels_overlay.size = Vector2(W, H)
	levels_overlay.visible = false
	overlay_layer.add_child(levels_overlay)

	var bg := ColorRect.new()
	bg.size = Vector2(W, H)
	bg.color = Color(0.06, 0.05, 0.11, 0.96)
	levels_overlay.add_child(bg)

	levels_title_lbl = _label(levels_overlay, I18n.pick("Combate por niveles", "Combat Stages"), Vector2(28, 24), 28, Color(1, 0.9, 0.52), 5)
	levels_title_lbl.add_theme_font_override("font", serif)
	levels_stars_lbl = _label(levels_overlay, "★ 0", Vector2(W - 180, 28), 24, Color(1, 0.86, 0.34), 4)
	levels_stars_lbl.size = Vector2(152, 34)
	levels_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var hero_badge := _panel(levels_overlay, Vector2(28, 86), Vector2(W - 56, 62), Color(0.15, 0.12, 0.24), Color(0.85, 0.68, 0.34), 14, 2)
	levels_hero_portrait = TextureRect.new()
	levels_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	levels_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	levels_hero_portrait.position = Vector2(8, 7)
	levels_hero_portrait.size = Vector2(48, 48)
	hero_badge.add_child(levels_hero_portrait)
	levels_hero_lbl = _label(hero_badge, "", Vector2(68, 16), 21, Color(1, 0.95, 0.85), 4)
	levels_hero_lbl.add_theme_font_override("font", serif)
	var chg_lbl := _label(hero_badge, I18n.pick("Cambiar héroe ▸", "Switch hero ▸"), Vector2(W - 56 - 210, 18), 16, Color(1, 0.84, 0.38), 3)
	chg_lbl.size = Vector2(194, 26)
	chg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var league := _panel(levels_overlay,Vector2(128,160),Vector2(464,46),Color("17354a"),Color("8fded9"),12,2)
	league_label = _label(league,"",Vector2(0,9),19,Color("beffef"),2)
	league_label.size = Vector2(464,28)
	league_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	league_rivals.clear()
	var prev_b := _panel(levels_overlay, Vector2(28, 160), Vector2(88, 46), Color(0.16, 0.13, 0.24), Color(0.75, 0.65, 0.42), 12, 2)
	var lp := _label(prev_b, "< Ep.", Vector2(0, 10), 18, Color(1, 0.92, 0.7), 3)
	lp.size = Vector2(88, 26)
	lp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var next_b := _panel(levels_overlay, Vector2(W - 116, 160), Vector2(88, 46), Color(0.16, 0.13, 0.24), Color(0.75, 0.65, 0.42), 12, 2)
	var ln := _label(next_b, "Ep. >", Vector2(0, 10), 18, Color(1, 0.92, 0.7), 3)
	ln.size = Vector2(88, 26)
	ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	levels_cards.clear()
	levels_card_nums.clear()
	levels_card_tags.clear()
	levels_card_stars.clear()
	for idx in 10:
		var col := idx % 2
		var row := idx / 2
		var rx := 28.0 + col * 336.0
		var ry := 228.0 + row * 172.0
		var card := _panel(levels_overlay, Vector2(rx, ry), Vector2(326, 156), Color(0.14, 0.11, 0.22), Color(0.65, 0.55, 0.35), 16, 3)
		var lnum := _label(card, "Nivel 9", Vector2(16, 14), 24, Color(1, 0.94, 0.8), 4)
		lnum.add_theme_font_override("font", serif)
		var ltag := _label(card, "Respiro · 14 mov.", Vector2(16, 56), 17, Color(0.84, 0.88, 0.94), 3)
		var lstar := _label(card, "☆☆☆", Vector2(16, 98), 26, Color(1, 0.85, 0.32), 4)
		levels_overlay.add_child(card) if card.get_parent() != levels_overlay else null
		levels_cards.append(card)
		levels_card_nums.append(lnum)
		levels_card_tags.append(ltag)
		levels_card_stars.append(lstar)
		var rival := _label(card,"",Vector2(113,105),16,Color("9ce7de"),2)
		rival.size = Vector2(196,30)
		rival.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rival.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		league_rivals.append(rival)

	var lhw := (W - 72) * 0.5
	var shop_b := _panel(levels_overlay, Vector2(28, H - 84), Vector2(lhw, 52), Color(0.11, 0.09, 0.16, 0.9), Color(0.45, 0.4, 0.32), 14, 1)
	if ResourceLoader.exists("res://assets/ui/menu_tienda.png"):
		var ishp := TextureRect.new()
		ishp.texture = load("res://assets/ui/menu_tienda.png")
		ishp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ishp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ishp.position = Vector2(10, 8)
		ishp.size = Vector2(36, 36)
		shop_b.add_child(ishp)
	levels_shop_btn_lbl = _label(shop_b, I18n.pick("Oro: %d · Tienda tras jefe", "Gold: %d · Shop after boss") % 0, Vector2(34, 15), 15, Color(0.92, 0.84, 0.62), 3)
	levels_shop_btn_lbl.size = Vector2(lhw - 42, 24)
	levels_shop_btn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var back_b := _panel(levels_overlay, Vector2(44 + lhw, H - 84), Vector2(lhw, 52), Color(0.2, 0.14, 0.22), Color(0.85, 0.68, 0.4), 14, 2)
	var lb := _label(back_b, I18n.pick("Volver a portada", "Back to title"), Vector2(0, 13), 20, Color(1, 0.94, 0.84), 4)
	lb.size = Vector2(lhw, 28)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_build_levels_shop_overlay()

	level_result_dim = ColorRect.new()
	level_result_dim.size = Vector2(W, H)
	level_result_dim.color = Color(0.03, 0.02, 0.06, 0.72)
	level_result_dim.visible = false
	overlay_layer.add_child(level_result_dim)

	level_result_panel = _panel(overlay_layer, Vector2(70, BOARD_Y + 80), Vector2(W - 140, 310), Color(0.11, 0.08, 0.17, 0.98), Color(0.95, 0.78, 0.34), 20, 3)
	level_result_panel.visible = false
	level_result_title = _label(level_result_panel, "¡Nivel completado!", Vector2(20, 24), 28, Color(1, 0.9, 0.54), 5)
	level_result_title.add_theme_font_override("font", serif)
	level_result_title.size = Vector2(W - 180, 40)
	level_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	level_result_stars = _label(level_result_panel, "★★★", Vector2(20, 78), 46, Color(1, 0.86, 0.32), 6)
	level_result_stars.size = Vector2(W - 180, 62)
	level_result_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	level_result_info = _label(level_result_panel, "", Vector2(20, 152), 18, Color(0.9, 0.9, 0.92), 3)
	level_result_info.size = Vector2(W - 180, 54)
	level_result_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_result_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var bw := (W - 188) * 0.5 - 8
	var btn_next := _panel(level_result_panel, Vector2(24, 224), Vector2(bw, 56), Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58), 14, 2)
	level_result_next_lbl = _label(btn_next, I18n.pick("Siguiente nivel", "Next stage"), Vector2(0, 15), 20, Color(1, 0.96, 0.88), 4)
	level_result_next_lbl.size = Vector2(bw, 28)
	level_result_next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var btn_map := _panel(level_result_panel, Vector2(24 + bw + 16, 224), Vector2(bw, 56), Color(0.16, 0.14, 0.26), Color(0.7, 0.8, 0.95), 14, 2)
	var lmp := _label(btn_map, I18n.pick("Mapa de niveles", "Stage map"), Vector2(0, 15), 20, Color(0.94, 0.96, 1.0), 4)
	lmp.size = Vector2(bw, 28)
	lmp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _open_levels(show_it: bool) -> void:
	if levels_overlay == null:
		return
	if show_it:
		var return_to_practice := river_practice
		river_practice = false
		sfx.play_menu_music()
		var unlocked_until := int(level_progress.get("unlocked_until", CombatLevels.FIRST_PROCEDURAL))
		levels_ep = CombatLevels.episode_index(current_level_num if return_to_practice else unlocked_until)
		_refresh_levels_overlay()
	levels_overlay.visible = show_it


func _league_traits() -> Array:
	var personal := {
		"ulf":I18n.pick("Ulf · +1 de daño","Ulf · +1 damage"),
		"hildur":I18n.pick("Hildur · +1 de defensa","Hildur · +1 defense"),
		"theobald":I18n.pick("Theobald · +2 de maná","Theobald · +2 mana"),
		"elowen":I18n.pick("Elowen · +2 movimientos","Elowen · +2 moves")}
	return [personal[hero_id], I18n.pick("Reserva · +6 de vida","Reserve · +6 health"),
		I18n.pick("Anticipo · +3 movimientos","Head start · +3 moves")]


func _league_choice() -> int:
	var rank := CombatLevels.league_rank(level_progress)
	return clampi(int(level_progress.get("league_" + hero_id,0)),0,rank - 1) if rank else -1


func _pick_trait(index: int) -> void:
	if index < 0 or index >= CombatLevels.league_rank(level_progress):
		return
	var next := level_progress.duplicate(true)
	next["league_" + hero_id] = index
	if not CombatLevels.save_progress(next):
		power_title.text = I18n.pick("No se pudo guardar. Inténtalo otra vez.","Could not save. Try again.")
		return
	level_progress = next
	_close_power_dialog()
	_refresh_levels_overlay()


func _show_league() -> void:
	var body := _new_power_dialog(I18n.pick("Ventajas de Combate · %d estrellas","Combat perks · %d stars") % CombatLevels.total_stars(level_progress))
	body.add_child(RuneUi.label_text(I18n.t("league_about"),19,RuneUi.CREAM))
	body.add_child(RuneUi.label_text(I18n.t("league_choice"),19,Color("afead9")))
	var traits := _league_traits()
	for i in traits.size():
		var choice: int = i
		if i >= CombatLevels.league_rank(level_progress):
			body.add_child(RuneUi.label_text("%d ★   %s" % [[3,12,30][i],traits[i]],21,Color.WHEAT))
		else:
			var prefix := I18n.pick("Activa · ","Active · ") if _league_choice() == i else ""
			_power_button(body,prefix + traits[i],func(): _pick_trait(choice))
	body.add_child(RuneUi.label_text(I18n.pick("Desde el nivel 3","From stage 3"),22,Color.GOLD))
	body.add_child(RuneUi.label_text(I18n.t("guide_contract"),19,Color.WHITE))
	body.add_child(RuneUi.label_text(I18n.t("guide_stage"),22,RuneUi.GOLD,true))
	body.add_child(RuneUi.label_text(I18n.t("league_star_example"),19,RuneUi.CREAM))
	body.add_child(RuneUi.label_text(I18n.t("league_progress"),19,RuneUi.CREAM))
	for pair in [[11,"rook"],[31,"bishop"],[80,"queen"]]:
		var rival := Rules.get_enemy(pair[1])
		body.add_child(RuneUi.label_text("%d · %s — %s" % [pair[0],rival.name,rival.desc],18,Color("a7ede2")))


func _apply_league_trait() -> void:
	match _league_choice():
		0:
			match hero_id:
				"ulf": bonus_dmg += 1
				"hildur": bonus_ac += 1
				"theobald": mana = mini(max_mana,mana + 2)
				"elowen": moves_max += 2
		1:
			hp_max += 6
			hp = hp_max
		2:
			moves_max += 3
	moves_left = moves_max


func _refresh_levels_overlay() -> void:
	var choice := _league_choice()
	league_label.text = I18n.t("league_label") + " ▸" if choice < 0 else I18n.pick("Ventaja · %s ▸","Perk · %s ▸") % _league_traits()[choice]
	levels_title_lbl.text = "Ep. %d: %s" % [levels_ep + 1, CombatLevels.episode_name(levels_ep)]
	levels_stars_lbl.text = "★ %d" % CombatLevels.total_stars(level_progress)
	var hd := Rules.get_hero(hero_id)
	if levels_hero_portrait != null:
		levels_hero_portrait.texture = load("res://assets/ui/retrato_%s.png" % hero_id)
	if levels_hero_lbl != null:
		var hprog := CombatLevels.get_hero_progress(level_progress, hero_id)
		var h_lvl := int(hprog["level"])
		var h_xp := int(hprog["xp"])
		var next_xp := CombatLevels.next_level_xp(h_lvl)
		if next_xp > 0:
			levels_hero_lbl.text = I18n.pick("%s · Nv. %d (%d/%d PX)", "%s · Lv. %d (%d/%d XP)") % [hd["name"], h_lvl, h_xp, next_xp]
		else:
			levels_hero_lbl.text = I18n.pick("%s · Nv. %d (Máx.)", "%s · Lv. %d (Max)") % [hd["name"], h_lvl]
	if levels_shop_btn_lbl != null:
		levels_shop_btn_lbl.text = I18n.pick("Oro: %d · Tienda tras jefe", "Gold: %d · Shop after boss") % int(level_progress.get("gold", 0))

	var unlocked_until := int(level_progress.get("unlocked_until", CombatLevels.FIRST_PROCEDURAL))
	var stars_dict: Dictionary = level_progress.get("stars", {})
	var tag_names := {
		"respiro": I18n.pick("Respiro", "Breather"),
		"normal": I18n.pick("Normal", "Standard"),
		"dificil": I18n.pick("Difícil", "Hard"),
		"jefe": I18n.pick("Jefe Rasca", "Boss Scratch"),
	}
	var tag_cols := {
		"respiro": Color(0.42, 0.85, 0.56),
		"normal": Color(0.55, 0.72, 0.95),
		"dificil": Color(0.95, 0.58, 0.28),
		"jefe": Color(0.95, 0.34, 0.34),
	}
	for idx in 10:
		var lvl_n := CombatLevels.FIRST_PROCEDURAL + levels_ep * CombatLevels.EPISODE + idx
		var def := CombatLevels.generate(lvl_n)
		var locked := lvl_n > unlocked_until
		var t := str(def["tag"])
		var boss_tag_label: String = str(tag_names.get(t, t))
		if t == "jefe":
			var l_en: Array = def.get("enemies", [])
			var boss_eid := str(l_en[0]["id"]) if not l_en.is_empty() else "rasca"
			var bname := str(Rules.get_enemy(boss_eid)["name"]).replace(" (Jefe)", "").replace(" (Boss)", "")
			boss_tag_label = I18n.pick("Jefe: %s", "Boss: %s") % bname
		var sb: StyleBoxFlat = levels_cards[idx].get_theme_stylebox("panel")
		sb.border_color = Color(0.32, 0.3, 0.38) if locked else tag_cols.get(t, Color(0.7, 0.7, 0.8))
		sb.bg_color = Color(0.1, 0.08, 0.14, 0.8) if locked else Color(0.16, 0.13, 0.25, 0.96)
		levels_card_nums[idx].text = I18n.pick("Nivel %d", "Stage %d") % lvl_n
		levels_card_nums[idx].modulate.a = 0.45 if locked else 1.0
		levels_card_tags[idx].text = I18n.pick("Bloqueado", "Locked") if locked else ("%s · %d %s · %s" % [boss_tag_label, int(def["moves"]), I18n.pick("mov", "moves"), BoardShapes.shape_label(str(def["shape"]))])
		levels_card_tags[idx].modulate.a = 0.45 if locked else 1.0
		var earned := int(stars_dict.get(str(lvl_n), 0))
		var st_txt := ""
		for s in 3:
			st_txt += "★" if s < earned else "☆"
		levels_card_stars[idx].text = st_txt
		league_rivals[idx].text = str(Rules.get_enemy(def.enemies[0].id).name)
		league_rivals[idx].modulate.a = 0.55 if locked else 1.0
		levels_card_stars[idx].modulate.a = 0.25 if locked else 1.0


var river_practice := false


func _choose_level(n: int) -> void:
	_open_levels(false)
	river_practice = false
	_with_loading(func(): _start_procedural_level(n))

func _start_procedural_level(n: int) -> void:
	if not river_practice:
		Storage._replace(LAST, JSON.stringify({"mode":"stage","index":n}))
	_clear_death_saves()
	cosme_dim.hide()
	cosme_panel.hide()
	tutorial_active = false
	expedition_active = false
	last_expedition_mode = false
	if guide_overlay != null:
		guide_overlay.visible = false
	level_mode = true
	current_level_num = maxi(CombatLevels.FIRST_PROCEDURAL, n)
	current_level_def = CombatLevels.generate(current_level_num)
	if CombatLevels.RIVER_STAGES.has(current_level_num) or CombatLevels.COURT.has(current_level_num):
		rng.seed = CombatLevels.level_seed(current_level_num)
	var sh: Dictionary = level_progress.get("shop", CombatLevels.default_shop())
	gold = int(level_progress.get("gold", 0))
	moves_max = int(current_level_def["moves"]) + int(sh.get("bonus_moves", 0))
	moves_left = moves_max
	quiet_mode = true
	_refresh_pause_labels()
	wave = current_level_num
	var progress := level_progress.duplicate(true) if river_practice else level_progress
	var hprog := CombatLevels.get_hero_progress(progress, hero_id)
	hero_level = int(hprog["level"])
	xp = int(hprog["xp"])
	pending_levelup = 0
	var hd := Rules.get_hero(hero_id)
	hp_max = int(hd["hp"]) + int(hprog["bonus_hp"]) + int(sh.get("bonus_hp", 0))
	hp = hp_max
	temp_hp = 0
	guard = 0
	guard_bubble.hide()
	mana = mini(max_mana, 2 + int(sh.get("bonus_mana", 0)))
	bonus_atk = int(hprog["bonus_atk"])
	bonus_dmg = int(hprog["bonus_dmg"]) + int(sh.get("bonus_dmg", 0))
	bonus_ac = int(hprog["bonus_ac"])
	if not river_practice:
		_apply_league_trait()
	extra_attack = bool(hprog["extra_attack"])
	hero_subclass = str(hprog["subclass"])
	subclass_rune = {}
	if hero_subclass != "":
		for sub in Rules.get_subclasses(hero_id):
			if str(sub["id"]) == hero_subclass:
				subclass_rune = sub["rune"]
				break
	ultimate_rune = Rules.get_ultimate_rune(hero_id, hero_subclass) if hero_level >= 5 else {}
	if not river_practice and CombatLevels.level_for_xp(xp) > hero_level and capture_path == "":
		pending_levelup = hero_level + 1
	_update_moves_badge()
	_spawn_wave()
	_refresh_header()
	_record_roll((I18n.pick("Práctica del nivel %d (%s). Tienes %d movimientos · %s.", "Practice for stage %d (%s). You have %d moves · %s.") if river_practice else I18n.pick("Nivel %d (%s) · %d movimientos · %s", "Stage %d (%s) · %d moves · %s")) % [
		current_level_num, str(current_level_def["episode_name"]), moves_max, CombatLevels.tag_label(str(current_level_def["tag"]))
	])


func _show_level_result(stars: int) -> void:
	var st_txt := ""
	for s in 3:
		st_txt += "★" if s < stars else "☆"
	level_result_title.text = I18n.pick("¡Nivel %d completado!", "Stage %d cleared!") % current_level_num
	level_result_stars.text = st_txt
	var next_xp := CombatLevels.next_level_xp(hero_level)
	var xp_txt := (I18n.pick("PX: %d/%d", "XP: %d/%d") % [xp, next_xp]) if next_xp > 0 else I18n.pick("Nv. máx.", "Max Lv.")
	level_result_info.text = I18n.pick("Movimientos: %d/%d · PG: %d/%d · Nv. %d (%s)", "Moves: %d/%d · HP: %d/%d · Lv. %d (%s)") % [moves_left, moves_max, hp, hp_max, hero_level, xp_txt]
	if level_result_next_lbl != null:
		level_result_next_lbl.text = I18n.pick("Tienda del bloque", "Block shop") if str(current_level_def.get("tag", "")) == "jefe" else I18n.pick("Siguiente nivel", "Next stage")
	if river_practice:
		level_result_title.text = I18n.pick("Práctica completada", "Practice complete")
		level_result_stars.text = ""
		level_result_next_lbl.text = I18n.pick("Practicar otra vez", "Practice again")
	level_result_dim.visible = true
	level_result_panel.visible = true


func _build_levels_shop_overlay() -> void:
	levels_shop_dim = ColorRect.new()
	levels_shop_dim.color = Color(0.03, 0.02, 0.06, 0.72)
	levels_shop_dim.size = Vector2(W, H)
	levels_shop_dim.visible = false
	overlay_layer.add_child(levels_shop_dim)

	levels_shop_panel = _panel(overlay_layer, Vector2(40, BOARD_Y + 10), Vector2(W - 80, 560), Color(0.1, 0.08, 0.16, 0.98), Color(0.95, 0.78, 0.34), 20, 3)
	levels_shop_panel.visible = false
	var sht := _label(levels_shop_panel, I18n.pick("Tienda de Aventureros", "Adventurer Shop"), Vector2(26, 18), 26, Color(1, 0.9, 0.56), 5)
	sht.add_theme_font_override("font", serif)
	levels_shop_gold_lbl = _label(levels_shop_panel, "", Vector2(26, 56), 19, Color(1, 0.86, 0.42), 3)
	levels_shop_item_lbls.clear()
	var shop_icons := [
		"res://assets/ui/tienda_coraza.png",
		"res://assets/ui/tienda_filo.png",
		"res://assets/ui/tienda_botas.png",
		"res://assets/ui/tienda_amuleto.png",
	]
	for idx in 4:
		var sb := _panel(levels_shop_panel, Vector2(24, 104 + idx * 92), Vector2(W - 128, 80), Color(0.16, 0.14, 0.24), Color(0.65, 0.78, 0.95), 14, 2)
		if idx < shop_icons.size() and ResourceLoader.exists(shop_icons[idx]):
			var ire := TextureRect.new()
			ire.texture = load(shop_icons[idx])
			ire.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ire.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ire.position = Vector2(14, 14)
			ire.size = Vector2(52, 52)
			sb.add_child(ire)
		var sl := _label(sb, "", Vector2(78, 10), 17, Color(1, 0.95, 0.88), 3)
		sl.size = Vector2(W - 224, 60)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		levels_shop_item_lbls.append(sl)
	var scb := _panel(levels_shop_panel, Vector2(40, 482), Vector2(W - 160, 56), Color(0.18, 0.24, 0.18), Color(0.55, 0.9, 0.58), 14, 2)
	var scl := _label(scb, I18n.pick("Continuar", "Continue"), Vector2(0, 14), 20, Color(1, 0.96, 0.88), 4)
	scl.size = Vector2(W - 160, 28)
	scl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scl.add_theme_font_override("font", serif)


func _open_levels_shop(show_it: bool, after_victory := false) -> void:
	if levels_shop_panel == null:
		return
	if show_it:
		levels_shop_after_victory = after_victory
		_refresh_levels_shop()
		overlay_layer.move_child(levels_shop_dim, -1)
		overlay_layer.move_child(levels_shop_panel, -1)
	levels_shop_dim.visible = show_it
	levels_shop_panel.visible = show_it


func _refresh_levels_shop(note := "") -> void:
	var cur_gold := int(level_progress.get("gold", 0))
	levels_shop_gold_lbl.text = I18n.pick("Oro disponible: %d%s", "Available gold: %d%s") % [cur_gold, (" · " + note) if note != "" else ""]
	var cat := CombatLevels.shop_catalog(level_progress)
	for i in mini(cat.size(), levels_shop_item_lbls.size()):
		var it: Dictionary = cat[i]
		var price_txt := I18n.pick("MÁXIMO", "MAX") if bool(it["maxed"]) else (I18n.pick("%d oro", "%d gold") % int(it["cost"]))
		levels_shop_item_lbls[i].text = "%s (%s)\n%s" % [str(it["name"]), price_txt, str(it["desc"])]


func _on_levels_shop_buy(item_id: String) -> void:
	var res := CombatLevels.buy_shop_item(level_progress, item_id)
	if bool(res["ok"]):
		sfx.play_coins()
		gold = int(level_progress.get("gold", 0))
		_refresh_header()
		_refresh_levels_overlay()
		_refresh_levels_shop(I18n.pick("¡Mejora comprada!", "Upgrade purchased!"))
	else:
		_refresh_levels_shop(str(res["reason"]))


func _close_levels_shop() -> void:
	var should_advance := levels_shop_after_victory
	levels_shop_after_victory = false
	_open_levels_shop(false)
	_refresh_levels_overlay()
	if should_advance:
		_choose_level(current_level_num + 1)


var reset_description: Label


func _build_reset_overlay() -> void:
	reset_dim = ColorRect.new()
	reset_dim.color = Color(0.03, 0.02, 0.06, 0.76)
	reset_dim.size = Vector2(W, H)
	reset_dim.visible = false
	overlay_layer.add_child(reset_dim)

	reset_panel = _panel(overlay_layer, Vector2(70, BOARD_Y + 120), Vector2(W - 140, 286), Color(0.11, 0.08, 0.16, 0.98), Color(0.95, 0.45, 0.42), 20, 3)
	reset_panel.visible = false
	var rt := _label(reset_panel, I18n.pick("¿Reiniciar todo el progreso?", "Reset all progress?"), Vector2(20, 22), 25, Color(1, 0.88, 0.56), 5)
	rt.add_theme_font_override("font", serif)
	rt.size = Vector2(W - 180, 36)
	rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset_description = _label(reset_panel, I18n.pick("Se borrará el progreso de Historia, Combate y Casual, incluidas las partidas en curso.", "Story, Combat and Casual progress will be erased, including any unfinished games."), Vector2(24, 74), 18, Color(0.92, 0.9, 0.88), 3)
	reset_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_description.custom_minimum_size = Vector2(W - 188, 110)
	reset_description.size = Vector2(W - 188, 110)
	reset_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var rbw := (W - 188) * 0.5 - 8
	var btn_yes := _panel(reset_panel, Vector2(24, 204), Vector2(rbw, 56), Color(0.32, 0.13, 0.15), Color(0.95, 0.45, 0.42), 14, 2)
	var ly := _label(btn_yes, I18n.pick("Sí, reiniciar", "Yes, reset"), Vector2(0, 15), 20, Color(1, 0.94, 0.9), 4)
	ly.size = Vector2(rbw, 28)
	ly.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var btn_no := _panel(reset_panel, Vector2(24 + rbw + 16, 204), Vector2(rbw, 56), Color(0.16, 0.14, 0.26), Color(0.7, 0.8, 0.95), 14, 2)
	var ln := _label(btn_no, I18n.pick("Cancelar", "Cancel"), Vector2(0, 15), 20, Color(0.94, 0.96, 1.0), 4)
	ln.size = Vector2(rbw, 28)
	ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _open_reset_confirm(show_it: bool) -> void:
	if reset_panel == null:
		return
	if show_it:
		overlay_layer.move_child(reset_dim, -1)
		overlay_layer.move_child(reset_panel, -1)
	reset_dim.visible = show_it
	reset_panel.visible = show_it


func _confirm_reset_progress() -> void:
	if CasualSave.new().reset() != OK:
		reset_description.text = I18n.pick("No se pudo borrar el progreso de Casual. Puedes volver a intentarlo.", "Casual progress could not be reset. You can try again.")
		return
	_open_reset_confirm(false)
	Storage.clear(LAST)
	Storage.clear(Saves.BACKUP)
	level_progress = CombatLevels.reset_progress()
	Expedition.clear_save()
	exp_state = Expedition.new_run(hero_id)
	Expedition.save_state(exp_state)
	gold = 0
	xp = 0
	hero_level = 1
	ultimate_rune = {}
	retry_losses = 0
	bonus_atk = 0
	bonus_dmg = 0
	bonus_ac = 0
	extra_attack = false
	hero_subclass = ""
	subclass_rune = {}
	ultimate_rune = {}
	retry_losses = 0
	_refresh_header()
	if levels_overlay != null:
		_refresh_levels_overlay()
	if map_overlay != null:
		_refresh_map()
	_refresh_title()
	sfx.play_defeat()


func _back() -> void:
	if is_instance_valid(news):
		news.queue_free()
		return
	if is_instance_valid(options):
		options.back()
		return
	if not is_node_ready() or intro_active or loading_layer.visible or is_instance_valid(first_language):
		return
	if is_instance_valid(power_window):
		_close_power_dialog()
	elif cheats_panel.visible:
		_open_cheats(false)
	elif quick_help_panel.visible:
		_open_quick_help(false)
	elif log_drawer.visible:
		log_drawer.hide()
	elif help_panel.visible:
		help_panel.hide()
		help_shown = false
		hold_active = false
	elif pause_panel.visible:
		_open_pause(false)
	elif is_instance_valid(casual_intro):
		_close_casual_menu_intro()
	elif reset_panel.visible:
		_open_reset_confirm(false)
	elif levels_shop_panel.visible:
		_close_levels_shop()
	elif node_preview_panel.visible:
		_close_node_preview()
	elif levelup_panel.visible or dialogue_panel.visible or tut_card_panel.visible or event_panel.visible or camp_panel.visible or shop_panel.visible or cosme_panel.visible:
		# Never confirm a mandatory decision on behalf of the player.
		return
	elif selector_overlay.visible:
		_show_selector(false)
		selector_return_mode = ""
		if not levels_overlay.visible and not map_overlay.visible:
			title_overlay.show()
	elif level_result_panel.visible:
		level_result_dim.hide()
		level_result_panel.hide()
		_open_levels(true)
	elif levels_overlay.visible or map_overlay.visible:
		_open_levels(false)
		_open_map(false)
		title_overlay.show()
	elif title_overlay.visible:
		if OS.has_feature("android"):
			_quit_after_audio()
	elif not busy and not celebrating:
		_open_pause(true)


var closing := false


func _quit_after_audio() -> void:
	if closing:
		return
	closing = true
	set_process(false)
	set_process_input(false)
	sfx.stop_playback()
	await get_tree().create_timer(0.18, true, false, true).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and not busy and not celebrating and not intro_active and not is_instance_valid(power_window):
		if not (title_overlay.visible or selector_overlay.visible or map_overlay.visible or levels_overlay.visible or levelup_panel.visible or cheats_panel.visible or dialogue_panel.visible or tut_card_panel.visible or event_panel.visible or camp_panel.visible or shop_panel.visible or level_result_panel.visible or cosme_panel.visible or quick_help_panel.visible or log_drawer.visible):
			_open_pause(true)
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not level_progress.is_empty() and not river_practice:
			CombatLevels.save_progress(level_progress)
		if not exp_state.is_empty():
			Expedition.save_state(exp_state)


func _build_loading_overlay() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 95
	loading_layer.visible = false
	add_child(loading_layer)

	var bg := ColorRect.new()
	bg.size = Vector2(W, H)
	bg.color = Color(0.04, 0.03, 0.08, 0.88)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_layer.add_child(bg)

	loading_die = TextureRect.new()
	loading_die.texture = load("res://assets/ui/dado_carga.png")
	loading_die.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_die.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	loading_die.size = Vector2(136, 136)
	loading_die.position = Vector2((W - 136.0) * 0.5, (H - 136.0) * 0.5 - 32.0)
	loading_die.pivot_offset = Vector2(68, 68)
	loading_die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_layer.add_child(loading_die)

	loading_lbl = _label(loading_layer, I18n.pick("Cargando…", "Loading…"), Vector2(0, (H + 136.0) * 0.5 - 10.0), 22, Color(1, 0.9, 0.58), 4)
	loading_lbl.add_theme_font_override("font", serif)
	loading_lbl.size = Vector2(W, 34)
	loading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _with_loading(action: Callable) -> void:
	if capture_path != "" or loading_layer == null:
		action.call()
		return
	loading_t = 0.0
	if loading_lbl != null:
		loading_lbl.text = I18n.pick("Cargando…", "Loading…")
	loading_layer.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	action.call()
	if is_inside_tree():
		await get_tree().process_frame
	if is_instance_valid(loading_layer):
		loading_layer.visible = false


func _qh_section(parent: VBoxContainer, title_txt: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_override("font", serif)
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", col)
	lbl.custom_minimum_size = Vector2(W - 124, 28)
	parent.add_child(lbl)


func _qh_row(parent: VBoxContainer, icon_path: String, title_txt: String, desc_txt: String) -> void:
	var icon: Texture2D = load(icon_path) if icon_path != "" and ResourceLoader.exists(icon_path) else null
	RuneUi.help_row(parent, icon, title_txt, desc_txt)


const ENEMY_BOOK := [
	["weaver","scribe","bell"],
	["oracle","diver","eclipse"],
	["rook","bishop","queen"],
]


func _enemy_index() -> void:
	_close_power_dialog()
	var body := _new_power_dialog(I18n.t("book_title"),1160)
	body.add_child(RuneUi.label_text(I18n.t("book_intro"),19,RuneUi.CREAM))
	for i in ENEMY_BOOK.size():
		body.add_child(RuneUi.label_text(I18n.t("book_where%d" % (4+i)),22,RuneUi.GOLD,true))
		for id in ENEMY_BOOK[i]:
			var button := _power_button(body,Rules.get_enemy(id).name,_enemy_page.bind(id))
			button.icon = load("res://assets/ui/intencion_%s.png" % id)
			button.add_theme_constant_override("icon_max_width",42)


func _enemy_page(id: String, live := "") -> void:
	_close_power_dialog()
	var body := _new_power_dialog(Rules.get_enemy(id).name,1160)
	var chapter := 4 if id in ENEMY_BOOK[0] else 5 if id in ENEMY_BOOK[1] else 6
	var title := RuneUi.label_text(I18n.t("book_where%d" % chapter),20,RuneUi.BLUE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var row := HBoxContainer.new()
	body.add_child(row)
	for frame in ["reposo/01","ataque/10"]:
		var art := TextureRect.new()
		var image: Texture2D = load("res://assets/personajes/%s/%s.png" % [id,frame])
		var region := AtlasTexture.new()
		region.atlas = image
		region.region = image.get_image().get_used_rect()
		art.texture = region
		art.custom_minimum_size.y = 185
		art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)
	if not live.is_empty():
		body.add_child(RuneUi.label_text(live,19,Color("afead9")))
	for part in ["sign","action","example"]:
		body.add_child(RuneUi.label_text(I18n.t("book_"+part),22,RuneUi.GOLD,true))
		body.add_child(RuneUi.label_text(I18n.t("book_%s_%s" % [id,part]),20,RuneUi.CREAM))
	body.add_child(RuneUi.label_text(I18n.t("book_help"),22,RuneUi.GOLD,true))
	body.add_child(RuneUi.label_text(I18n.t(["guide_chime","guide_orbit","guide_contract"][chapter-4]),19,RuneUi.CREAM))
	body.add_child(RuneUi.label_text(I18n.t("book_clock"),19,RuneUi.BLUE))
	if not live.is_empty():
		body.add_child(RuneUi.label_text(I18n.t("book_numbers"),19,RuneUi.CREAM))
	_power_button(body,I18n.t("book_more"),_enemy_index)


func _build_quick_help_overlay() -> void:
	quick_help_dim = ColorRect.new()
	quick_help_dim.size = Vector2(W, H)
	quick_help_dim.color = Color(0.03, 0.02, 0.07, 0.78)
	quick_help_dim.visible = false
	overlay_layer.add_child(quick_help_dim)

	quick_help_panel = _panel(overlay_layer, Vector2(30, 118), Vector2(W - 60, 1044), Color(0.09, 0.07, 0.15, 0.98), Color(0.95, 0.78, 0.34), 20, 3)
	quick_help_panel.visible = false

	var qtitle := _label(quick_help_panel, I18n.pick("Guía rápida", "Quick Guide"), Vector2(24, 16), 28, Color(1, 0.9, 0.56), 5)
	qtitle.add_theme_font_override("font", serif)
	qtitle.size = Vector2(W - 108, 38)
	qtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var hold_box := _panel(quick_help_panel, Vector2(22, 64), Vector2(W - 104, 66), Color(0.18, 0.14, 0.08, 0.96), Color(0.95, 0.78, 0.34), 12, 2)
	var hold_lbl := _label(hold_box, I18n.pick("Mantén pulsado sobre cualquier gema, peligro, poder o enemigo para ver su ayuda.", "Press and hold any gem, hazard, power, or enemy for quick details."), Vector2(14, 6), 15, Color(1, 0.95, 0.8), 2)
	hold_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hold_lbl.custom_minimum_size = Vector2(W - 132, 54)
	hold_lbl.size = Vector2(W - 132, 54)
	hold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var sc := ScrollContainer.new()
	sc.position = Vector2(22, 142)
	sc.size = Vector2(W - 104, 814)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	quick_help_panel.add_child(sc)

	var vb := VBoxContainer.new()
	_power_button(vb,I18n.t("book_title"),_enemy_index)
	_power_button(vb, I18n.pick("Ver ejemplos de los poderes", "See examples of hero powers"), func(): _show_power_library(hero_id))
	vb.custom_minimum_size = Vector2(W - 124, 0)
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)

	_qh_row(vb, "res://assets/gemas/espada.png", I18n.t("guide_move"), I18n.t("guide_move_text"))
	_qh_row(vb, "res://assets/ui/dado_carga.png", I18n.t("guide_roll"), I18n.t("guide_roll_text"))
	_qh_row(vb, "res://assets/gemas/escudo.png", I18n.t("guide_hit"), I18n.t("guide_hit_text"))
	_qh_row(vb,"res://assets/gemas/espada.png",I18n.t("guide_cascade"),I18n.t("guide_cascade_text"))
	_qh_row(vb, "res://assets/ui/intencion_ataque.png", I18n.t("guide_target"), I18n.t("guide_target_text"))
	_qh_row(vb, "res://assets/ui/menu_combate.png", I18n.t("guide_modes"), I18n.t("guide_modes_text"))
	_qh_section(vb, I18n.pick("Gemas del tablero", "Board Gems"), Color(0.45, 0.95, 0.65))
	for kind in KINDS:
		var info := _gem_help(kind)
		_qh_row(vb, "res://assets/gemas/%s.png" % kind, info[0], info[1])

	_qh_section(vb, I18n.pick("Potenciadores y cascadas", "Boosters & Cascades"), Color(0.45, 0.88, 1.0))
	_qh_row(vb, "res://assets/gemas/espada.png", I18n.pick("¿Qué activó la tirada?", "What caused the roll?"), I18n.pick("El marco dorado señala la línea que activa el efecto. Si se forman varias a la vez, las gemas con marco azul cuentan como extras. Si al caer las gemas se forma otra línea, verás su efecto por separado.", "The gold frame marks the line that triggers the effect. Blue frames show extra gems matched at the same time. If falling gems make a new line, you see its effect separately."))
	_qh_row(vb, "res://assets/ui/potenciador_filo_h.png", I18n.t("guide_edge"), I18n.t("guide_edge_text"))
	_qh_row(vb, "res://assets/ui/potenciador_estallido.png", I18n.t("guide_blast"), I18n.t("guide_blast_text"))
	_qh_row(vb, "res://assets/ui/potenciador_destino.png", I18n.t("guide_destiny"), I18n.t("guide_destiny_text"))

	_qh_row(vb, "res://assets/ui/intencion_escarcha.png", I18n.t("guide_magic"), I18n.t("guide_magic_text"))
	_qh_row(vb,"res://assets/gemas/escudo.png",I18n.t("guide_shell"),I18n.t("guide_shell_text"))
	_qh_row(vb,"res://assets/gemas/estrella.png",I18n.pick("Repique del campanario","Belfry chimes"),I18n.t("guide_chime"))
	_qh_row(vb,"res://assets/gemas/mana.png",I18n.pick("Órbita","Orbit"),I18n.t("guide_orbit"))
	_qh_row(vb,"res://assets/gemas/espada.png",I18n.pick("Reto de Combate","Stage goal"),I18n.t("guide_contract"))
	_qh_section(vb, I18n.pick("Peligros del tablero", "Board Hazards"), Color(1.0, 0.56, 0.45))
	_qh_row(vb, "res://assets/ui/intencion_escarcha.png", I18n.pick("Escarcha", "Frost"), I18n.pick("La primera combinación rompe el hielo. Combina la gema en otra jugada para activarla.", "The first match breaks the ice. Match the gem on another move to activate it."))
	_qh_row(vb, "res://assets/ui/river_basket.png", I18n.pick("Cesta", "Basket"), I18n.pick("La cesta te ayuda. Une gemas sobre ella o justo al lado para que la corriente golpee al enemigo que la dejó.", "The basket helps you. Match gems on it or beside it to hit the enemy who dropped it."))
	_qh_row(vb, "res://assets/ui/river_gate.png", I18n.t("guide_gate"), I18n.t("guide_gate_text"))
	_qh_row(vb, "res://assets/ui/intencion_telarana.png", I18n.pick("Telaraña", "Cobweb"), I18n.pick("La telaraña inmoviliza esta gema. Combínala con otras dos iguales para liberarla.", "The web holds the gem in place. Match it with two others to free it."))
	_qh_row(vb, "res://assets/ui/intencion_bomba.png", I18n.t("guide_bomb"), I18n.t("guide_bomb_text"))
	_qh_row(vb, "res://assets/ui/intencion_podredumbre.png", I18n.pick("Gema maldita", "Cursed Gem"), I18n.pick("Combina esta gema en dos asaltos. Si sigue en el tablero, perderás 3 puntos de salud.", "Match this gem within two turns. If it stays on the board, you lose 3 health."))

	_qh_section(vb, I18n.pick("Combate, salvaciones y ritmo", "Combat, Saves & Pace"), Color(1.0, 0.82, 0.42))
	_qh_row(vb, "res://assets/gemas/mana.png", I18n.t("guide_power"), I18n.t("guide_power_text"))
	if hero_id == "elowen":
		_qh_row(vb, "res://assets/gemas/mana.png", I18n.pick("Elowen: Preparar Espinas", "Elowen: Set up Thorns"), I18n.pick("Marca a un rival. Activa Espinas para renovar Presa a tres jugadas. Si tu primera combinación llega en la última, ganas una jugada para completarla. Una línea morada puede ser la primera combinación y darte el maná que te falta para Doble o Lluvia. Activa esos poderes antes de hacer otra combinación de un tipo distinto para disparar.", "Mark a foe. Activate Thorns to renew Mark for three moves. If your first match comes on the last move, you get one more to finish. A purple match can start the sequence and give you mana for Double or Rain. Activate those powers before matching a different gem type to fire."))
	_qh_row(vb, "res://assets/ui/dado_carga.png", I18n.t("guide_save"), I18n.t("guide_save_text"))
	_qh_row(vb, "res://assets/gemas/oro.png", I18n.t("guide_story"), I18n.t("guide_story_text"))
	_qh_row(vb,"res://assets/ui/river_gate.png",I18n.t("guide_pulley"),I18n.t("guide_pulley_text"))
	_qh_row(vb,"res://assets/gemas/oro.png",I18n.t("guide_shops"),I18n.t("guide_shops_text"))
	_qh_row(vb, "res://assets/gemas/estrella.png", I18n.t("guide_level"), I18n.t("guide_level_text"))
	_qh_row(vb,"res://assets/gemas/estrella.png",I18n.t("guide_stage"),I18n.t("guide_stage_text"))

	var ok_btn := _panel(quick_help_panel, Vector2(80, 1044 - 76), Vector2(W - 220, 54), Color(0.24, 0.18, 0.1, 0.98), Color(0.95, 0.78, 0.34), 14, 3)
	var ok_lbl := _label(ok_btn, I18n.pick("Entendido", "Got it"), Vector2(0, 12), 22, Color(1, 0.95, 0.82), 4)
	ok_lbl.add_theme_font_override("font", serif)
	ok_lbl.size = Vector2(W - 220, 32)
	ok_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _open_quick_help(show_it: bool) -> void:
	if quick_help_panel == null:
		return
	if show_it:
		overlay_layer.move_child(quick_help_dim, -1)
		overlay_layer.move_child(quick_help_panel, -1)
	quick_help_dim.visible = show_it
	quick_help_panel.visible = show_it


func _tick_auto_modals(delta: float) -> void:
	if not auto_play or capture_path != "":
		_auto_modal_key = ""
		return
	if cheats_panel.visible or levelup_panel.visible or title_overlay.visible or selector_overlay.visible or (pause_panel != null and pause_panel.visible) or (quick_help_panel != null and quick_help_panel.visible):
		_auto_modal_key = ""
		return
	var key := ""
	var delay := 3.0
	if cosme_panel != null and cosme_panel.visible:
		key = "cosme"
	elif level_result_panel != null and level_result_panel.visible:
		key = "level_result"
	elif levels_shop_panel != null and levels_shop_panel.visible:
		key = "levels_shop"
	elif event_panel.visible or camp_panel.visible:
		# A combat setting must never commit a story choice.
		_auto_modal_key = ""
		return
	elif shop_panel != null and shop_panel.visible:
		key = "shop"
	elif dialogue_panel != null and dialogue_panel.visible:
		key = "dialogue"
		delay = 2.4
	elif tut_card_panel != null and tut_card_panel.visible:
		key = "tut_card"
		delay = 3.2
	if key == "":
		_auto_modal_key = ""
		return
	if key != _auto_modal_key:
		_auto_modal_key = key
		auto_modal_timer = delay
		return
	auto_modal_timer -= delta
	if auto_modal_timer > 0.0:
		return
	_auto_modal_key = ""
	match key:
		"cosme":
			_retry_combat()
		"level_result":
			level_result_dim.visible = false
			level_result_panel.visible = false
			if str(current_level_def.get("tag", "")) == "jefe":
				_open_levels_shop(true, true)
			else:
				_choose_level(current_level_num + 1)
		"levels_shop":
			for it in CombatLevels.shop_catalog(level_progress):
				if not bool(it.get("maxed", false)) and int(level_progress.get("gold", 0)) >= int(it.get("cost", 9999)):
					_on_levels_shop_buy(str(it["id"]))
					break
			_close_levels_shop()
		"shop":
			for it in Expedition.shop_catalog():
				if int(exp_state.get("gold", 0)) >= int(it.get("cost", 9999)):
					_on_shop_buy(str(it["id"]))
					break
			_on_shop_continue()
		"dialogue":
			_advance_dialogue()
		"tut_card":
			_on_tut_card_ok()

func _menu_icon(parent: Control, asset: String) -> void:
	var medallion := _panel(parent, Vector2(12, 9), Vector2(52, 52), Color("#24182f"), RuneUi.GOLD, 26, 2)
	medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/%s.png" % asset)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(4, 4)
	icon.size = Vector2(44, 44)
	icon.material = ShaderMaterial.new()
	icon.material.shader = preload("res://shaders/medallon.gdshader")
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medallion.add_child(icon)


func _show_first_language() -> void:
	first_language = RuneDialog.new()
	title_overlay.add_child(first_language)
	first_language.build("Elige idioma · Choose language", "", "Español", 560)
	first_language.add_button("English", true, "en")
	first_language.confirmed.connect(_choose_first_language.bind("es"))
	first_language.custom_action.connect(_choose_first_language)


func _choose_first_language(code: String) -> void:
	I18n.set_lang(code)
	if I18n.saved_language() != code:
		first_language.dialog_text = I18n.pick("No se pudo guardar el idioma.", "The language could not be saved.")
		first_language.body.show()
		return
	get_tree().reload_current_scene()


func _show_casual_menu_intro(step: int) -> void:
	if is_instance_valid(casual_intro):
		title_overlay.remove_child(casual_intro)
		casual_intro.queue_free()
	casual_intro = Control.new()
	casual_intro.size = Vector2(W, H)
	casual_intro.mouse_filter = Control.MOUSE_FILTER_STOP
	title_overlay.add_child(casual_intro)
	var dim := ColorRect.new()
	dim.color = dialogue_dim.color
	dim.size = casual_intro.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	casual_intro.add_child(dim)
	if step > 0:
		var source := casual_mode_cards[step - 1]
		var focus: Control = source.duplicate()
		casual_intro.add_child(focus)
		var outline := RuneUi.box(Color.TRANSPARENT, RuneUi.GOLD, 16, 3)
		var ring := Panel.new()
		ring.add_theme_stylebox_override("panel", outline)
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus.add_child(ring)
	var vignette: Control = dialogue_panel.duplicate()
	casual_intro.add_child(vignette)
	vignette.position.y = minf(H - 326, 764.0) if step < 3 else 122.0
	vignette.show()
	var portrait: TextureRect = vignette.get_node(dialogue_panel.get_path_to(dialogue_portrait))
	portrait.texture = preload("res://assets/ui/retrato_cosme.png")
	var speaker: Label = vignette.get_node(dialogue_panel.get_path_to(dialogue_speaker_lbl))
	speaker.text = I18n.pick("Cosme", "Cosmo")
	var role: Label = vignette.get_node(dialogue_panel.get_path_to(dialogue_role_lbl))
	role.text = I18n.pick("Bardo narrador", "Storyteller bard")
	var body: Label = vignette.get_node(dialogue_panel.get_path_to(dialogue_body_lbl))
	body.text = I18n.t("casual_menu_%d" % step)
	var next: Label = vignette.get_node(dialogue_panel.get_path_to(dialogue_next_lbl))
	if step == 4:
		next.text = I18n.t("casual_menu_choose")
	if step > 0:
		var back: Panel = next.get_parent().duplicate()
		back.position.x -= 190
		var text: Label = back.get_child(0)
		text.text = I18n.t("casual_menu_previous")
		vignette.add_child(back)
		_casual_vignette_hit(back, func(): _show_casual_menu_intro(step - 1))
	_casual_vignette_hit(next.get_parent(), func():
		if step == 4:
			_close_casual_menu_intro()
		else:
			_show_casual_menu_intro(step + 1))
	_casual_vignette_hit(vignette.get_node("Skip"), _close_casual_menu_intro)


func _casual_vignette_hit(panel: Control, action: Callable) -> void:
	var hit := Button.new()
	hit.flat = true
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.pressed.connect(action)
	panel.add_child(hit)


func _casual_intro_seen() -> bool:
	if not FileAccess.file_exists(CASUAL_INTRO_PATH):
		return false
	var marker: Variant = JSON.parse_string(FileAccess.get_file_as_string(CASUAL_INTRO_PATH))
	return marker is Dictionary and marker.get("schema") == 1 and marker.get("menu_intro_completed") == true


func _close_casual_menu_intro() -> void:
	var file := FileAccess.open(CASUAL_INTRO_PATH, FileAccess.WRITE) if not force_casual_intro else null
	if file:
		file.store_string('{"schema":1,"menu_intro_completed":true}')
		file.close()
	casual_intro.queue_free()
	casual_intro = null


func _power_cost(power: Dictionary, slot: int) -> int:
	var discount := int(slot == 3 and hero_level >= 8 and not spent_this_wave.has("ultimate"))
	return maxi(0, int(power.cost) - discount)


func _counter_available() -> bool:
	return smite_ready and is_instance_valid(counter_target) and counter_target.hp > 0


func _power_damage(foe: Combatant, damage: int) -> void:
	if not is_instance_valid(foe) or foe.hp <= 0:
		return
	damage = _river_damage(foe, damage)
	foe.damage(damage)
	foe.flash()
	fx.number(str(damage), foe.head_point(), Color.GOLD)
	if foe.hp == 0:
		await _defeat(foe)


func _break_power_sequence() -> void:
	if not combo_first.is_empty():
		fx.clear_combat_cue("thorns_wait")
		combo_first = ""
		_refresh_header()


func _signal_combo(runs: Array) -> void:
	var kind := _active_match_kind(runs)
	if prepared.has("espinas") and not kind.is_empty() and _mark_available():
		for line in runs:
			if line.kind == kind:
				var active: Array = line.cells.filter(func(c): return traps.get(c, {}).get("kind") != "escarcha")
				if not active.is_empty():
					var sources := _show_sources(active, active)
					fx.combat_trace(_cell_centre(active[0]), hero.chest_point(), Color.PALE_GREEN)
					await _track_combo(kind)
					sources.queue_free()
					return
	await _track_combo(kind)


func _track_combo(kind: String) -> void:
	if kind.is_empty():
		_break_power_sequence()
		return
	if not prepared.has("espinas"):
		return
	if not _mark_available():
		_clear_mark()
		return
	if combo_first == "" or combo_first == kind:
		var extra_turn := combo_first.is_empty() and mark_left == 1 and not thorns_extension_used
		if extra_turn:
			thorns_extension_used = true
			mark_left += 1
			marked_enemy.set_mark_turns(mark_left)
		combo_first = kind
		_refresh_header()
		fx.combat_cue(I18n.pick("Espinas: Falta otro tipo de gema", "Thorns: Match a different gem"), Vector2(W * 0.5, RUNES_Y - 36), Color(0.75, 0.98, 0.63), "thorns_wait")
		if extra_turn:
			_record_roll(I18n.pick("Tu primera combinación alarga Presa una jugada. Une otro tipo de gema en tu siguiente jugada para disparar.", "Your first match extends Mark by one move. Match a different gem type on your next move to fire."))
		else:
			_record_roll(I18n.pick("Espinas ha registrado tu primera combinación. Une otro tipo de gema para disparar a %s.", "Thorns recorded your first match. Match another gem type to shoot %s.") % _enemy_name(marked_enemy))
		return
	fx.clear_combat_cue("thorns_wait")
	var prey := marked_enemy
	if (kind == "pocion" or combo_first == "pocion") and prepared.erase("balsamo"):
		_heal_with(3, I18n.pick("Bálsamo", "Balm"))
		fx.combat_cue(I18n.pick("Bálsamo", "Balm"), hero.chest_point() + Vector2(0, 26), Color(0.66, 1.0, 0.78))
	combo_first = ""
	prepared.erase("espinas")
	var double_arrow := prepared.erase("flecha_doble")
	var arrows := 1 + int(double_arrow)
	var volley := prepared.erase("lluvia_flechas")
	var heading := I18n.pick("Espinas", "Thorns")
	if double_arrow:
		heading += " + " + I18n.pick("Doble", "Double")
	if volley:
		heading += " + " + I18n.pick("Lluvia", "Rain")
	var tint := Color(0.8, 0.98, 0.60)
	fx.combat_cue(heading, Vector2(W * 0.5, ARENA_Y + 54), tint)
	_refresh_header()
	var token := wave_token
	for i in arrows + (3 if volley else 0):
		var foe := prey
		if i >= arrows:
			var alive := enemies.filter(func(e): return e.hp > 0)
			if alive.is_empty():
				break
			foe = alive[i % alive.size()]
		if foe.hp <= 0:
			continue
		var arrow_name := I18n.pick("Lluvia", "Rain") if i >= arrows else (I18n.pick("Doble", "Double") if i == 1 else I18n.pick("Espinas", "Thorns"))
		fx.combat_trace(hero.chest_point(), foe.chest_point(), tint)
		await get_tree().create_timer(0.17).timeout
		if token != wave_token:
			return
		var damage := rng.randi_range(1, 6) + int(hero_level >= 7)
		_record_roll(I18n.pick("%s dispara a %s.", "%s fires at %s.") % [arrow_name, _enemy_name(foe)])
		await _power_damage(foe, damage)
		if token != wave_token:
			return
	_refresh_header()


func _new_power_dialog(title_text: String, preferred_height := 930.0) -> VBoxContainer:
	power_focus = get_viewport().gui_get_focus_owner()
	power_window = ColorRect.new()
	power_window.color = RuneUi.DIM
	power_window.size = Vector2(W, H)
	tooltip_layer.add_child(power_window)
	var height := minf(preferred_height, H - 60)
	var frame := _panel(power_window, Vector2(36, (H - height) / 2), Vector2(W - 72, height), RuneUi.PANEL, RuneUi.GOLD, 20, 3)
	power_title = RuneUi.label_text(title_text, 28, Color(1, 0.9, 0.55), true)
	power_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_title.position = Vector2(18, 22)
	power_title.size = Vector2(frame.size.x - 36, 76)
	frame.add_child(power_title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 90)
	scroll.size = Vector2(frame.size.x - 64, height - 202)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	frame.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	scroll.add_child(body)
	var back := _power_button(frame, I18n.pick("Volver", "Back"), _close_power_dialog)
	back.name = "ClosePowerHelp"
	back.position = Vector2(80, height - 86)
	back.size = Vector2(frame.size.x - 160, 60)
	RuneUi.button_skin(back, Color(0.24, 0.18, 0.10), RuneUi.GOLD)
	back.grab_focus()
	return body


func _close_power_dialog() -> void:
	if is_instance_valid(power_window):
		power_window.hide()
		power_window.queue_free()
		power_window = null
		if is_instance_valid(power_focus) and power_focus.is_visible_in_tree():
			power_focus.grab_focus()
	hold_active = false
	help_shown = false
	drag_from = Vector2i(-1, -1)


func _ordinary_gem(cell: Vector2i) -> bool:
	return gems.has(cell) and not specials.has(cell) and not traps.has(cell) and not bombs.has(cell)


func _open_board_power(power: Dictionary, slot: int) -> void:
	var body := _new_power_dialog(power.name, 1050 if power.id == "transmutar" else 980)
	body.add_child(RuneUi.label_text(power.desc, 21, Color.WHITE))
	var choice := {"first": Vector2i(-1, -1), "second": Vector2i(-1, -1), "kind": "espada"}
	var rid := str(power.id)
	var is_swap := rid in ["muro_arcano", "paso_ligero"]
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.columns = 8
	var buttons := {}
	var confirm := Button.new()
	if rid == "transmutar":
		var types := HBoxContainer.new()
		body.add_child(types)
		var group := ButtonGroup.new()
		for kind in KINDS:
			if kind == "mana":
				continue
			var select := Button.new()
			select.icon = gem_tex[kind]
			select.expand_icon = true
			select.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			select.custom_minimum_size.y = 64
			select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			select.toggle_mode = true
			select.button_group = group
			select.button_pressed = kind == choice.kind
			RuneUi.button_skin(select)
			select.pressed.connect(func():
				choice.kind = kind
				_preview_power(rid, choice, buttons)
				confirm.disabled = choice.first.x < 0 or gems[choice.first].get_meta("kind") == kind)
			types.add_child(select)
	body.add_child(grid)
	confirm.text = I18n.pick("Confirmar por %d de maná", "Confirm for %d mana") % _power_cost(power, slot)
	confirm.custom_minimum_size.y = 60
	RuneUi.button_skin(confirm, Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58))
	confirm.disabled = true
	for y in 8:
		for x in 8:
			var cell := Vector2i(x, y)
			var button := Button.new()
			button.custom_minimum_size = Vector2(65, 65)
			RuneUi.button_skin(button)
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grid.add_child(button)
			buttons[cell] = button
			if gems.has(cell):
				button.icon = gems[cell].texture
			button.disabled = not _ordinary_gem(cell)
			if rid == "torbellino" and not button.disabled:
				button.disabled = gems[cell].get_meta("kind") != "espada" or not _ordinary_gem(cell + Vector2i.LEFT) or not _ordinary_gem(cell + Vector2i.RIGHT)
			button.pressed.connect(func():
				if is_swap and choice.first != Vector2i(-1, -1) and cell.distance_squared_to(choice.first) == 1:
					choice.second = cell
				else:
					choice.first = cell
					choice.second = Vector2i(-1, -1)
				_preview_power(rid, choice, buttons)
				confirm.disabled = is_swap and choice.second.x < 0
				if rid in ["egida", "transmutar"]:
					confirm.disabled = gems[cell].get_meta("kind") == ("escudo" if rid == "egida" else choice.kind)
			)
	body.add_child(confirm)
	confirm.pressed.connect(func(): _commit_board_power(power, slot, choice))


func _preview_power(rid: String, choice: Dictionary, buttons: Dictionary) -> void:
	for cell in buttons:
		if gems.has(cell):
			buttons[cell].icon = gems[cell].texture
			buttons[cell].modulate = Color.WHITE
	var first: Vector2i = choice.first
	if first.x < 0:
		return
	buttons[first].modulate = Color.GOLD
	match rid:
		"torbellino":
			for cell in [first + Vector2i.LEFT, first + Vector2i.RIGHT]:
				buttons[cell].icon = gem_tex["espada"]
		"egida", "transmutar":
			buttons[first].icon = gem_tex["escudo" if rid == "egida" else choice.kind]
		"paso_ligero", "muro_arcano":
			if choice.second.x >= 0:
				buttons[first].icon = gems[choice.second].texture
				buttons[choice.second].icon = gems[first].texture


func _commit_board_power(power: Dictionary, slot: int, choice: Dictionary) -> void:
	var first: Vector2i = choice.first
	var rid := str(power.id)
	var token := wave_token
	var cost := _power_cost(power, slot)
	if mana < cost or board_power_used or not _ordinary_gem(first):
		_close_power_dialog()
		return
	match rid:
		"torbellino":
			if gems[first].get_meta("kind") != "espada" or not _ordinary_gem(first + Vector2i.LEFT) or not _ordinary_gem(first + Vector2i.RIGHT):
				return
			_set_gem_kind(first + Vector2i.LEFT, "espada")
			_set_gem_kind(first + Vector2i.RIGHT, "espada")
		"egida", "transmutar":
			var kind := "escudo" if rid == "egida" else str(choice.kind)
			if kind not in KINDS or kind == "mana" or gems[first].get_meta("kind") == kind:
				return
			_set_gem_kind(first, kind)
		"bola_fuego":
			_mark_ember(first)
		"paso_ligero", "muro_arcano":
			var second: Vector2i = choice.second
			if not _ordinary_gem(second) or first.distance_squared_to(second) != 1:
				return
			_swap_cell_data(first, second)
			if (rid == "paso_ligero" and not _find_matches().is_empty()) or gems[first].get_meta("kind") == gems[second].get_meta("kind"):
				_swap_cell_data(first, second)
				power_title.text = I18n.pick("Elige dos gemas distintas.", "Choose two different gems.") if rid == "muro_arcano" else I18n.pick("Elige dos gemas distintas que no formen una línea.", "Choose different gems that do not make a match yet.")
				return
			gems[first].position = _cell_centre(first)
			gems[second].position = _cell_centre(second)
	_close_power_dialog()
	board_power_used = true
	mana -= cost
	if slot == 3:
		spent_this_wave["ultimate"] = true
	_refresh_header()
	var runs := _find_matches()
	if not runs.is_empty():
		_set_busy(true)
		await _signal_combo(runs)
		if token == wave_token:
			await _resolve_runs(runs, first)
		if token == wave_token:
			await _after_player_turn()
		_set_busy(false)

func _branch_summary(branch: Dictionary) -> String:
	var later := Rules.get_ultimate_rune(hero_id, branch.id)
	return str(branch.rune.desc) + I18n.pick(" En el nivel 5 aprenderás %s.", " At level 5 you learn %s.") % later.name


func _mastery_text(lvl: int, hid := hero_id, branch := hero_subclass) -> String:
	if lvl == 6:
		return I18n.pick("Ganas dos puntos de salud máxima y recuperas esa misma cantidad.", "Gain two maximum health and recover the same amount.")
	if lvl == 7:
		var action := {"ulf": I18n.pick("Tus espadas", "Your swords"), "hildur": "Castigo" if not I18n.is_en() else "Smite", "theobald": I18n.pick("Tu primer dardo", "Your first bolt"), "elowen": I18n.pick("Tu flecha de Espinas", "Your Thorns arrow")}
		return I18n.pick("Tu especialidad causa un punto más de daño. La mejora se aplica a %s.", "Your specialty deals one extra damage. It applies to %s.") % str(action[hid]).to_lower()
	if branch == "protectora":
		return I18n.pick("Santuario recupera ahora hasta cuatro puntos de salud.", "Sanctuary now restores up to four health.")
	return I18n.pick("La primera vez que uses el poder definitivo en cada oleada gastarás un punto menos de maná.", "The first use of your ultimate power each wave costs one less mana.")


func _power_button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 58
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	RuneUi.button_skin(button, RuneUi.BUTTON, RuneUi.BLUE, 19)
	parent.add_child(button)
	button.pressed.connect(action)
	return button


func _replay_levels(hid: String, stages: bool, target: int, draft: Dictionary) -> void:
	_close_power_dialog()
	var build := CombatLevels.get_hero_progress(draft, hid)
	var step := int(build.level) + 1
	var sheet := Rules.get_hero(hid)
	var body := _new_power_dialog("%s · %d / %d" % [sheet.name, mini(step,target), target], 980)
	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/ui/retrato_%s.png" % hid)
	portrait.custom_minimum_size.y = 126
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(portrait)
	var scope := I18n.pick("Solo cambia este héroe en Combate.", "Only this hero changes in Stage Battles.") if stages else I18n.pick("En Historia el grupo comparte los atributos. Solo cambia la subclase de este héroe.", "Story stats are shared. Only this hero changes subclass.")
	body.add_child(RuneUi.label_text(scope + " " + I18n.pick("Volver descarta los cambios.", "Back discards changes."),19,Color.WHEAT))
	if step > target:
		var result := I18n.pick("Armadura +%d · Ataque +%d · Daño +%d", "Armor +%d · Attack +%d · Damage +%d") % [build.bonus_ac,build.bonus_atk,build.bonus_dmg]
		for sub in Rules.get_subclasses(hid):
			if sub.id == build.subclass:
				result += "
" + str(sub.name)
				if target >= 5:
					result += " · " + str(Rules.get_ultimate_rune(hid,sub.id).name)
		body.add_child(RuneUi.label_text(result,22,Color.GOLD))
		_power_button(body,I18n.pick("Confirmar evolución", "Confirm build"),func():
			var saved := false
			if stages:
				var next := level_progress.duplicate(true)
				build.xp = CombatLevels.get_hero_progress(next,hid).xp
				next.heroes[hid] = build.duplicate(true)
				saved = CombatLevels.save_progress(next)
				if saved:
					level_progress = next
					if levels_overlay.visible:
						_refresh_levels_overlay()
			else:
				var next := Expedition.retrain(exp_state,hid,build)
				next.max_hp = int(Rules.get_hero(next.hero_id).hp) + int(next.bonus_max_hp)
				next.hp = next.max_hp
				saved = Expedition.save_state(next)
				if saved:
					exp_state = next
					if map_overlay.visible:
						_refresh_map()
			if saved:
				_close_power_dialog()
			else:
				power_title.text = I18n.pick("No se pudo guardar.", "Could not save."))
		return
	body.add_child(RuneUi.label_text(I18n.pick("Has alcanzado el nivel %d.", "You reached level %d.") % step,24,Color.GOLD))
	for choice in (1 if step >= 6 else 2):
		var title := I18n.pick("Continuar","Continue")
		var detail := ""
		if step == 3:
			var sub: Dictionary = Rules.get_subclasses(hid)[choice]
			title = sub.name
			detail = str(sub.rune.desc) + I18n.pick(" En el nivel 5 aprenderás %s.", " At level 5 you learn %s.") % Rules.get_ultimate_rune(hid,sub.id).name
		elif step >= 6:
			detail = _mastery_text(step,hid,build.subclass)
		elif choice == 0:
			title = I18n.pick("Temple","Fortitude")
			detail = I18n.pick("Ganas 1 de armadura y %d PG máximos.", "Gain 1 armor and %d max HP.") % (4 if stages else 5)
		else:
			title = I18n.pick("Fuerza","Might")
			detail = I18n.pick("Ganas 1 de ataque y 1 de daño.", "Gain 1 attack and 1 damage.")
			if not stages:
				detail += I18n.pick(" Ganas 2 PG máximos.", " Gain 2 max HP.")
			if step == 5:
				detail += " " + I18n.t("upgrade_extra")
		body.add_child(RuneUi.label_text(detail,20,Color.WHITE))
		_power_button(body,title,func():
			CombatLevels.apply_hero_levelup(draft,hid,step,choice,"")
			_replay_levels(hid,stages,target,draft))


func _show_power_library(hid: String, allow_specialization := false) -> void:
	var sheet := Rules.get_hero(hid)
	var body := _new_power_dialog(I18n.pick("Los poderes de %s", "%s’s powers") % sheet.name, 1080 if allow_specialization else 900)
	var heroes := HBoxContainer.new()
	body.add_child(heroes)
	for id in HERO_ORDER:
		_power_button(heroes, Rules.get_hero(id).name, func():
			_close_power_dialog()
			_show_power_library(id, allow_specialization))
	if allow_specialization:
		var stages := selector_return_mode == "levels" or levels_overlay.visible
		var target := int(CombatLevels.get_hero_progress(level_progress,hid).level) if stages else int(exp_state.get("level",1))
		if target >= 2:
			_power_button(body,I18n.pick("Rehacer evolución · Nivel %d", "Rebuild · Level %d") % target,
				func(): _replay_levels(hid,stages,target,CombatLevels.default_progress()))
	for power in sheet.runes:
		_power_button(body, power.name, func():
			_close_power_dialog()
			_practice_power(hid, power))
	for branch in Rules.get_subclasses(hid):
		var later := Rules.get_ultimate_rune(hid, branch.id)
		body.add_child(RuneUi.label_text(branch.name, 20, Color.GOLD))
		for power in [branch.rune, later]:
			_power_button(body, power.name, func():
				_close_power_dialog()
				_practice_power(hid, power))
		if allow_specialization:
			var in_levels := selector_return_mode == "levels" or levels_overlay.visible
			var hprog := CombatLevels.get_hero_progress(level_progress, hid) if in_levels else {}
			var lvl := int(hprog.level) if in_levels else int(exp_state.get("level", 1))
			if lvl >= 3:
				_power_button(body, I18n.pick("Elegir %s como especialidad", "Choose %s as specialty") % branch.name, func():
					if in_levels:
						hprog.subclass = branch.id
						CombatLevels.save_progress(level_progress)
					else:
						Expedition.set_hero_subclass(exp_state, hid, branch.id)
						Expedition.save_state(exp_state)
					if hid == hero_id:
						hero_subclass = branch.id
						subclass_rune = branch.rune
						ultimate_rune = later if lvl >= 5 else {}
						_refresh_header()
					_close_power_dialog())


func _practice_power(hid: String, power: Dictionary) -> void:
	var body := _new_power_dialog(power.name)
	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/ui/retrato_%s.png" % hid)
	portrait.custom_minimum_size.y = 98
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(portrait)
	body.add_child(RuneUi.label_text(power.desc, 21, Color.WHITE))
	if hid == hero_id:
		var why := _power_block(power)
		if not why.is_empty():
			body.add_child(RuneUi.label_text(why[1], 19, Color.WHEAT))
	var cost := int(power.cost)
	var cost_text := I18n.t("power_help_cost", [cost]) if cost > 0 else I18n.t("power_help_free")
	if power.type == "reaction":
		cost_text = I18n.t("power_help_shield_cost", [cost])
	elif power.type == "passive":
		cost_text = I18n.t("guide_passive")
	elif power.type == "toggle":
		cost_text = I18n.t("guide_toggle")
	elif cost > 0:
		cost_text += " " + I18n.t("guide_cost")
	body.add_child(RuneUi.label_text(cost_text, 19, Color.WHEAT))
	if hid == hero_id and power.type in ["reaction", "toggle"]:
		var enabled := _is_power_enabled(power)
		var status_key := "power_tem_prepare" if enabled else "power_tem_stop"
		if power.type == "reaction":
			status_key = "power_shield_ready" if mana >= cost else "power_shield_waiting"
			if not enabled:
				status_key = "power_shield_disabled"
		var status := PanelContainer.new()
		var status_style := RuneUi.box(Color(0.13, 0.27, 0.21) if enabled else RuneUi.BUTTON, Color(0.49, 0.93, 0.65) if enabled else RuneUi.BLUE, 14, 2)
		status_style.set_content_margin_all(12)
		status.add_theme_stylebox_override("panel", status_style)
		body.add_child(status)
		status.add_child(RuneUi.label_text(I18n.t(status_key), 19, RuneUi.CREAM))
	var steps := _example_steps(power)
	var diagram := HBoxContainer.new()
	diagram.alignment = BoxContainer.ALIGNMENT_CENTER
	var example := PanelContainer.new()
	var card := RuneUi.box(Color(0.15, 0.12, 0.22), Color(0.5, 0.4, 0.63), 14, 2)
	card.set_content_margin_all(18)
	example.add_theme_stylebox_override("panel", card)
	body.add_child(example)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	example.add_child(content)
	var progress := RuneUi.label_text("", 19, RuneUi.CREAM, true)
	progress.name = "ExampleProgress"
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(progress)
	content.add_child(RuneUi.label_text(I18n.t("guide_demo"),16,RuneUi.CREAM))
	content.add_child(diagram)
	var caption := RuneUi.label_text("", 22, Color.WHITE)
	caption.custom_minimum_size.y = 110
	content.add_child(caption)
	var state := {"step": 0}
	var back: Button = power_window.find_child("ClosePowerHelp", true, false)
	var footer := back.get_parent() as Panel
	var gap := 16.0
	var width := (footer.size.x - 64.0 - gap) / 2.0
	back.position.x = 32
	back.size.x = width
	var next_button := Button.new()
	next_button.name = "NextExample"
	next_button.position = back.position + Vector2(width + gap, 0)
	next_button.size = back.size
	footer.add_child(next_button)
	var render := func():
		var step: Array = steps[state.step]
		for child in diagram.get_children():
			diagram.remove_child(child)
			child.queue_free()
		for kind in step[1]:
			var picture := TextureRect.new()
			picture.custom_minimum_size = Vector2(62, 62)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.texture = gem_tex[kind]
			diagram.add_child(picture)
		diagram.visible = diagram.get_child_count() > 0
		progress.text = I18n.t("power_help_example", [state.step + 1, steps.size()])
		caption.text = str(step[0])
		next_button.text = I18n.t("power_help_first" if state.step == steps.size() - 1 else "power_help_next")
	next_button.custom_minimum_size.y = 58
	RuneUi.button_skin(next_button, Color(0.16, 0.26, 0.18), Color(0.54, 0.9, 0.58))
	next_button.pressed.connect(func():
		state.step = (int(state.step) + 1) % steps.size()
		render.call())
	render.call()


func _is_power_enabled(power: Dictionary) -> bool:
	return shield_enabled if power.type == "reaction" else reckless


func _example_steps(power: Dictionary) -> Array:
	# Diagrams only show gems that are part of the move being described.
	const ILLUSTRATIONS := {
		"furia": [[], ["espada", "espada", "espada"]],
		"castigo": [["escudo", "escudo", "escudo"], []],
		"escudo_arcano": [["mana", "mana", "mana"], [], []],
		"espinas": [["escudo", "escudo", "escudo"], ["espada", "espada", "espada"]],
		"torbellino": [["oro", "espada", "escudo"], ["espada", "espada", "espada"]],
		"egida": [["escudo", "oro", "escudo"], ["escudo", "escudo", "escudo"]],
		"transmutar": [["pocion", "oro", "pocion"], ["pocion", "pocion", "pocion"]],
		"flecha_doble": [["escudo", "escudo", "escudo"], ["espada", "espada", "espada"]],
		"balsamo": [["pocion", "pocion", "pocion"], ["espada", "espada", "espada"]],
	}
	var pictures: Array = ILLUSTRATIONS.get(power.id, [[], []])
	var steps := []
	for i in pictures.size():
		var key := "poder_ejemplo_%s_%d" % [power.id, i + 1]
		steps.append([I18n.t(key), pictures[i]])
	return steps


func _preferred_gem() -> String:
	if hp < hp_max / 3:
		return "pocion"
	if hero_id == "ulf" and hero_subclass == "lobo" and hp * 2 <= hp_max and mana < 3:
		return "mana"
	if hero_id == "hildur" and _counter_available() and mana < 2:
		return "mana"
	if hero_id == "hildur" and guard == 0 and not _counter_available():
		return "escudo"
	if (hero_id == "theobald" and mana < max_mana - 2) or (hero_id == "elowen" and mana < 2):
		return "mana"
	return "escudo" if combo_first == "espada" else "espada"


func _auto_power_slot() -> int:
	match hero_id:
		"ulf":
			if hero_subclass == "lobo" and hp * 2 <= hp_max:
				return 2 if mana >= 3 else -1
			if mana >= 3 and furia_left == 0:
				return 0
		"hildur":
			if hp <= hp_max - 6 and mana >= 3 and (not _counter_available() or hp <= hp_max / 3):
				return 0
			if _counter_available() and mana >= 2:
				return 1
		"theobald":
			var danger := hp * 2 <= hp_max or enemies.any(func(e): return e.hp > 0 and e.initiative >= 0.5)
			var budget := mana - (Rules.SHIELD_COST if shield_enabled and danger else 0)
			if ultimate_rune.get("id") == "gran_bola_fuego" and budget >= _power_cost(ultimate_rune, 3):
				return 3
			if budget >= 2:
				return 0
		"elowen":
			if mana < 2:
				return -1
			if not _mark_available():
				return 0
			var kinds := _combo_options()
			if not prepared.has("espinas"):
				return 1 if kinds.size() >= 2 else -1
			kinds.erase(combo_first)
			if combo_first != "" and not kinds.is_empty():
				var skill := str(subclass_rune.get("id", ""))
				if skill in ["flecha_doble", "balsamo"] and mana >= int(subclass_rune.cost) and not prepared.has(skill):
					if skill == "flecha_doble" or (hp < hp_max and (combo_first == "pocion" or kinds.has("pocion"))):
						return 2
	return -1


func _combo_options() -> Dictionary:
	var options := {}
	for cell in gems:
		if traps.get(cell, {}).get("kind") == "telarana" or specials.has(cell):
			continue
		for offset in [Vector2i.RIGHT, Vector2i.DOWN]:
			var other: Vector2i = cell + offset
			if not gems.has(other) or specials.has(other) or traps.get(other, {}).get("kind") == "telarana":
				continue
			var first := str(gems[cell].get_meta("kind"))
			var second := str(gems[other].get_meta("kind"))
			if first == second:
				continue
			gems[cell].set_meta("kind", second)
			gems[other].set_meta("kind", first)
			var kind := _active_match_kind(_find_matches())
			gems[cell].set_meta("kind", first)
			gems[other].set_meta("kind", second)
			if kind != "" and not options.has(kind):
				options[kind] = [cell, other]
	return options


func _hero_lesson(hid: String) -> void:
	var sheet := Rules.get_hero(hid)
	var body := _new_power_dialog(I18n.pick("Practica con %s", "Practice with %s") % sheet.name, 750)
	var text := RuneUi.label_text("", 22, RuneUi.CREAM)
	text.custom_minimum_size.y = 112
	body.add_child(text)
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.columns = 3
	body.add_child(grid)
	var cells := ["espada", "oro", "espada", "pocion", "espada", "mana"]
	var state := {"selected": -1, "step": 0}
	var kinds: Array = {"ulf": ["espada", "espada"], "hildur": ["escudo", "mana"], "theobald": ["mana", "mana"], "elowen": ["escudo", "espada"]}[hid]
	var rng_example := RandomNumberGenerator.new()
	rng_example.seed = 9
	var prompts := {
		"ulf": [I18n.pick("Une las espadas. El dado decidirá si aciertas al goblin.", "Match swords. The die decides whether you hit the goblin."), I18n.pick("Ahora prueba la misma jugada con Furia preparada.", "Now try the same move with Rage prepared.")],
		"hildur": [I18n.pick("Une los escudos antes de que ataque el goblin.", "Match shields before the goblin attacks."), I18n.pick("El goblin ha consumido tu Guardia. Une maná para pagar Castigo.", "The goblin consumed your Guard. Match mana to pay for Smite.")],
		"theobald": [I18n.pick("Une maná para preparar Proyectil. Cada grupo de tres gemas moradas te da tres puntos.", "Match mana to prepare Missile. Three purple gems give you three mana."), I18n.pick("Tras lanzar Proyectil te queda 1 punto de maná. Necesitas 3 para que Escudo te proteja.", "After spending 2 mana on Missile you have 1 left. You need 3 mana for Shield to protect you.")],
		"elowen": [I18n.pick("En esta práctica ya has activado Espinas y renovado Presa a tres jugadas. Empieza uniendo escudos.", "In this lesson you have activated Thorns and renewed Mark for three moves. Start by matching shields."), I18n.pick("Ahora une espadas. Al cambiar de tipo en dos movimientos seguidos, ganas una flecha adicional.", "Now match swords. Two consecutive moves of different types earn an extra arrow.")]
	}
	var result := RuneUi.label_text("", 19, Color.WHEAT)
	result.custom_minimum_size.y = 84
	var draw_step := func():
		var kind: String = kinds[state.step]
		cells[0] = kind
		cells[2] = kind
		cells[4] = kind
		cells[5] = "estrella"
		for i in 6:
			grid.get_child(i).icon = gem_tex[cells[i]]
			grid.get_child(i).modulate = Color.GOLD if state.selected == i else Color.WHITE
		text.text = prompts[hid][state.step]
	for i in 6:
		var button := Button.new()
		button.custom_minimum_size = Vector2(124, 112)
		RuneUi.button_skin(button)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(button)
		button.pressed.connect(func():
			if state.selected < 0:
				state.selected = i
				draw_step.call()
				return
			var first := int(state.selected)
			state.selected = -1
			if not ((i == 1 and first == 4) or (i == 4 and first == 1)):
				result.text = I18n.pick("Prueba con la gema central de abajo y la moneda que está justo encima.", "Try the middle gem on the bottom and the coin directly above it.")
				draw_step.call()
				return
			result.text = I18n.pick("Has completado el movimiento.", "You completed the move.")
			if hid == "ulf":
				var hit := Rules.resolve_hero_attack(rng_example, hid, 12, 0, {"furia": state.step == 1})
				result.text = I18n.pick("Ulf ha tirado %d y ha causado %d puntos de daño.", "Ulf rolled %d and dealt %d damage.") % [hit.d20, hit.damage]
			if state.step == 0:
				state.step = 1
				draw_step.call()
			else:
				grid.get_child(1).icon = gem_tex[kinds[1]]
				grid.get_child(4).icon = gem_tex["oro"]
				for child in grid.get_children():
					child.disabled = true
				var endings := {"ulf": I18n.pick("Furia refuerza el daño cuando aciertas.", "Rage boosts damage when you hit."), "hildur": I18n.pick("Puedes gastar 2 puntos de ese maná para responder al agresor.", "You can spend 2 of that mana to strike back."), "theobald": I18n.pick("Ya tienes 4 puntos de maná. Si lanzas Proyectil, te quedarán 2 y necesitarás 1 más para que Escudo bloquee un golpe.", "You have 4 mana. Casting Missile leaves you with 2, one short of the 3 needed to block a hit."), "elowen": I18n.pick("Has atacado con espadas y Espinas ha disparado a la presa.", "You attacked with swords and Thorns fired at your prey.")}
				text.text = endings[hid]
		)
	body.add_child(result)
	result.text = I18n.pick("Toca dos gemas vecinas para intercambiarlas. Puedes salir en cualquier momento.", "Tap two neighboring gems to swap them. You can leave at any time.")
	_power_button(body, I18n.pick("Repetir la práctica", "Repeat the lesson"), func():
		state.step = 0
		state.selected = -1
		rng_example.seed = 9
		result.text = ""
		for child in grid.get_children():
			child.disabled = false
		draw_step.call())
	draw_step.call()


func _crack_shells(matches: Dictionary) -> void:
	for cell in traps.keys():
		if traps[cell].kind != "coraza":
			continue
		var touched := matches.has(cell)
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			touched = touched or matches.has(cell + direction)
		if not touched:
			continue
		traps[cell].layers -= 1
		if traps[cell].layers > 0:
			traps[cell].label.text = "◆ 1"
		else:
			_clear_cell_hazards(cell)
			for foe in enemies:
				if foe.hp > 0 and foe.get_meta("enemy_id", "") == "golem":
					await _power_damage(foe, 6)
					break

func _open_options() -> void:
	options = Options.new()
	add_child(options)
	options.selected.connect(_option_selected)
	options.open(sfx, title_overlay.visible)


func _option_selected(action: String) -> void:
	if action in ["story_3","story_4","story_5"] and not _prepare_story(int(action.get_slice("_",1))):
		options.warning.show()
		return
	if action in ["combat_55", "combat_70", "combat_80"] and not _prepare_stage(int(action.get_slice("_", 1))):
		options.warning.show()
		return
	if action == "casual_57" and not _prepare_casual():
		options.warning.show()
		return
	options.queue_free()
	options = null
	match action:
		"imported":
			get_tree().reload_current_scene()
		"language":
			I18n.set_lang("es" if I18n.is_en() else "en")
			get_tree().reload_current_scene()
		"reset":
			_open_reset_confirm(true)
		"story_3", "story_4", "story_5":
			title_overlay.hide()
			_show_cheat_chapter(exp_state)
			var intro := "intro_cap%d" % int(exp_state.chapter)
			if action != "story_3" and not Expedition.has_seen_dialogue(exp_state,intro):
				Expedition.mark_dialogue_seen(exp_state,intro)
				Expedition.save_state(exp_state)
				_start_dialogue(intro)
		"combat_55", "combat_70", "combat_80":
			title_overlay.hide()
			_clear_death_saves()
			_choose_level(int(action.get_slice("_", 1)))
		"casual_57":
			get_tree().set_meta("casual_jump", 57)
			get_tree().change_scene_to_file("res://scenes/casual.tscn")


func _prepare_story(chapter := 3) -> bool:
	var next := Expedition.open_chapter_with_cheats(exp_state, chapter)
	var id := str(next.hero_id)
	# Apply only missing upgrades, with Fortitude at 2 and Might at 4 and 5.
	for level in range(int(next.level) + 1, 6):
		if level == 2:
			next.bonus_ac += 1
			next.bonus_max_hp += 5
		elif level == 3:
			next.bonus_max_hp += 3
		else:
			next.bonus_atk += 1
			next.bonus_damage += 1
			next.bonus_max_hp += 2
			next.extra_attack = level >= 5
		next.level = level
	if Expedition.get_hero_subclass(next, id).is_empty():
		Expedition.set_hero_subclass(next, id, Rules.get_subclasses(id)[0].id)
	next.xp = maxi(next.xp, Rules.LEVEL_XP[5])
	next.max_hp = int(Rules.get_hero(id).hp) + int(next.bonus_max_hp)
	next.hp = next.max_hp
	next.tutorial_done = true
	Expedition.mark_dialogue_seen(next, "intro_historia")
	if not Expedition.save_state(next):
		return false
	exp_state = next
	return true


func _prepare_stage(stage: int) -> bool:
	var next := level_progress.duplicate(true)
	var selected := str(next.get("hero_id","ulf"))
	var progress := CombatLevels.get_hero_progress(next, selected)
	var target_level := CombatLevels.expected_hero_level(stage)
	next.unlocked_until = maxi(next.unlocked_until, stage)
	next.hero_id = selected
	CombatLevels.add_hero_xp(next, selected, maxi(0, CombatLevels.LEVEL_XP[target_level] - int(progress.xp)))
	for level in range(int(progress.level) + 1, target_level + 1):
		CombatLevels.apply_hero_levelup(next, selected, level, 1 if level in [4, 5] else 0, "")
	if not CombatLevels.save_progress(next):
		return false
	level_progress = next
	_apply_hero(selected)
	return true


func _prepare_casual() -> bool:
	var save := CasualSave.new()
	return save.commit(func(progress: CasualProgress):
		progress.data.visto = true
		progress.data.nivel = maxi(progress.data.nivel, 57)
		var lessons: Array = CasualData.cfg().calendario.keys() + CasualData.cfg().potenciadores.ids
		for n in CasualLevels.fixed():
			var definition: Dictionary = CasualLevels.fixed()[n]
			if definition.has("guia"):
				lessons.append("guia_%d" % n)
			if definition.has("presenta"):
				lessons.append(definition.presenta)
		for lesson in lessons:
			if lesson not in progress.data.tutoriales:
				progress.data.tutoriales.append(lesson)
	) == OK
