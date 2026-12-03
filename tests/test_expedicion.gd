extends SceneTree

const TEST_SAVE := "user://test_expedicion_tmp.json"


func _init() -> void:
	_test_chapter_1_route()
	_test_skill_check()
	_test_campfire_and_shop()
	_test_advance_and_save_load()
	Expedition.clear_save(TEST_SAVE)
	print("ALL EXPEDITION TESTS PASSED")
	quit(0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		quit(1)


func _test_chapter_1_route() -> void:
	var nodes := Expedition.chapter_nodes()
	_assert(nodes.size() == 6, "Chapter 1 must have 6 nodes")
	_assert(nodes[0]["type"] == "combate", "Node 0 must be combate")
	_assert(nodes[1]["type"] == "suceso", "Node 1 must be suceso")
	_assert(nodes[2]["type"] == "elite", "Node 2 must be elite")
	_assert(nodes[3]["type"] == "hoguera", "Node 3 must be hoguera")
	_assert(nodes[4]["type"] == "tienda", "Node 4 must be tienda")
	_assert(nodes[5]["type"] == "jefe", "Node 5 must be jefe")
	_assert(bool(nodes[5]["boss"]) == true, "Node 5 must have boss=true")


func _test_skill_check() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for _i in 20:
		var res := Expedition.resolve_skill_check(rng, 3, 11)
		_assert(int(res["roll"]) >= 1 and int(res["roll"]) <= 20, "d20 in 1..20")
		_assert(int(res["total"]) == int(res["roll"]) + 3, "total = roll + mod")
		_assert(bool(res["success"]) == (int(res["total"]) >= 11), "success matches DC 11")


func _test_campfire_and_shop() -> void:
	var st := Expedition.new_run("hildur")
	st["hp"] = 8
	st["max_hp"] = 18
	var camp := Expedition.apply_campfire(st, 18, 0.45)
	_assert(int(camp["healed"]) == 8, "Campfire heals 45% of 18 = 8")
	_assert(int(st["hp"]) == 16, "HP updated to 16")

	st["gold"] = 25
	var buy_hp := Expedition.buy_shop_item(st, "amuleto_roble", 18)
	_assert(bool(buy_hp["ok"]), "Can buy amuleto_roble")
	_assert(int(st["gold"]) == 13, "Gold deducted")
	_assert(int(st["bonus_max_hp"]) == 3, "Bonus max HP +3")
	_assert(int(st["hp"]) == 19, "HP healed +3 up to 21")

	var buy_dmg := Expedition.buy_shop_item(st, "piedra_afilado", 18)
	_assert(not bool(buy_dmg["ok"]), "Cannot buy piedra_afilado with 13 gold")
	_assert(int(st["gold"]) == 13, "Gold unchanged on failed buy")


func _test_advance_and_save_load() -> void:
	var st := Expedition.new_run("ulf")
	st["gold"] = 33
	Expedition.advance_node(st)
	_assert(int(st["node_index"]) == 1, "Advanced to node 1")
	_assert(st["completed"].size() == 1 and int(st["completed"][0]) == 0, "Node 0 marked completed")
	_assert(Expedition.save_state(st, TEST_SAVE), "Save succeeds")
	var loaded := Expedition.load_state(TEST_SAVE)
	_assert(str(loaded.get("hero_id", "")) == "ulf", "Loaded hero_id matches")
	_assert(int(loaded.get("gold", 0)) == 33, "Loaded gold matches")
	_assert(int(loaded.get("node_index", -1)) == 1, "Loaded node_index matches")
