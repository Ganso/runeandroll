extends Control

signal completed(won: bool)
signal changed
const Puzzle = preload("res://scripts/sim/poleas.gd")
const CENTERS := [Vector2(62,55),Vector2(288,55),Vector2(514,55),Vector2(514,275),Vector2(288,275),Vector2(62,275)]
const WHEEL := preload("res://assets/ui/river_gate.png")
const RADIUS := 45
var puzzle := Puzzle.new()
var hint := -1
var last := -1
var leaving := false
var actions: Array[Panel] = []
var details: Label
var heading: Label
var summary: Label
var wheel_tweens := {}
var angles := [0.0,0.0,0.0,0.0,0.0,0.0]


func _ready() -> void:
	heading = _text(self,Vector2(0,-61),Vector2(576,48),24)
	summary = _text(self,Vector2(123,115),Vector2(330,99),21)
	details = _text(self,Vector2(0,331),Vector2(576,85),18)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	RuneUi.reading_label(details)
	for i in 4:
		var btn := Panel.new()
		btn.position = Vector2((i%3)*194,422) if i < 3 else Vector2(0,497)
		btn.size = Vector2(188 if i < 3 else 576,60)
		btn.add_theme_stylebox_override("panel",RuneUi.box(RuneUi.BUTTON,RuneUi.BLUE,14,2))
		add_child(btn)
		_text(btn,Vector2.ZERO,btn.size,19)
		actions.append(btn)


func _text(parent: Control, at: Vector2, area: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.size = area
	label.add_theme_font_override("font",RuneUi.SANS)
	label.add_theme_font_size_override("font_size",font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func start(rng: RandomNumberGenerator, chapter: int, tide: int) -> void:
	puzzle.setup(rng,chapter,tide)
	hint = -1
	last = -1
	leaving = false
	show()
	refresh()


func _center(i: int) -> Vector2:
	return (CENTERS[i]+CENTERS[(i+1)%6])*0.5


func _linked(i: int, edge: int) -> bool:
	return edge >= 0 and (i == edge or i == (edge+1)%6)


func _draw() -> void:
	if puzzle.values.is_empty():
		return
	for i in 6:
		var a: Vector2 = CENTERS[i]
		var b: Vector2 = CENTERS[(i+1)%6]
		draw_line(a,b,Color("422a20"),12,true)
		draw_line(a,b,RuneUi.GOLD if i == hint else Color("af8051"),5,true)
	for i in 6:
		var pt: Vector2 = CENTERS[i]
		var value: int = puzzle.values[i]
		var done: bool = value == puzzle.goal
		var tint := Color("78f8c7") if done else RuneUi.CREAM
		var frame := Color("ffda53") if _linked(i,hint) else (Color("9acaff") if _linked(i,last) else tint)
		draw_style_box(RuneUi.box(Color("14463f") if done else Color("312443"),frame,17,4),Rect2(pt-Vector2(51,50),Vector2(102,100)))
		draw_string(RuneUi.SERIF,pt+Vector2(-50,8),str(value),HORIZONTAL_ALIGNMENT_CENTER,100,39,tint)
		draw_string(RuneUi.SANS,pt+Vector2(-50,37),"→ %d" % (1+value%puzzle.goal),HORIZONTAL_ALIGNMENT_CENTER,100,20,tint)
		var center := _center(i)
		var accent := Color("ffda53") if i == hint else (Color("9acaff") if i == last else Color("be8851"))
		draw_circle(center,RADIUS+2,accent)
		draw_circle(center,RADIUS-3,Color("322134"))
		draw_set_transform(center,angles[i])
		draw_texture_rect(WHEEL,Rect2(-39,-39,78,78),false)
		draw_set_transform(Vector2.ZERO)
		if i == hint:
			draw_arc(center,RADIUS+7,0,TAU,48,Color.GOLD,4,true)


func _animate(i: int, direction: int) -> void:
	if wheel_tweens.has(i):
		wheel_tweens[i].kill()
	var tween := create_tween()
	wheel_tweens[i] = tween
	tween.tween_method(func(angle: float):
		angles[i] = angle
		queue_redraw(),float(angles[i]),float(angles[i])+direction*TAU/puzzle.goal,0.24).set_trans(Tween.TRANS_SINE)


func tap(pos: Vector2) -> void:
	var local := pos-global_position
	var won: bool = puzzle.solved()
	if not leaving and not won:
		for i in 6:
			if local.distance_to(_center(i)) <= RADIUS+7:
				puzzle.turn(i)
				last = i
				hint = -1
				_animate(i,1)
				changed.emit()
				refresh()
				return
		for at in CENTERS:
			if Rect2(at-Vector2(51,50),Vector2(102,100)).has_point(local):
				details.text = I18n.t("pulley_tap")
				return
	for i in actions.size():
		if not actions[i].visible or not actions[i].get_global_rect().has_point(pos):
			continue
		match i:
			0:
				if puzzle.history.is_empty():
					return
				last = puzzle.history.back()
				puzzle.undo()
				hint = -1
				_animate(last,-1)
			1:
				if leaving:
					leaving = false
				elif not won:
					hint = puzzle.solution()[0]
					last = -1
			2:
				while not puzzle.history.is_empty():
					puzzle.undo()
				last = -1
				hint = -1
			3:
				if won or leaving:
					hide()
					completed.emit(won)
					return
				leaving = true
				hint = -1
		refresh()
		return


func refresh() -> void:
	var won: bool = puzzle.solved()
	heading.text = I18n.t("pulley_goal",[puzzle.goal])
	heading.add_theme_color_override("font_color",RuneUi.GOLD)
	summary.text = I18n.t("pulley_moves",[puzzle.history.size(),puzzle.optimum])
	details.text = I18n.t("pulley_leave" if leaving else ("pulley_win" if won else ("pulley_hint" if hint >= 0 else "pulley_preview")))
	if won and puzzle.history.size() == puzzle.optimum:
		details.text = I18n.t("pulley_perfect")
	var names := ["pulley_undo","pulley_back" if leaving else "pulley_help","pulley_reset","road_claim" if won else ("road_skip" if leaving else "pulley_pass")]
	for i in 4:
		actions[i].get_child(0).text = I18n.t(names[i])
		actions[i].visible = i == 3 or (i == 1 if leaving else not won)
		actions[i].modulate.a = 0.45 if i in [0,2] and puzzle.history.is_empty() else 1.0
	actions[3].add_theme_stylebox_override("panel",RuneUi.box(Color("184d43") if won else RuneUi.BUTTON,RuneUi.GOLD,14,2))
	queue_redraw()
