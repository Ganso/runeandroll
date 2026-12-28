extends SceneTree
## Headless unit tests for bilingual localization (I18n).
## Run: ~/bin/godot-4-fp --headless --path . --script tests/test_i18n.gd

var failures := 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failures += 1


func _init() -> void:
	I18n.set_lang("es", false)
	_check(not I18n.is_en() and I18n.lang() == "es", "set_lang es")
	_check(I18n.pick("Hola", "Hello") == "Hola", "pick es")

	I18n.set_lang("en", false)
	_check(I18n.is_en() and I18n.lang() == "en", "set_lang en")
	_check(I18n.pick("Hola", "Hello") == "Hello", "pick en")

	# Verify all rune names (base, subclass, ultimate) <= 10 chars in both ES and EN.
	for code in ["es", "en"]:
		I18n.set_lang(code, false)
		var table := I18n._load_table(code)
		for enemy in Rules.ENEMIES:
			_check(table.has("foe_" + enemy) and table.has("foe_name_" + enemy), "Enemy help " + enemy)
		for chapter in range(1,5):
			for node in Expedition.chapter_nodes(chapter):
				if node.type == "suceso":
					_check(table.has("road_" + node.id), "Road scene " + node.id)
		for hid in ["ulf", "hildur", "theobald", "elowen"]:
			var hd := Rules.get_hero(hid)
			for r in hd["runes"]:
				var rn := str(r["name"])
				_check(rn != "" and rn.length() <= 10, "[%s] %s base rune '%s' len <= 10" % [code, hid, rn])
			for s in Rules.get_subclasses(hid):
				var srn := str(s["rune"]["name"])
				_check(srn != "" and srn.length() <= 10, "[%s] %s subclass rune '%s' len <= 10" % [code, hid, srn])
			var ult := Rules.get_ultimate_rune(hid)
			var urn := str(ult["name"])
			_check(urn != "" and urn.length() <= 10, "[%s] %s ultimate rune '%s' len <= 10" % [code, hid, urn])

	# Verify Dialogues, CombatLevels, Expedition, and BoardShapes switch cleanly to EN.
	I18n.set_lang("en", false)
	var dlg := Dialogues.scene("intro_historia", "theobald")
	_check(dlg.size() == 4 and str(dlg[0]["speaker"]) == "Cosmo" and str(dlg[3]["speaker"]) == "Theobald", "Dialogues EN speakers")
	_check(CombatLevels.episode_name(0) == "Oldmoss Trails" and CombatLevels.tag_label("jefe") == "Boss" and CombatLevels.tag_label("normal") == "Standard", "CombatLevels EN")
	_check(BoardShapes.shape_label("cuadro8") == "Classic" and BoardShapes.shape_label("esquinas") == "Corners", "BoardShapes EN")
	var nodes := Expedition.chapter_nodes()
	_check(str(nodes[0]["title"]) == "Forest Clearing", "Expedition EN node title")
	var tut_intro := BoardShapes.tutorial_intro()
	var tut_step1 := BoardShapes.tutorial_step(1)
	_check(str(tut_intro.get("titulo", "")) == "Welcome to Rune & Roll", "Tutorial EN intro")
	_check(str(tut_step1.get("titulo", "")).begins_with("Step 1:"), "Tutorial EN step 1")

	# Switch back to ES and confirm tutorial, shapes & dialogues switch back.
	I18n.set_lang("es", false)
	_check(BoardShapes.shape_label("cuadro8") == "Clásico" and CombatLevels.tag_label("normal") == "Normal", "BoardShapes/Tag ES")
	_check(str(BoardShapes.tutorial_intro().get("titulo", "")) == "Bienvenido a Rune & Roll", "Tutorial ES intro")
	_check(str(Dialogues.scene("intro_historia", "theobald")[0]["speaker"]) == "Cosme", "Dialogues ES speaker")

	if failures > 0:
		print("I18N TESTS FAILED: %d" % failures)
		quit(1)
		return
	print("ALL I18N TESTS PASSED (es/en runes <= 10, Dialogues, CombatLevels, Expedition, Tutorial)")
	quit(0)
