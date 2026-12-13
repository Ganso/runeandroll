extends SceneTree
## Headless unit tests for Dialogues and 0.9.0 portrait assets.
## Run: ~/bin/godot-4-fp --headless --path . --script tests/test_dialogos.gd

var failures := 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failures += 1


func _init() -> void:
	I18n.set_lang("es", false)
	_check(Dialogues.hero_display_name("theobald") == "Teobaldo", "theobald displays as Teobaldo in ES")
	_check(Dialogues.hero_display_name("ulf") == "Ulf", "ulf displays as Ulf")

	for sid in ["intro_historia", "jefe_rasca", "victoria_cap1"]:
		for hid in ["ulf", "hildur", "theobald", "elowen"]:
			var lines := Dialogues.scene(sid, hid)
			_check(lines.size() >= 2, "%s/%s has at least 2 lines" % [sid, hid])
			for ln in lines:
				_check(str(ln.get("speaker", "")) != "", "speaker non-empty in %s" % sid)
				_check(str(ln.get("text", "")) != "", "text non-empty in %s" % sid)
				var pfile := str(ln.get("portrait", ""))
				_check(FileAccess.file_exists("res://assets/ui/" + pfile), "portrait exists: " + pfile)

	for pid in ["cosme", "brunilda", "rasca", "morduk", "brom", "ortiga", "zarza", "rigoberta"]:
		_check(FileAccess.file_exists("res://assets/ui/retrato_%s.png" % pid), "0.9.0 portrait exists: " + pid)

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for _i in 6:
		_check(Dialogues.cosme_retry_line(rng) != "", "cosme_retry_line returns non-empty string")

	var st := Expedition.new_run("ulf")
	_check(not Expedition.has_seen_dialogue(st, "intro_historia"), "fresh run has not seen intro_historia")
	Expedition.mark_dialogue_seen(st, "intro_historia")
	_check(Expedition.has_seen_dialogue(st, "intro_historia"), "marked dialogue is recorded as seen")

	if failures > 0:
		print("TESTS FAILED: %d" % failures)
		quit(1)
		return
	print("ALL DIALOGUE TESTS PASSED (3 scenes x 4 heroes, 8 NPC portraits, seen tracking)")
	quit(0)
