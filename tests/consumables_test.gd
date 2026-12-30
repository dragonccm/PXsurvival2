extends SceneTree
## v0.15.0: all21 original Food type6 assets. Raw HP/energy are catalog values;
## mapping raw energy to remake MP and Q/R/caps/UI are the documented bridge.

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

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _fresh_game() -> void:
	main._on_new_game_pressed()
	main._on_start_pressed()
	main._resource_regen_elapsed = 0.0
	main.status_timers.clear()
	main._status_effect_elapsed.clear()

func _inventory(ids: Array) -> void:
	main.inventory = {}
	for item_id in main.START_INVENTORY:
		main.inventory[item_id] = int(main.START_INVENTORY[item_id])
	for item_id in ids:
		main.inventory[str(item_id)] = 1
	main._recalc_stats(true)
	main._update_hud()
	main._resource_regen_elapsed = 0.0
	main.status_timers.clear()
	main._status_effect_elapsed.clear()

func _key_event(key: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)

func _latest_toast() -> String:
	var n: int = main.toasts_box.get_child_count()
	return "" if n <= 0 else (main.toasts_box.get_child(n - 1).get_child(0) as Label).text

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames()
	var doc: Dictionary = main.consumables_data
	var summary: Dictionary = GameData.consumables()["summary"]

	print("[v0.15 all original type6 assets and raw amounts]")
	check(doc.size() == 21 and int(summary["raw_food_type6"]) == 21 and int(summary["modeled_restoratives"]) == 19 and int(summary["status_remedies"]) == 2, "original type6 catalog has21 rows:19 restorative +2 status-only remedies")
	var cats: Dictionary = summary["categories"]
	check(int(cats["hp_only"]) == 4 and int(cats["energy_only"]) == 4 and int(cats["dual_hp_energy"]) == 11 and int(cats["status_remedy"]) == 2, "components partition exactly4 HP-only,4 energy-only,11 dual,2 remedy")
	check(int(summary["hp_component_items"]) == 15 and int(summary["energy_component_items"]) == 15 and int(summary["hp_component_total_raw"]) == 225 and int(summary["energy_component_total_raw"]) == 225, "15 HP-bearing and15 energy-bearing foods; both raw component sums225")
	var hist_ok: bool = true
	for histogram_key in ["hp_value_histogram", "energy_value_histogram"]:
		var histogram: Dictionary = summary[histogram_key]
		var expected_hist := {"3": 1, "4": 1, "5": 5, "7": 1, "8": 1, "25": 4, "28": 1, "50": 1}
		if histogram.size() != expected_hist.size():
			hist_ok = false
		for raw_value in expected_hist:
			if int(histogram.get(raw_value, -1)) != int(expected_hist[raw_value]):
				hist_ok = false
	check(hist_ok, "both histograms preserve raw values3,4,5,7,8,25,28,50 with exact counts")
	var raw_match := true
	var modeled_count := 0
	for id in doc:
		var row: Dictionary = doc[id]
		if row["heal_hp_raw"] != int(main.items_data[id]["heal"]) or row["energy_raw"] != int(main.items_data[id]["energy"]):
			raw_match = false
		if bool(row["modeled_restore"]):
			modeled_count += 1
	check(raw_match and modeled_count == 19, "all21 runtime rows heal/energy equal raw _hp/_energy exactly; generic engine enables19")
	var bridge: Dictionary = GameData.consumables()["bridge"]
	check(bool(bridge["amounts_are_raw"]) and str(bridge["energy_rule"]).contains("MP") and str(bridge["energy_rule"]).contains("Stamina"), "contract records raw amounts but explicitly identifies energy→MP bridge; no invented energy→Stamina")
	check(doc["23_ManaPotionBig"]["name"] == "Big Mana Potion" and int(doc["23_ManaPotionBig"]["energy_raw"]) == 25 and doc["23_ManaPotionBig"]["icon"].ends_with("Resources-LargePotionBlue @1216.png") and int(doc["16_Potion"]["heal_hp_raw"]) == 3 and int(doc["17_PotionMed"]["heal_hp_raw"]) == 7, "original names/icons retained; Big Mana Potion25, Potion3, Medium Potion7")

	print("[v0.15 starter samples, guards, remedies remain separate]")
	_fresh_game()
	check(main._count_item("21_ManaPotion") == 1 and main._count_item("69_RejPotion") == 1 and main._count_item("50_Antidot") == 1 and main._count_item("51_FatiguePotion") == 1 and main._count_item("304_Apple") == 0, "solo kit adds one original Mana Potion and one Rejuvenate Potion; remedies remain one each, Apple not granted")
	check(main.START_INVENTORY == {"83_Plunger": 1, "WoodAxe": 1, "WoodPick": 1}, "native race loadout constant remains untouched")
	var mana_before: int = main._count_item("21_ManaPotion")
	check(not main.use_original_consumable("50_Antidot") and not main.use_original_consumable("51_FatiguePotion") and main._count_item("50_Antidot") == 1 and main._count_item("51_FatiguePotion") == 1, "generic restorative API does not consume status remedies; V/B own those rows")
	check(not main.use_original_consumable("90_PoisonIvy") and not main.use_original_consumable("not_an_item") and main._count_item("21_ManaPotion") == mana_before, "weapon and unknown IDs are not edible through generic API")
	main._add_item("304_Apple", 1)
	main.hp = main.max_hp
	main.mp = main.max_mp
	check(not main.use_original_consumable("304_Apple") and main._count_item("304_Apple") == 1 and _latest_toast() == "HP và MP đã đầy.", "dual food at full HP and MP is not consumed and explains why")
	check(not main._quickslot_heal() and main._count_item("304_Apple") == 1 and _latest_toast() == "HP đã đầy." and not main._quickslot_mana() and main._count_item("21_ManaPotion") == 1 and _latest_toast() == "MP đã đầy.", "Q at full HP and R at full MP refuse independently without consuming")
	_inventory(["16_Potion"])
	main.hp = main.max_hp
	main.mp = 10
	check(not main.use_original_consumable("16_Potion") and main._count_item("16_Potion") == 1 and main.mp == 10, "HP-only potion at full HP is not wasted even when MP is missing")
	_inventory(["21_ManaPotion"])
	main.hp = 100
	main.mp = main.max_mp
	check(not main.use_original_consumable("21_ManaPotion") and main._count_item("21_ManaPotion") == 1 and main.hp == 100, "energy-only potion at full MP is not wasted even when HP is missing")
	check(not main.use_original_consumable("304_Apple") and main._count_item("304_Apple") == 0 and main.hp == 100, "absent consumable returns false without changing resources")
	_inventory(["22_ManaPotionMed"])
	check(not main.use_original_consumable("22_ManaPotionMed") and main._count_item("22_ManaPotionMed") == 1 and main.stamina == main.max_stamina, "empty inventory refuses with no effect")

	print("[v0.15 four original HP-only foods]")
	_fresh_game()
	var hp_only := {"16_Potion": 3, "17_PotionMed": 7, "18_PotionBig": 25, "515_HalloCandy 2": 25}
	for id in hp_only:
		var amount := int(hp_only[id])
		_inventory([id])
		main.hp = 50
		main.mp = 10
		main.stamina = 17
		var before_mp: int = main.mp
		var used: bool = main.use_original_consumable(id)
		check(used and main.hp == 50 + amount and main.mp == before_mp and main.stamina == 17 and main._count_item(id) == 0 and main.hp_label.text == "%d / %d" % [50 + amount, main.max_hp], "%s restores exact raw +%d HP, consumes one, leaves MP/ST unchanged" % [doc[id]["name"], amount])

	print("[v0.15 four original energy-only, raw energy→MP bridge]")
	var mp_only := {"21_ManaPotion": 3, "22_ManaPotionMed": 7, "23_ManaPotionBig": 25, "513_HalloCandy": 25}
	for id in mp_only:
		var amount := int(mp_only[id])
		_inventory([id])
		main.hp = 100
		main.mp = 0
		main.stamina = 17
		var used: bool = main.use_original_consumable(id)
		check(used and main.hp == 100 and main.mp == amount and main.stamina == 17 and main._count_item(id) == 0 and main.mp_label.text == "%d / %d" % [amount, main.max_mp], "%s restores exact raw %d energy as +%d MP; HP/ST unchanged" % [doc[id]["name"], amount, amount])
	_inventory(["71_RejPotionBig"])
	main.hp = 150
	main.mp = 20
	main.stamina = 17
	check(main.use_original_consumable("71_RejPotionBig") and main.hp == main.max_hp and main.mp == main.max_mp and main.stamina == 17 and main.mp_label.text == "27 / 27" and main.hp_label.text == "162 / 162", "Big Rejuvenate raw28/28 at150HP/20MP applies only actual+12HP+7MP; no overheal and ST untouched")

	print("[v0.15 eleven dual foods restore both original components]")
	var dual := {"304_Apple": [5, 5], "383_EvilApple": [25, 25], "415_MoonCake": [50, 50], "514_HalloCandy 1": [25, 25], "658_EasterEgg": [5, 5], "658_EasterEgg2": [5, 5], "658_EasterEgg3": [5, 5], "658_EasterEgg4": [5, 5], "69_RejPotion": [4, 4], "70_RejPotionMed": [8, 8], "71_RejPotionBig": [28, 28]}
	for id in dual:
		var hp_gain: int = dual[id][0]
		var mp_gain: int = dual[id][1]
		_inventory([id])
		main.hp = 100
		main.mp = 0
		main.stamina = 17
		var actual_mp_gain := mini(mp_gain, main.max_mp)
		var used: bool = main.use_original_consumable(id)
		check(used and main.hp == 100 + hp_gain and main.mp == actual_mp_gain and main.stamina == 17 and main._count_item(id) == 0 and main.hp_label.text == "%d / %d" % [100 + hp_gain, main.max_hp] and main.mp_label.text == "%d / %d" % [actual_mp_gain, main.max_mp], "%s restores raw+%d HP and raw+%d energy capped to actual+%d MP, consumes one, ST unchanged" % [doc[id]["name"], hp_gain, mp_gain, actual_mp_gain])
	_inventory(["304_Apple"])
	main.hp = 100
	main.mp = 10
	check(main.use_original_consumable("304_Apple") and main.hp == 105 and main.mp == 15 and _latest_toast() == "+5 HP • +5 MP • Apple" and main._count_item("304_Apple") == 0, "original Apple raw5/5 now restores both5HP and5MP with actual-gain toast")
	_inventory(["415_MoonCake"])
	main.hp = 160
	main.mp = 20
	check(main.use_original_consumable("415_MoonCake") and main.hp == 162 and main.mp == 27 and _latest_toast() == "+2 HP • +7 MP • Mooncake" and main._count_item("415_MoonCake") == 0, "Mooncake raw50/50 reports and applies only useful+2HP+7MP near caps")
	_inventory(["304_Apple"])
	main.hp = main.max_hp
	main.mp = 10
	check(main.use_original_consumable("304_Apple") and main.hp == main.max_hp and main.mp == 15 and _latest_toast() == "+5 MP • Apple", "dual food at full HP uses its original energy half for+5MP, consumed once")
	_inventory(["304_Apple"])
	main.hp = 100
	main.mp = main.max_mp
	check(main.use_original_consumable("304_Apple") and main.hp == 105 and main.mp == main.max_mp and _latest_toast() == "+5 HP • Apple", "dual food at full MP uses its original HP half for+5HP, consumed once")
	_inventory(["69_RejPotion"])
	main.hp = 100
	main.mp = 0
	main._add_item("69_RejPotion", 2)
	check(main.use_original_consumable("69_RejPotion") and main._count_item("69_RejPotion") == 2 and main.hp == 104 and main.mp == 4 and main.use_original_consumable("69_RejPotion") and main._count_item("69_RejPotion") == 1, "stack count decrements exactly one per use, not whole stack")

	print("[v0.15 Q keeps HP priority and gains original dual component]")
	_fresh_game()
	main._add_item("304_Apple", 1)
	main.hp = 100
	main.mp = 10
	main.stamina = 17
	check(main._quickslot_heal() and main.hp == 105 and main.mp == 15 and main._count_item("304_Apple") == 0 and main._count_item("21_ManaPotion") == 1 and main._count_item("69_RejPotion") == 1 and main.stamina == 17 and _latest_toast() == "+5 HP • +5 MP • Apple", "Q selects Apple for missing HP; Apple also restores original energy5 as MP, preserves blue/Rejuvenate and ST")
	_fresh_game()
	main.hp = 150
	main.mp = 0
	check(main._quickslot_heal() and main.hp == 154 and main.mp == 4 and main._count_item("69_RejPotion") == 0 and main._count_item("21_ManaPotion") == 1 and _latest_toast() == "+4 HP • +4 MP • Rejuvenate Potion", "Q extended fallback can use original starter Rejuvenate raw4/4 when core HUD foods absent; leaves blue Mana Potion")
	_inventory(["415_MoonCake"])
	main.hp = 100
	main.mp = main.max_mp
	check(main._quickslot_heal() and main.hp == 150 and main.mp == main.max_mp and main._count_item("415_MoonCake") == 0, "Q can activate event Mooncake raw+50HP when it is the owned HP restorative")
	_inventory(["17_PotionMed", "71_RejPotionBig"])
	main.hp = 150
	main.mp = main.max_mp
	check(main._quickslot_heal() and main.hp == main.max_hp and main._count_item("71_RejPotionBig") == 0 and main._count_item("17_PotionMed") == 1, "Q chooses Big Rejuvenate raw28 over Medium Potion7 when only it covers missing12HP")
	_inventory([])
	main.hp = 100
	main.mp = 0
	check(not main._quickslot_heal() and not main._quickslot_mana() and main.hp == 100 and main.mp == 0 and _latest_toast() == "Không còn vật phẩm hồi MP.", "Q/R refuse cleanly when no matching foods are owned")

	print("[v0.15 R selects blue then dual for missing MP; real keyboard input]")
	_fresh_game()
	main.hp = 100
	main.mp = 10
	check(main._quickslot_mana() and main.mp == 13 and main.hp == 100 and main._count_item("21_ManaPotion") == 0 and main._count_item("69_RejPotion") == 1 and _latest_toast() == "+3 MP • Mana Potion", "R with starter Mana Potion and Rejuvenate: blue potion covers first actual missing17 with raw3, HP stays100, mixed food preserved")
	check(main._quickslot_mana() and main.mp == 17 and main.hp == 104 and main._count_item("69_RejPotion") == 0 and _latest_toast() == "+4 HP • +4 MP • Rejuvenate Potion", "next R falls through to original Rejuvenate raw4/4 and applies both useful resources")
	check(not main._quickslot_mana() and main.mp == 17 and _latest_toast() == "Không còn vật phẩm hồi MP.", "third R with only remedies/tools left reports no MP item and leaves remedies")
	_inventory(["21_ManaPotion", "22_ManaPotionMed", "23_ManaPotionBig"])
	main.hp = main.max_hp
	main.mp = 5
	check(main._quickslot_mana() and main.mp == main.max_mp and main._count_item("23_ManaPotionBig") == 0 and main._count_item("21_ManaPotion") == 1 and main._count_item("22_ManaPotionMed") == 1 and _latest_toast() == "+22 MP • Big Mana Potion", "R chooses Big Mana Potion raw25 when it is first owned bottle covering missing22, reports capped actual22")
	_inventory(["21_ManaPotion", "69_RejPotion"])
	main.hp = main.max_hp
	main.mp = 24
	check(main._quickslot_mana() and main.mp == 27 and main._count_item("21_ManaPotion") == 0 and main._count_item("69_RejPotion") == 1, "when both original bottles cover missing3MP, R prefers pure blue Mana Potion over Rejuvenate")
	_fresh_game()
	main.hp = 100
	main.mp = 10
	_key_event(KEY_R, true)
	await _frames(2)
	_key_event(KEY_R, false)
	await _frames(2)
	check(main.mp == 13 and main._count_item("21_ManaPotion") == 0 and main._count_item("69_RejPotion") == 1, "real InputEventKey R invokes quick-restore through _unhandled_input")
	main.hp = 100
	main.mp = 10
	main._add_item("304_Apple", 1)
	_key_event(KEY_Q, true)
	await _frames(2)
	_key_event(KEY_Q, false)
	await _frames(2)
	check(main.hp == 105 and main.mp == 15 and main._count_item("304_Apple") == 0, "real InputEventKey Q still invokes heal path and Apple now restores raw energy too")

	print("[v0.15 save/load resource and stack state]")
	_fresh_game()
	main._add_item("415_MoonCake", 2)
	main.hp = 160
	main.mp = 20
	check(main.use_original_consumable("415_MoonCake") and main.hp == 162 and main.mp == 27 and main._count_item("415_MoonCake") == 1, "consume one of two Mooncakes for capped resources before save")
	main.save_state()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(int(saved["hp"]) == 162 and int(saved["mp"]) == 27 and int(saved["inventory"]["415_MoonCake"]) == 1 and int(saved["inventory"]["21_ManaPotion"]) == 1 and int(saved["inventory"]["69_RejPotion"]) == 1, "save v3 persists restored162HP/27MP and decremented original consumable counts")
	main.in_game = false
	main.queue_free()
	await _frames()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames()
	check(main.hp == 162 and main.mp == 27 and main._count_item("415_MoonCake") == 1 and main._count_item("21_ManaPotion") == 1 and main._count_item("69_RejPotion") == 1, "reload restores resources and remaining original foods")
	main.in_game = false
	main.queue_free()
	await _frames()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nCONSUMABLES RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
