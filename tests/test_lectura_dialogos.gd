extends SceneTree
var failures := 0

func _initialize():
	call_deferred("_run")


func check(label: Label, available: float) -> void:
	if label.get_minimum_size().y > available:
		push_error("%d > %d: %s" % [label.get_minimum_size().y,available,label.text])
		failures += 1


func _run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for lang in ["es","en"]:
		I18n.set_lang(lang,false)
		for large in [false,true]:
			g.sfx.set_option("large_text",large)
			var body: Label = g.dialogue_body_lbl
			assert(body.get_theme_font_size("font_size") == (21 if large else 17))
			var count := 0
			for scene in ["intro_cap4","jefe_bell","victoria_cap4","victoria_mareas","boat_2","boat_3","boat_4","boat_5","boat_6","boat_7","boat_8","boat_9","boat_10","boat_11","intro_cap3","c3_lock_intro","c3_fire_intro","jefe_wheel","victoria_cap3","intro_historia","jefe_rasca","victoria_cap1","intro_cap2","jefe_cripta","jefe_morduk","victoria_cap2"]:
				for hero in Rules.HEROES:
					var lines := Dialogues.scene(scene,hero)
					assert(not lines.is_empty())
					for line in lines:
						body.text = line.text
						check(body,128)
						count += 1
			for step in 5:
				body.text = I18n.t("casual_menu_%d" % step)
				check(body,128)
			var rng := RandomNumberGenerator.new()
			rng.seed = 111
			var seen := {}
			for i in 64:
				g.cosme_quote_lbl.text = Dialogues.cosme_retry_line(rng)
				seen[g.cosme_quote_lbl.text] = true
				check(g.cosme_quote_lbl,96)
			assert(seen.size() == 4)
			var cards := [BoardShapes.tutorial_intro()]
			for step in BoardShapes.tutorial_steps():
				for item in step.guia:
					if item.has("parrafos"):
						cards.append(item)
			for card in cards:
				g._show_tut_card(card.get("titulo",""),card.parrafos)
				check(g.tut_card_body,g.tut_card_btn_ok.position.y-84)
				assert(g.tut_card_panel.position.y >= 0)
			for chapter in [1,2,3,4]:
				g.exp_state.chapter = chapter
				var nodes := Expedition.chapter_nodes(chapter)
				for idx in nodes.size():
					g.exp_state.last_node = idx
					for dest in Expedition.available_node_indices(g.exp_state):
						g._open_node_preview(dest)
						assert(g.node_preview_icon.texture != null)
						if chapter == 4 and nodes[dest].type == "suceso":
							assert(g.node_preview_icon.texture.resource_path.ends_with("retrato_zarza.png"))
						check(g.node_preview_body,g.preview_actions[0].position.y-126)
						assert(g.node_preview_panel.get_global_rect().end.y < g.H)
					var node: Dictionary = nodes[idx]
					if node.type in ["suceso","hoguera"]:
						var label: Label = g.event_body if node.type == "suceso" else g.camp_body
						label.text = g._road_terms(node)
						var panel: Panel = label.get_parent()
						g.road_choices[panel][1].show()
						g._layout_road(panel)
						assert(panel.position.y >= 0)
						check(label,g.road_choices[panel][0].position.y-label.position.y-10)
						assert(panel.get_global_rect().end.y < g.H)
			g._start_balance()
			var wheels = g.pulleys
			check(g.event_body,wheels.position.y+wheels.heading.position.y-g.event_body.position.y)
			for key in ["pulley_perfect","pulley_preview","pulley_hint","pulley_win","pulley_leave","pulley_tap"]:
				wheels.details.text = I18n.t(key)
				check(wheels.details,wheels.actions[0].position.y-wheels.details.position.y)
			assert(g.event_panel.position.y > 0 and g.event_panel.get_global_rect().end.y < g.H)
			wheels.hide()
			print(lang," large=",large," lines=",count," cards=",cards.size())
	g.queue_free()
	await process_frame
	quit(failures)
