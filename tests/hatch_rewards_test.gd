extends SceneTree
## v0.7.0: original timed egg completion rolls ItemAsset.hatchList drops.

var passed := 0
var failed := 0
var main: Node

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("  PASS  ", message)
	else:
		failed += 1
		print("  FAIL  ", message)

func _initialize() -> void:
	call_deferred("_run")

func _new_rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _ids(recipe_id: String) -> Array:
	var out: Array = []
	for drop in main.egg_hatches_data[recipe_id]["drops"]:
		out.append(str(drop["item_id"]))
	return out

func _sample(recipe_id: String, seed_value: int, count: int) -> Dictionary:
	var rng := _new_rng(seed_value)
	var histogram := {}
	for i in range(count):
		var id: String = main._hatch_reward_id(recipe_id, rng)
		histogram[id] = int(histogram.get(id, 0)) + 1
	return histogram

func _all_in_band(histogram: Dictionary, allowed: Array, low: int, high: int) -> bool:
	if histogram.size() != allowed.size():
		return false
	for id in allowed:
		var n := int(histogram.get(id, 0))
		if n < low or n > high:
			return false
	return true

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var hd: Dictionary = main.egg_hatches_data
	print("[v0.7 original hatch reward catalog]")
	check(hd.size() == 15 and int(GameData.read("runtime_egg_hatches_original.json").reward_edges) == 80, "15 original hatch lists, 80 resolved possible-reward edges")
	var all_timed_covered := true
	var all_drops_resolvable := true
	var all_names := true
	var multi := 0
	var singles := 0
	var all_same := true
	var no_chest := true
	for recipe in main.recipes_data:
		if float(recipe.get("duration", 0.0)) <= 0.0:
			continue
		var rid := str(recipe["id"])
		if not hd.has(rid):
			all_timed_covered = false
			continue
		var h: Dictionary = hd[rid]
		if h["drops"].size() > 1:
			multi += 1
			if not bool(h["same_chance"]):
				all_same = false
		else:
			singles += 1
		if bool(h["use_chest_drop"]):
			no_chest = false
		for d in h["drops"]:
			if not main.items_data.has(str(d["item_id"])):
				all_drops_resolvable = false
			if str(main.items_data[str(d["item_id"])].get("name", "")).strip_edges() == "" or str(d.get("name", "")).strip_edges() == "":
				all_names = false
	check(all_timed_covered, "every timed recipe maps to its own decoded hatchList")
	check(all_drops_resolvable and all_names, "all 80 reward pointers resolve to runtime ItemAssets with nonempty names")
	check(multi == 8 and singles == 7 and all_same, "8 multi-drop lists all have original sameChance=true; 7 single-drop lists are deterministic")
	check(no_chest, "all 15 hatch lists have original useChestDrop=false")
	var histogram_types := {}
	for h in hd.values():
		for d in h["drops"]:
			var t := int(d["native_type"])
			histogram_types[t] = int(histogram_types.get(t, 0)) + 1
	check(histogram_types == {0: 1, 5: 13, 6: 3, 12: 1, 16: 62}, "reward edges retain original native types: 62 pets, 13 hats, 3 type6, 1 type0, 1 type12")
	check(_ids("EggHatching") == ["138_PetSnowBall", "189_PetGoldBall", "188_PetFireball", "187_PetWaterBall"], "base Monster Egg keeps exact four elemental-pet IDs in serialized order")
	check(_ids("EggHatching_2") == ["204_PetRexy", "206_PetGrrr", "207_PetShelly"], "Monster Egg 2 resolves Rexy/Grrr/Shelly only")
	var forced_chick := true
	for i in range(100):
		if main._hatch_reward_id("EggHatching_3", _new_rng(100 + i)) != "233_PetChick":
			forced_chick = false
	check(forced_chick, "Monster Egg 3 sameChance=false still always gives its sole drop 233_PetChick")
	check(_ids("EggHatching_4") == ["298_PetWitch", "300_PetWitch2", "301_PetSphere"], "Monster Egg 4 preserves two distinct wizard assets plus sphere, not collapsed by duplicate display name")
	check(_ids("EggHatching_5") == ["348_PetGhast", "349_PetElementStone", "351_PetDisc", "409_TopazStone", "436_PetEyeball", "437_PetHand"], "Monster Egg 5 includes original non-pet Topaz Stone outcome409 alongside five pets")
	var cny := _ids("EggHatching_EventEgg6CNY")
	var cny_h := _sample("EggHatching_EventEgg6CNY", 202607, 13000)
	check(cny.size() == 13 and cny_h.size() == 13 and cny_h.keys().all(func(k): return cny.has(k)), "CNY egg reaches all and only its 13 original pet assets")
	check(_all_in_band(cny_h, cny, 850, 1150), "13-way CNY draws over 13,000 seeded trials near uniform (850..1150 per asset)")
	check(_ids("EggHatching_EventEgg6EASTER") == ["545_PetBunny", "687_25Easter", "687_25Easter2", "687_25Easter3", "694_PetBunnyGhost"], "Easter list keeps bunny, three distinct Easter assets and ghost bunny")
	var xmas := _ids("EggHatching_EventEggXMAS")
	var xmas_h := _sample("EggHatching_EventEggXMAS", 1225, 21000)
	check(xmas.size() == 21 and xmas_h.size() == 21 and _all_in_band(xmas_h, xmas, 850, 1150), "21-way XMAS draws over 21,000 trials reach only original IDs, near uniform")
	var hallow := _ids("EggHatching_EventEggHalloween")
	var hallow_h := _sample("EggHatching_EventEggHalloween", 3110, 18000)
	check(hallow.size() == 18 and hallow_h.size() == 18 and _all_in_band(hallow_h, hallow, 850, 1150), "18-way Halloween draws over 18,000 trials reach pets, mask, staff and food IDs near uniform")
	check(main._hatch_reward_id("EggHatching_EventEggAutumn", _new_rng(1)) == "667_PetLatern", "Autumn egg deterministically gives original PetLatern")
	check(main._hatch_reward_id("EggHatching_EventEgg1", _new_rng(1)) == "480_HalloMask1" and main._hatch_reward_id("EggHatching_EventEgg5", _new_rng(1)) == "484_HalloMask5", "event bags 1 and 5 give their original mask rewards")
	var rng_a := _new_rng(98765)
	var rng_b := _new_rng(98765)
	var same_sequence := true
	for i in range(80):
		if main._hatch_reward_id("EggHatching_EventEgg6EASTER", rng_a) != main._hatch_reward_id("EggHatching_EventEgg6EASTER", rng_b):
			same_sequence = false
	check(same_sequence, "injected RNG makes equal seeds reproduce identical 80-hatch sequence")
	check(main._hatch_reward_id("Craft_Weapon_Gradius", rng_a) == "46_Gradius", "non-hatch recipe fallback still returns its own product")

	print("[v0.7 live queue delivers rolled inventory, never a duplicate egg]")
	main._on_start_pressed()
	await process_frame
	main._test_epoch = 5000.0
	for recipe in main.recipes_data:
		if float(recipe.get("duration", 0.0)) <= 0.0:
			continue
		var cost: Dictionary = main._adjusted_cost(recipe)
		for id in cost:
			main._add_item(str(id), int(cost[id]))
		main._craft(str(recipe["id"]))
	check(main.craft_queue.size() == 15, "all fifteen original timed recipes enqueue with their real required inputs")
	var reward_ids := {}
	for h in hd.values():
		for d in h["drops"]:
			reward_ids[str(d["item_id"])] = true
	var before_rewards := {}
	for id in reward_ids:
		before_rewards[id] = main._count_item(id)
	var before_rewards_total := 0
	for id in reward_ids:
		before_rewards_total += int(before_rewards[id])
	check(before_rewards_total == 0, "no rewards exist in bag while all fifteen jobs are waiting")
	main._test_epoch = 10000.0
	var n_finished: int = main._poll_craft_queue()
	var after_rewards_total := 0
	for id in reward_ids:
		after_rewards_total += main._count_item(id) - int(before_rewards[id])
	var eggs_gone := true
	for rid in hd:
		if main._count_item(str(hd[rid]["egg_item"])) != 0:
			eggs_gone = false
	check(n_finished == 15 and main.craft_queue.is_empty(), "all fifteen expired jobs complete together, queue becomes empty")
	check(after_rewards_total == 15, "exactly fifteen rolled reward assets enter bag across80 possible outcomes")
	check(eggs_gone, "all fifteen consumed egg items stay gone; hatching does not return a duplicate egg")
	check(main.craft_feedback_label.text.begins_with("Hoàn tất ấp trứng:") and main.craft_feedback_label.text.length() > 24, "feedback reports actual hatched rewards")

	# End-to-end member RNG + frame ticker: duplicate-title wizard IDs are still distinct.
	var expected_rng := _new_rng(777)
	var expected_index := expected_rng.randi_range(0, 3)
	var expected_reward: String = _ids("EggHatching")[expected_index]
	var expected_before: int = main._count_item(expected_reward)
	main._craft_rng.seed = 777
	main._add_item("139_MonsterEgg", 1)
	main._test_epoch = 20000.0
	main._craft("EggHatching")
	check(_count_delta(expected_reward, expected_before) == 0, "freshly queued Monster Egg has not yet applied its RNG-selected pet")
	main._test_epoch = 20600.0
	await process_frame
	await process_frame
	check(main.craft_queue.is_empty() and _count_delta(expected_reward, expected_before) == 1, "_process roll with seeded member RNG delivers the exact predicted original pet at600s")
	main._test_epoch = -1.0
	main.in_game = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nHATCH REWARDS RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _count_delta(id: String, before: int) -> int:
	return main._count_item(id) - before
