extends RefCounted

const Storage = preload("res://scripts/sim/secure_save.gd")
const LAST := "user://resume.json"
const LIMIT := 1048576


static func snapshot() -> Dictionary:
	var story := Expedition.load_state()
	var casual := CasualSave.new()
	if casual.load_error != OK or (story.is_empty() and FileAccess.file_exists(Expedition.SAVE_PATH)):
		return {}
	var resume := Storage.read(LAST, func(d): return d.has("mode"))
	return {"story": Expedition.new_run() if story.is_empty() else story,
		"stages": CombatLevels.load_progress(), "last": resume,
		"casual": {"schema": CasualSave.VERSION, "generator": CasualSave.GENERATOR, "progress": casual.progress.data}}


static func encode(data: Dictionary) -> String:
	var raw := JSON.stringify(data).to_utf8_buffer()
	if raw.size() > LIMIT or not valid(data):
		return ""
	var payload := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	return "RR1." + payload.sha256_text().left(16) + "." + payload


static func decode(code: String) -> Dictionary:
	if code.length() > 2 * LIMIT:
		return {}
	var parts := code.strip_edges().replace("\n","").replace("\r","").split(".")
	if parts.size() != 3 or parts[0] != "RR1" or parts[1] != parts[2].sha256_text().left(16):
		return {}
	var raw := Marshalls.base64_to_raw(parts[2]).decompress_dynamic(LIMIT, FileAccess.COMPRESSION_DEFLATE)
	var value: Variant = JSON.parse_string(raw.get_string_from_utf8())
	return value if value is Dictionary and valid(value) else {}


static func _integer(x: Variant, low := 0, high := 2147483647) -> bool:
	return (x is int or x is float) and x >= low and x <= high and floor(x) == x


static func _matches(data: Dictionary, defaults: Dictionary) -> bool:
	for key in defaults:
		if defaults[key] is int:
			if not _integer(data.get(key), mini(0, defaults[key])):
				return false
		elif typeof(data.get(key)) != typeof(defaults[key]):
			return false
	return true


static func valid(data: Dictionary) -> bool:
	for key in ["story","stages","casual","last"]:
		if not data.get(key) is Dictionary:
			return false
	var story: Dictionary = data.story
	var stages: Dictionary = data.stages
	if not _matches(story, Expedition.new_run()) or story.version != 1 or not Rules.HEROES.has(story.hero_id):
		return false
	if not Expedition._valid_save(story) or Expedition.current_node(story).is_empty():
		return false
	var count := Expedition.chapter_nodes(story.chapter).size()
	for index in story.completed:
		if not _integer(index,0,count-1):
			return false
	if story.last_node >= count or story.level < 1:
		return false
	if not _matches(stages,CombatLevels.default_progress()) or stages.v != 4 or stages.unlocked_until < 1 or stages.unlocked_until > 1000000:
		return false
	if not Rules.HEROES.has(stages.get("hero_id","ulf")) or not _matches(stages.shop, CombatLevels.default_shop()):
		return false
	for id in Rules.HEROES:
		if not _integer(stages.get("league_" + id,0),0,2):
			return false
	for id in stages.heroes:
		if not Rules.HEROES.has(id) or not stages.heroes[id] is Dictionary or not _matches(stages.heroes[id],CombatLevels.default_hero_progress()):
			return false
	for field in ["stars","fails"]:
		for key in stages[field]:
			if not str(key).is_valid_int() or not _integer(stages[field][key],0,3 if field == "stars" else 1000000):
				return false
	if not data.last.is_empty() and (data.last.get("mode") not in ["casual","story","stage"] or not _integer(data.last.get("index"))):
		return false
	if not CasualSave.new("user://validation_only")._valid(data.casual):
		return false
	var p: Dictionary = data.casual.progress
	if p.nivel > 1000000 or not _matches(p.stats,CasualProgress.fresh().stats):
		return false
	var run: Dictionary = p.en_curso
	if not run.is_empty():
		if JSON.stringify(run.definicion) != JSON.stringify(JSON.parse_string(JSON.stringify(CasualLevels.generate(int(run.nivel))))):
			return false
		if run.tablero.colores > 10 or run.tablero.mov > 10000:
			return false
		for objective in run.tablero.objetivos:
			if not objective is Dictionary:
				return false
	return true


const BACKUP := "user://previous.rr"
const PENDING := "user://pending.rr"


static func _write(data: Dictionary) -> bool:
	var paths := {"story": Expedition.SAVE_PATH, "stages": CombatLevels.SAVE_PATH, "casual": CasualSave.PATH, "last": LAST}
	for key in paths:
		var path: String = paths[key]
		if data[key].is_empty():
			Storage.clear(path)
			if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
				return false
			continue
		for suffix in ["", ".bak"]:
			if Storage._replace(path + suffix, JSON.stringify(data[key])) != OK:
				return false
	return true


static func recover() -> bool:
	if not FileAccess.file_exists(PENDING):
		return true
	var old := decode(FileAccess.get_file_as_string(PENDING))
	return not old.is_empty() and _write(old) and DirAccess.remove_absolute(PENDING) == OK


static func install(data: Dictionary) -> bool:
	if not valid(data) or FileAccess.file_exists(PENDING):
		return false
	var old := encode(snapshot())
	if old.is_empty() or Storage._replace(BACKUP, old) != OK or Storage._replace(PENDING, old) != OK:
		return false
	if _write(data) and DirAccess.remove_absolute(PENDING) == OK:
		return true
	recover()
	return false
