extends SceneTree
## v0.13.0: decoded original CLICBINMACM ring properties and explicit solo bridge.
## HPRegen/MPRegen pulse amounts are remake choices; poison/fatigue are flags.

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

func _spawn_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames()

func _fresh_game(in_game: bool = false) -> void:
	main._on_new_game_pressed()
	if in_game:
		main._on_start_pressed()

func _with_items(ids: Array) -> void:
	main.inventory = main._default_inventory()
	for item_id in ids:
		main.inventory[str(item_id)] = 1
	main._recalc_stats(true)
	main._update_hud()

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	var doc: Dictionary = main.ring_passives_data
	var rings: Dictionary = doc["rings"]
	var enum_rows: Dictionary = doc["native_enum"]

	print("[v0.13 native enum / raw mapping]")
	check(enum_rows.size() == 7 and int(enum_rows["None"]) == 0 and int(enum_rows["CriticalChance"]) == 1 and int(enum_rows["CriticalDamage"]) == 2 and int(enum_rows["HPRegen"]) == 3 and int(enum_rows["MPRegen"]) == 4 and int(enum_rows["PoisonImmune"]) == 5 and int(enum_rows["FatigueImmue"]) == 6, "native CLICBINMACM TypeDefIndex35 retains all seven values, including original FatigueImmue spelling")
	var catalog_rings: Dictionary = {}
	for item_id in main.accessories_data:
		if main.accessories_data[item_id]["slot"] == "ring":
			catalog_rings[item_id] = main.accessories_data[item_id]
	check(rings.size() == 67 and catalog_rings.size() == 67 and rings.keys().size() == catalog_rings.keys().size(), "decoded catalog covers every one of67 original type4 rings")
	var all_raw_match := true
	var code_hist: Dictionary = {}
	var counted := 0
	for item_id in rings:
		var row: Dictionary = rings[item_id]
		var raw_codes: Array = catalog_rings[item_id]["ring_properties_raw_unmodeled"]
		if not catalog_rings.has(item_id) or row["raw_codes"].size() != raw_codes.size():
			all_raw_match = false
		else:
			for i in range(raw_codes.size()):
				if int(row["raw_codes"][i]) != int(raw_codes[i]):
					all_raw_match = false
		var counts: Dictionary = {}
		for name in row["property_names"]:
			counts[str(name)] = int(counts.get(str(name), 0)) + 1
			code_hist[int(enum_rows[str(name)])] = int(code_hist.get(int(enum_rows[str(name)]), 0)) + 1
			counted += 1
		if int(row["modeled_hp_regen_per_pulse"]) != int(counts.get("HPRegen", 0)) or int(row["modeled_mp_regen_per_pulse"]) != int(counts.get("MPRegen", 0)) or bool(row["native_flags"]["poison_immune"]) != counts.has("PoisonImmune") or bool(row["native_flags"]["fatigue_immune"]) != counts.has("FatigueImmue"):
			all_raw_match = false
	check(all_raw_match and counted == 32, "every raw code and decoded name matches the v0.12 original catalog; bridge coefficients/flags derive from names")
	check(code_hist.size() == 4 and int(code_hist[3]) == 11 and int(code_hist[4]) == 10 and int(code_hist[5]) == 6 and int(code_hist[6]) == 5, "histogram:11 HPRegen,10 MPRegen,6 PoisonImmune,5 FatigueImmue; no critical codes on rings")
	var summary: Dictionary = doc["summary"]
	check(int(summary["rings"]) == 67 and int(summary["with_properties"]) == 32 and int(summary["without_properties"]) == 35 and int(summary["critical_codes_on_rings"]) == 0, "summary honestly separates32 decorated rings from35 empty arrays; native codes1/2 occur on none")
	check(int(rings["105_SilverRing"]["raw_codes"][0]) == 3 and rings["105_SilverRing"]["property_names"] == ["HPRegen"] and int(rings["106_GoldRing"]["raw_codes"][0]) == 4 and rings["106_GoldRing"]["property_names"] == ["MPRegen"] and int(rings["107_JadeRing"]["raw_codes"][0]) == 5 and rings["107_JadeRing"]["property_names"] == ["PoisonImmune"] and int(rings["241_MuscleFireRing"]["raw_codes"][0]) == 6 and rings["241_MuscleFireRing"]["property_names"] == ["FatigueImmue"], "representative original Silver/Gold/Jade/MuscleFire codes map to regen HP/regen MP/poison immune/fatigue immune")
	check(int(rings["242_HeartStoneRing"]["raw_codes"][0]) == 3 and int(rings["242_ManaStoneRing"]["raw_codes"][0]) == 4 and int(rings["687_BunnyRingMad"]["raw_codes"][0]) == 3 and int(rings["687_BunnyRingNerd"]["raw_codes"][0]) == 4 and int(rings["687_BunnyRing"]["raw_codes"][0]) == 5, "Heartstone/Manastone and the three Bunny rings keep their original distinct property identities")
	var bridge: Dictionary = doc["bridge"]
	check(bool(bridge["amounts_are_remake_bridge"]) and is_equal_approx(float(bridge["pulse_interval_seconds"]), 5.0), "catalog marks pulse amounts as explicit remake bridge, not recovered native strengths")

	print("[v0.13 baseline and HPRegen]")
	_fresh_game(true)
	await process_frame
	main.hp = 100
	main.mp = 10
	main.stamina = 10
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.worn_ring_properties.is_empty() and main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 0 and not main.is_poison_immune() and not main.is_fatigue_immune() and main.hp == 100 and main.mp == 11 and main.stamina == 11, "no ring: original generic bridge restores MP10→11/ST10→11, never HP")
	check(not main.stats_label.text.contains("Nhẫn: Hồi") and main._ring_passive_hud_line() == "", "no worn property produces no passive HUD line")
	_with_items(["105_SilverRing"])
	check(str(main.equipped["ring"]["_id"]) == "105_SilverRing" and main.max_hp == 162 and main.max_mp == 27 and main.max_stamina == 54 and main.worn_ring_passive_names == ["HPRegen"] and main.worn_ring_hp_regen == 1 and main.worn_ring_mp_regen == 0 and main.has_ring_property(3) and not main.has_ring_property(4), "raw-zero Silver Ring retains modeled raw stats but exposes decoded HPRegen flag/value+1")
	check(main.stats_label.text.contains("Nhẫn: Hồi HP +1/nhịp") and not main.stats_label.text.contains("Hồi MP"), "worn Silver Ring HUD reveals active modeled HP regeneration")
	main.hp = 100
	main.mp = main.max_mp
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(4.99)
	check(main.hp == 100 and is_equal_approx(main._resource_regen_elapsed, 4.99), "HPRegen waits for the shared pulse:4.99 seconds changes nothing")
	main._tick_resource_regen(0.02)
	check(main.hp == 101 and main.mp == main.max_mp and main.stamina == main.max_stamina and main.hp_label.text == "101 / 162", "first completed pulse heals exactly1 HP100→101, clamps full MP/ST and refreshes HP label")
	main._tick_resource_regen(5.0)
	check(main.hp == 102 and main.mp == 27 and main.stamina == 54, "second pulse heals another1 HP and creates no phantom MP/ST gain at cap")
	main.hp = main.max_hp - 1
	main._tick_resource_regen(5.0)
	check(main.hp == main.max_hp, "missing1 HP heals exactly1 and clamps to162")
	main._tick_resource_regen(5.0)
	check(main.hp == 162, "full health pulse changes nothing")
	main.hp = 0
	main._resource_regen_elapsed = 0.0
	main._update_hp_ui()
	main._tick_resource_regen(5.0)
	check(main.hp == 0 and main.hp_label.text == "0 / 162", "defeated actor at0 HP is not revived by HPRegen")
	_with_items(["242_HeartStoneRing"])
	check(str(main.equipped["ring"]["_id"]) == "242_HeartStoneRing" and main.max_hp == 182 and main.worn_ring_hp_regen == 1 and main.worn_ring_mp_regen == 0 and main.stats_label.text.contains("Nhẫn: Hồi HP +1/nhịp"), "Heartstone Ring combines original raw HP15 with HPRegen: Easy cap182 and same passive line")
	main.hp = main.max_hp - 10
	main.mp = main.max_mp
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.hp == 173 and main.hp_label.text == "173 / 182" and main.mp == main.max_mp and main.stamina == main.max_stamina, "Heartstone Ring pulse heals182−10=172→173 only; no unintended MP/ST movement")

	print("[v0.13 MPRegen distinct from generic bridge]")
	_with_items(["106_GoldRing"])
	check(str(main.equipped["ring"]["_id"]) == "106_GoldRing" and main.max_hp == 162 and main.max_mp == 27 and main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 1 and main.worn_ring_passive_names == ["MPRegen"] and main.stats_label.text.contains("Nhẫn: Hồi MP +1/nhịp") and not main.stats_label.text.contains("Hồi HP"), "raw-zero Gold Ring contributes no flat stats/HUD healing but exposes MPRegen+1")
	main.hp = 100
	main.mp = 10
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.mp == 12 and main.hp == 100 and main.stamina == main.max_stamina and main.mp_label.text == "12 / 27", "Gold Ring pulse: generic+1 plus ring+1 gives MP10→12; damaged HP100 stays100")
	main._tick_resource_regen(5.0)
	check(main.mp == 14 and main.hp == 100, "next MPRegen pulse again adds2 total without healing HP")
	_with_items(["242_ManaStoneRing"])
	check(str(main.equipped["ring"]["_id"]) == "242_ManaStoneRing" and main.max_hp == 162 and main.max_mp == 47 and main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 1 and main.has_ring_property(4) and not main.has_ring_property(3), "Manastone Ring combines original raw MP15 with MPRegen: Easy cap47")
	main.hp = 150
	main.mp = 30
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.hp == 150 and main.mp == 32 and main.mp_label.text == "32 / 47" and main.hp_label.text == "150 / 162", "Manastone pulse restores MP30→32, leaves missing HP150 untouched and updates both bars")
	main._tick_resource_regen(5.0)
	check(main.mp == 34, "second Manastone pulse adds2 MP again")
	main.mp = main.max_mp - 1
	main._tick_resource_regen(5.0)
	check(main.mp == main.max_mp and main.mp_label.text == "47 / 47", "MP46→47 at cap reports actual+1, no overflow from generic+ring contributions")
	main._tick_resource_regen(5.0)
	check(main.mp == 47 and main.hp == 150, "full mana pulse is a no-op")

	print("[v0.13 immunity flags and property switching]")
	_with_items(["525_JadeRing2"])
	check(str(main.equipped["ring"]["_id"]) == "525_JadeRing2" and main.worn_ring_passive_names == ["PoisonImmune"] and main.worn_ring_properties == [5] and main.is_poison_immune() and not main.is_fatigue_immune() and main.has_ring_property(5) and not main.has_ring_property(6), "Jade Ring2 exposes original PoisonImmune flag only")
	check(main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 0 and main.stats_label.text.contains("Nhẫn: Miễn độc (cờ)") and not main.stats_label.text.contains("Hồi HP") and not main.stats_label.text.contains("Hồi MP"), "PoisonImmune shows recognized flag, without inventing HP/MP regeneration")
	main.hp = main.max_hp - 5
	main.mp = main.max_mp
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.hp == main.max_hp - 5 and main.mp == main.max_mp and main.stamina == main.max_stamina, "flag-only Jade Ring2 pulse leaves missing HP unchanged")
	_with_items(["241_MuscleFireRing"])
	check(str(main.equipped["ring"]["_id"]) == "241_MuscleFireRing" and main.worn_ring_passive_names == ["FatigueImmue"] and main.worn_ring_properties == [6] and main.is_fatigue_immune() and not main.is_poison_immune() and main.has_ring_property(6) and main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 0, "Muscle Fire Ring exposes original FatigueImmue flag only; no invented stamina immunity")
	check(main.stats_label.text.contains("Nhẫn: Miễn mệt (cờ)") and not main.stats_label.text.contains("Hồi HP") and not main.stats_label.text.contains("Hồi MP"), "FatigueImmue HUD clearly marks a recognized flag")
	main.hp = main.max_hp - 7
	main.mp = main.max_mp
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.hp == main.max_hp - 7 and main.mp == main.max_mp and main.stamina == main.max_stamina, "flag-only Muscle Fire Ring pulse does not model extra regeneration")
	_with_items(["242_HeartStoneRing"])
	main.inventory["242_HeartStoneRing"] = 0
	_with_items(["106_GoldRing"])
	check(main.equipped["ring"]["_id"] == "106_GoldRing" and main.worn_ring_passive_names == ["MPRegen"] and main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 1 and not main.has_ring_property(3) and main.has_ring_property(4), "switching from Heartstone HPRegen to Gold Ring clears old derived HP state and enables MPRegen")
	main.hp = main.max_hp - 5
	main.mp = 10
	main.stamina = main.max_stamina
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.hp == main.max_hp - 5 and main.mp == 12, "after switch, missing HP receives no stale HPRegen; MP gets new+2 pulse")
	_with_items([])
	check(main.equipped["ring"].is_empty() and main.worn_ring_properties.is_empty() and main.worn_ring_passive_names.is_empty() and main.worn_ring_hp_regen == 0 and main.worn_ring_mp_regen == 0 and not main.is_poison_immune() and not main.is_fatigue_immune() and main._ring_passive_hud_line() == "", "removing ring clears codes, coefficients, flags and HUD passive line")

	print("[v0.13 save/load derives ring passives from restored inventory]")
	_fresh_game(true)
	await process_frame
	main.inventory = main._default_inventory()
	main.inventory["242_ManaStoneRing"] = 1
	main._recalc_stats(true)
	main.hp = main.max_hp - 10
	main.mp = 30
	main.stamina = main.max_stamina - 2
	main.save_state()
	main.in_game = false
	main.queue_free()
	await _frames()
	await _spawn_main()
	check(main.equipped["ring"]["_id"] == "242_ManaStoneRing" and main.worn_ring_properties == [4] and main.worn_ring_passive_names == ["MPRegen"] and main.worn_ring_mp_regen == 1 and main.worn_ring_hp_regen == 0, "reload reselects Manastone Ring and reconstructs MPRegen code/name/coefficient")
	check(main.max_hp == 162 and main.max_mp == 47 and main.max_stamina == 54 and main.hp == 152 and main.mp == 30 and main.stamina == 52 and main.stats_label.text.contains("Nhẫn: Hồi MP +1/nhịp"), "reload keeps saved152/30/52, caps162/47/54 and restores passive HUD")
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.hp == 152 and main.mp == 32 and main.stamina == 53 and main.mp_label.text == "32 / 47", "first pulse after reload: HP152 unchanged, MP30→32 with restored MPRegen, generic ST52→53")
	main.in_game = false
	main.queue_free()
	await _frames()

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nRING PASSIVES RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
