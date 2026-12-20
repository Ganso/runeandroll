extends SceneTree
const Saves = preload("res://scripts/sim/partidas.gd")

func _initialize():
	if not OS.get_environment("XDG_DATA_HOME").contains("rr-nav-"):
		quit(1)
		return
	var casual := CasualSave.new()
	assert(casual.start(1) == OK)
	var data := Saves.snapshot()
	var code := Saves.encode(data)
	assert(not code.is_empty())
	var parsed := Saves.decode(code)
	assert(JSON.stringify(parsed) == JSON.stringify(JSON.parse_string(JSON.stringify(data))))
	assert(Saves.decode(code.left(-4)).is_empty())
	assert(Saves.decode(code.replace("RR1.","RR2.")).is_empty())
	parsed.story.gold = 765
	assert(Saves.install(parsed))
	assert(Expedition.load_state().gold == 765)
	assert(Saves.Storage._replace(Saves.PENDING,code) == OK)
	assert(Saves.recover())
	assert(Expedition.load_state().gold == data.story.gold)
	assert(not FileAccess.file_exists(Saves.PENDING))
	data.story.hero_id = "?"
	assert(not Saves.valid(data))
	parsed.casual.progress.en_curso.tablero.mask = ""
	assert(not Saves.valid(parsed))
	print("Round trip OK ",code.length())
	quit()
