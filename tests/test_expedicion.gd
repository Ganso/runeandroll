extends SceneTree

const TEST_SAVE := "user://test_expedicion_tmp.json"


func _init() -> void:
	_test_chapter_1_route()
	_test_chapter_3_route()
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
	_assert(nodes.size() == 7, "Chapter 1 must have 7 nodes")
	_assert(nodes[0]["type"] == "combate", "Node 0 must be combate")
	_assert(nodes[1]["type"] == "suceso", "Node 1 must be suceso")
	_assert(nodes[2]["type"] == "combate", "Node 2 must be combate")
	_assert(nodes[3]["type"] == "elite", "Node 3 must be elite")
	_assert(nodes[4]["type"] == "tienda", "Node 4 must be tienda")
	_assert(nodes[5]["type"] == "hoguera", "Node 5 must be hoguera")
	_assert(nodes[6]["type"] == "jefe", "Node 6 must be jefe")
	_assert(bool(nodes[6]["boss"]) == true, "Node 6 must have boss=true")
	for nd in nodes:
		_assert(str(nd.get("preview", "")) != "", "Node %s has preview text" % str(nd.get("id", "")))
	for nd2 in Expedition.chapter_nodes(2):
		_assert(str(nd2.get("preview", "")) != "", "Ch2 node %s has preview text" % str(nd2.get("id", "")))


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
	st["gold"] = 150
	Expedition.reset_shop_stock(st)
	var buy_hp := Expedition.buy_shop_item(st, "amuleto_roble", 18)
	_assert(bool(buy_hp["ok"]), "Can buy amuleto_roble (cost 45)")
	_assert(int(st["gold"]) == 105, "Gold deducted (150 - 45 = 105)")
	_assert(int(st["bonus_max_hp"]) == 3, "Bonus max HP +3")
	_assert(int(st["hp"]) == 8 and st.max_hp == 21, "Charm increases capacity without healing")
	var buy_hp_2 := Expedition.buy_shop_item(st, "amuleto_roble", 18)
	_assert(not bool(buy_hp_2["ok"]), "Cannot buy second amuleto_roble (stock limit 1)")

	var buy_dmg := Expedition.buy_shop_item(st, "piedra_afilado", 18)
	_assert(bool(buy_dmg["ok"]), "Can buy piedra_afilado with 105 gold (cost 55)")
	_assert(int(st["gold"]) == 50, "Gold is 50 after piedra_afilado")
	st["gold"] = 10
	var buy_fail := Expedition.buy_shop_item(st, "pocion", 18)
	_assert(not bool(buy_fail["ok"]), "Cannot buy pocion with 10 gold")
	_assert(int(st["gold"]) == 10, "Gold unchanged on failed buy")


func _test_advance_and_save_load() -> void:
	var st := Expedition.new_run("ulf")
	st["gold"] = 33
	st["subclass"] = "evoker"
	st["bonus_atk"] = 1
	st["extra_attack"] = true
	_assert(Expedition.available_node_indices(st) == [0], "Start exposes only node 0")
	Expedition.complete_node(st, 0)
	_assert(Expedition.available_node_indices(st) == [1, 2], "Node 0 branches to [1, 2]")
	_assert(st["completed"].size() == 1 and int(st["completed"][0]) == 0, "Node 0 marked completed")
	_assert(Expedition.save_state(st, TEST_SAVE), "Save succeeds")
	var loaded := Expedition.load_state(TEST_SAVE)
	_assert(str(loaded.get("hero_id", "")) == "ulf", "Loaded hero_id matches")
	_assert(str(loaded.get("subclass", "")) == "evoker", "Loaded subclass matches")
	_assert(int(loaded.get("bonus_atk", 0)) == 1, "Loaded bonus_atk matches")
	_assert(bool(loaded.get("extra_attack", false)), "Loaded extra_attack matches")
	_assert(int(loaded.get("gold", 0)) == 33, "Loaded gold matches")
	_assert(int(loaded.get("last_node", -1)) == 0, "Loaded last_node matches")
	var nodes_c1 := Expedition.chapter_nodes(1)
	var rel_lbl := Expedition.apply_node_relic(loaded, nodes_c1[2])
	_assert(rel_lbl != "" and int(loaded.get("bonus_atk", 0)) == 2, "Combat branch relic grants +1 atk")
	Expedition.complete_node(loaded, 2)
	_assert(Expedition.available_node_indices(loaded) == [3], "Branch 2 leads to node 3")
	Expedition.complete_node(loaded, 3)
	_assert(Expedition.available_node_indices(loaded) == [4, 5], "Node 3 branches to [4, 5]")
	Expedition.complete_node(loaded, 5)
	_assert(Expedition.available_node_indices(loaded) == [6], "Node 5 leads to boss 6")
	Expedition.complete_node(loaded, 6)
	_assert(bool(loaded.get("victory", false)), "Completing node 6 sets victory")
	_assert(Expedition.available_node_indices(loaded).is_empty(), "No available nodes after victory")

	var sub_state := Expedition.new_run("ulf")
	sub_state["level"] = 4
	Expedition.set_hero_subclass(sub_state, "ulf", "berserker")
	_assert(Expedition.get_hero_subclass(sub_state, "ulf") == "berserker", "Ulf subclass saved")
	_assert(Expedition.get_hero_subclass(sub_state, "hildur") == "", "Hildur has no subclass yet after switching from Ulf")
	Expedition.set_hero_subclass(sub_state, "hildur", "vengadora")
	_assert(Expedition.get_hero_subclass(sub_state, "hildur") == "vengadora", "Hildur subclass saved")
	_assert(Expedition.get_hero_subclass(sub_state, "ulf") == "berserker", "Ulf subclass preserved independently")
	var legacy_state := {"hero_id": "ulf", "subclass": "lobo"}
	Expedition.set_hero_subclass(legacy_state, "hildur", "protectora")
	_assert(Expedition.get_hero_subclass(legacy_state, "ulf") == "lobo", "Choosing another hero's subclass preserves the legacy subclass")
	_assert(Expedition.get_hero_subclass(legacy_state, "hildur") == "protectora", "Choosing another hero's subclass saves it separately")

func _test_chapter_3_route() -> void:
	for route in [[0, 1, 3, 4, 5, 7, 8], [0, 2, 3, 4, 6, 7, 8]]:
		var state := Expedition.new_run("theobald")
		state.merge({"chapter": 2, "victory": true, "gold": 56, "xp": 1800}, true)
		Expedition.advance_chapter(state)
		_assert(state.chapter == 3 and state.gold == 56 and state.xp == 1800, "Continuing preserves progress")
		for index in route:
			_assert(Expedition.available_node_indices(state).has(index), "Chapter 3 route is connected")
			Expedition.complete_node(state, index)
		_assert(state.victory and state.node_index == 8, "Chapter 3 has a terminal victory")
		Expedition.advance_chapter(state)
		_assert(not state.victory and state.chapter == 4, "Old victories unlock chapter four")
		for tide in range(1,13):
			for idx in [0,1,3,4,6,8,9] if route[1] == 1 else [0,2,3,5,6,7,9]:
				_assert(idx in Expedition.available_node_indices(state), "Connected tide")
				Expedition.complete_node(state,idx)
			_assert(state.victory, "Belfry victory")
			_assert(not Dialogues.scene(Expedition.victory_scene(state),"ulf").is_empty(), "Each boat has an ending")
			state = Expedition.next_tide(state)
		_assert(state.victory and state.tide == 12, "Last tide stays complete")
