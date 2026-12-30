extends SceneTree
## v0.12.0: all 293 original Ring/Hat/Shield assets in three worn slots.
## Verifies raw catalog, additive modeled bonuses, deterministic QoL selection,
## real swings, HUD, craft/hatch/pickup hooks and saved loadout.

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

func _latest_toast() -> String:
	var n: int = main.toasts_box.get_child_count()
	return "" if n <= 0 else (main.toasts_box.get_child(n - 1).get_child(0) as Label).text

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

func _grant_and_craft(recipe_id: String) -> void:
	var recipe: Dictionary = main._recipe_by_id(recipe_id)
	var cost: Dictionary = main._adjusted_cost(recipe)
	for ingredient in cost:
		main._add_item(str(ingredient), int(cost[ingredient]))
	main._craft(recipe_id)

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()

	print("[v0.12 original Ring/Hat/Shield catalog]")
	var acc: Dictionary = main.accessories_data
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime_accessories_original.json"))
	var summary: Dictionary = doc["summary"]
	var slot_counts := {"ring": 0, "hat": 0, "shield": 0}
	var classes_ok := true
	var crit_shields := 0
	var ring_props := 0
	var magic_unmodeled := 0
	for item_id in acc:
		var row: Dictionary = acc[item_id]
		var slot := str(row["slot"])
		slot_counts[slot] += 1
		if (slot == "ring" and (row["native_class"] != "Ring" or int(row["native_type"]) != 4)) or (slot == "hat" and (row["native_class"] != "Hat" or int(row["native_type"]) != 5)) or (slot == "shield" and (row["native_class"] != "Shield" or int(row["native_type"]) != 8)):
			classes_ok = false
		if slot == "shield" and float(row["weapon_crit_raw_unmodeled"]) != 0.0:
			crit_shields += 1
		if slot == "ring" and not (row["ring_properties_raw_unmodeled"] as Array).is_empty():
			ring_props += 1
		if int(row["extra_magic_atk_unmodeled"]) != 0:
			magic_unmodeled += 1
	check(acc.size() == 293 and slot_counts == {"ring": 67, "hat": 116, "shield": 110}, "293 original accessories:67 Ring(type4),116 Hat(type5),110 Shield(type8)")
	check(classes_ok, "every row keeps native_class and native_type consistent with its worn slot")
	var expected_totals := {"extra_hp": 1940, "extra_mp": 1101, "extra_stam": 544, "extra_atk": 1429, "extra_def": 3305}
	var bonus_totals: Dictionary = summary["bonus_totals"]
	var totals_ok := true
	for field in expected_totals:
		var raw_total := 0
		for item_id in acc:
			raw_total += int(acc[item_id][field])
		if raw_total != int(expected_totals[field]) or int(bonus_totals[field]) != raw_total:
			totals_ok = false
	check(totals_ok, "all five modeled raw sums match: HP1940, MP1101, Stamina544, ATK1429, DEF3305")
	var rr: Dictionary = summary["raw_nonzero_ranges"]
	check(int(rr["ring"]["_extraHP"]["nonzero"]) == 36 and int(rr["ring"]["_extraMP"]["nonzero"]) == 20 and int(rr["ring"]["_extraStam"]["nonzero"]) == 10 and int(rr["ring"]["_extraAtk"]["nonzero"]) == 12 and int(rr["ring"]["_extraDef"]["nonzero"]) == 39, "Ring raw nonzero coverage: HP36/MP20/ST10/ATK12/DEF39 of67")
	check(int(rr["hat"]["_extraHP"]["nonzero"]) == 107 and int(rr["hat"]["_extraMP"]["nonzero"]) == 89 and int(rr["hat"]["_extraStam"]["nonzero"]) == 81 and int(rr["hat"]["_extraAtk"]["nonzero"]) == 88 and int(rr["hat"]["_extraDef"]["nonzero"]) == 106, "Hat raw nonzero coverage: HP107/MP89/ST81/ATK88/DEF106 of116")
	check(int(rr["shield"]["_extraHP"]["nonzero"]) == 94 and int(rr["shield"]["_extraMP"]["nonzero"]) == 43 and int(rr["shield"]["_extraStam"]["nonzero"]) == 41 and int(rr["shield"]["_extraAtk"]["nonzero"]) == 71 and int(rr["shield"]["_extraDef"]["nonzero"]) == 108, "Shield raw nonzero coverage: HP94/MP43/ST41/ATK71/DEF108 of110")
	var positive := 0
	var zeros: Array = []
	for item_id in acc:
		if int(acc[item_id]["modeled_bonus_sum"]) > 0:
			positive += 1
		else:
			zeros.append(str(item_id))
	zeros.sort()
	check(positive == 281 and zeros.size() == 12 and int(summary["positive_modeled_sum"]) == 281 and zeros.has("105_SilverRing") and zeros.has("433_RingOfMAttack1") and zeros.has("483_HalloMask4"), "281 accessories have positive modeled sum;12 are honestly zero:11 rings (regen/magic-only) and HalloMask4")
	print("    accessory evidence counts crit=", crit_shields, " props=", ring_props, " magic=", magic_unmodeled, " silver_props=", acc["105_SilverRing"]["ring_properties_raw_unmodeled"])
	var silver_props: Array = acc["105_SilverRing"]["ring_properties_raw_unmodeled"]
	check(crit_shields == 69 and float(acc["694_RabbitSlayerShield"]["weapon_crit_raw_unmodeled"]) == 1.0 and ring_props == 32 and silver_props.size() == 1 and int(silver_props[0]) == 3 and magic_unmodeled == 124, "unmodeled evidence retained: crit1.0 on69 shields, ringProperties on32 rings including Silver[3], magic attack nonzero on124 accessories")
	var old_material := 0
	for item_id in main.items_data:
		if main.items_data[item_id]["kind"] == "material":
			old_material += 1
	check(old_material == 671 and main.items_data["100_Crown"]["kind"] == "material" and main.items_data["694_RabbitSlayerShield"]["kind"] == "material", "v0.4 runtime_items_original.json remains unchanged: all293 also stay canonical material rows")
	var maraka: Dictionary = acc["688_MarakaRing"]
	var robo: Dictionary = acc["688_DamMask008"]
	var rabbit: Dictionary = acc["694_RabbitSlayerShield"]
	check(maraka["name"] == "Maraka Ring" and maraka["slot"] == "ring" and int(maraka["extra_hp"]) == 15 and int(maraka["extra_mp"]) == 18 and int(maraka["extra_stam"]) == 4 and int(maraka["extra_atk"]) == 4 and int(maraka["extra_def"]) == 52, "Maraka Ring raw modeled stats HP15/MP18/ST4/ATK4/DEF52 recovered")
	check(robo["name"] == "Robo Mask" and robo["slot"] == "hat" and int(robo["extra_hp"]) == 14 and int(robo["extra_mp"]) == 14 and int(robo["extra_stam"]) == 12 and int(robo["extra_atk"]) == 12 and int(robo["extra_def"]) == 14, "Robo Mask(raw688_DamMask008) modeled stats HP14/MP14/ST12/ATK12/DEF14 recovered")
	check(rabbit["name"] == "Rabbit Slayer Shield" and rabbit["slot"] == "shield" and int(rabbit["extra_hp"]) == 7 and int(rabbit["extra_mp"]) == 10 and int(rabbit["extra_stam"]) == 5 and int(rabbit["extra_atk"]) == 47 and int(rabbit["extra_def"]) == 5, "Rabbit Slayer Shield modeled stats HP7/MP10/ST5/ATK47/DEF5 recovered")

	print("[v0.12 neutral start and per-slot formulas]")
	_fresh_game()
	check(main.equipped["ring"].is_empty() and main.equipped["hat"].is_empty() and main.equipped["shield"].is_empty() and main.max_hp == 162 and main.max_mp == 27 and main.max_stamina == 54 and main.player_damage == 5 and main.player_defense == 0, "new game starts with no accessories and unchanged v0.11 baseline HP162/MP27/ST54/ATK5/DEF0")
	check(main.stats_label.text.contains("Nhẫn: Không có") and main.stats_label.text.contains("Mũ: Không có") and main.stats_label.text.contains("Khiên: Không có"), "HUD explicitly shows all three accessory slots empty")
	_with_items(["688_MarakaRing"])
	check(main.equipped["ring"]["_id"] == "688_MarakaRing" and main.equipped["hat"].is_empty() and main.equipped["shield"].is_empty() and main.max_hp == 182 and main.max_mp == 51 and main.max_stamina == 59 and main.player_damage == 10 and main.player_defense == 52, "Maraka alone on Easy: HP182/MP51/ST59/ATK10/DEF52, other slots stay empty")
	_with_items(["688_DamMask008"])
	check(main.equipped["hat"]["_id"] == "688_DamMask008" and main.max_hp == 181 and main.max_mp == 46 and main.max_stamina == 70 and main.player_damage == 20 and main.player_defense == 14, "Robo Mask alone on Easy: HP181/MP46/ST70/ATK20/DEF14")
	_with_items(["694_RabbitSlayerShield"])
	check(main.equipped["shield"]["_id"] == "694_RabbitSlayerShield" and main.max_hp == 171 and main.max_mp == 41 and main.max_stamina == 61 and main.player_damage == 64 and main.player_defense == 5, "Rabbit Slayer Shield alone on Easy: HP171/MP41/ST61/ATK64/DEF5")

	print("[v0.12 all293 accessories actually applied in isolation]")
	var preset: Dictionary = main._preset()
	var good := {"ring": 0, "hat": 0, "shield": 0}
	var mismatches := 0
	for item_id in acc:
		var row: Dictionary = acc[item_id]
		_with_items([str(item_id)])
		var slot := str(row["slot"])
		var eh := int(round((120.0 + float(row["extra_hp"]) + float(main.level - 1) * 12.0) * float(preset["player_hp"])))
		var em := int(round((2.0 * 10.0 + float(row["extra_mp"])) * float(preset["player_hp"])))
		var es := int(round((4.0 * 10.0 + float(row["extra_stam"])) * float(preset["player_hp"])))
		var ea := int(round((4.0 + float(main.level - 1) * 2.0 + float(row["extra_atk"])) * float(preset["player_damage"])))
		var ed := int(row["extra_def"]) + int((main.level - 1) / 2)
		var ok: bool = main.equipped[slot]["_id"] == item_id and main.max_hp == eh and main.max_mp == em and main.max_stamina == es and main.player_damage == ea and main.player_defense == ed and int(main.worn_attack_bonus) == int(row["extra_atk"])
		if ok:
			good[slot] += 1
		else:
			mismatches += 1
			if mismatches <= 6:
				print("    mismatch ", item_id, " got ", main.max_hp, "/", main.max_mp, "/", main.max_stamina, "/", main.player_damage, "/", main.player_defense, " expected ", eh, "/", em, "/", es, "/", ea, "/", ed)
	check(good["ring"] == 67 and good["hat"] == 116 and good["shield"] == 110 and mismatches == 0, "all67 rings,116 hats,110 shields auto-equip alone and match independently calculated HP/MP/ST/ATK/DEF formulas")

	print("[v0.12 simultaneous worn set / deterministic selection]")
	var full_ids := ["117_IronArmor", "688_MarakaRing", "688_DamMask008", "694_RabbitSlayerShield"]
	_with_items(full_ids)
	check(main.equipped["armor"]["_id"] == "117_IronArmor" and main.equipped["ring"]["_id"] == "688_MarakaRing" and main.equipped["hat"]["_id"] == "688_DamMask008" and main.equipped["shield"]["_id"] == "694_RabbitSlayerShield" and main.equipped["weapon"]["_id"] == "83_Plunger", "four armor/accessory slots coexist with starter weapon; no slot overwrites another")
	check(main.max_hp == 221 and main.max_mp == 84 and main.max_stamina == 82 and main.player_damage == 84 and main.player_defense == 75 and main.hp == 221 and main.mp == 84 and main.stamina == 82, "Easy full set sums raw HP44/MP42/ST21/ATK63/DEF75 + IronArmor: HP221 MP84 ST82 ATK84 DEF75, all filled")
	check(main.hp_label.text == "221 / 221" and main.mp_label.text == "84 / 84" and main.stamina_label.text == "82 / 82" and main.hp_bar.max_value == 221.0 and main.mp_bar.max_value == 84.0 and main.stamina_bar.max_value == 82.0, "three HUD bars/labels use combined gear caps")
	check(main.stats_label.text.contains("Giáp: Iron Armor") and main.stats_label.text.contains("Nhẫn: Maraka Ring") and main.stats_label.text.contains("Mũ: Robo Mask") and main.stats_label.text.contains("Khiên: Rabbit Slayer Shield") and main.stats_label.text.contains("Công 84") and main.stats_label.text.contains("Giáp 75"), "HUD lists all worn names plus ATK84/DEF75")
	print("    HUD_FULL ", main.stats_label.text.replace("\n", " | "))
	main._set_preset("normal", false)
	check(main.max_hp == 164 and main.max_mp == 62 and main.max_stamina == 61 and main.player_damage == 67 and main.player_defense == 75, "same full set on Normal removes preset scalar: HP164/MP62/ST61/ATK67/DEF75")
	main._set_preset("easy", false)
	main.inventory.erase("694_RabbitSlayerShield")
	main._recalc_stats(true)
	check(main.equipped["shield"].is_empty() and main.max_stamina == 76 and main.max_mp == 70 and main.player_damage == 25 and main.player_defense == 70, "removing the shield recalculates only its contributions: ST82→76, MP84→70, ATK84→25, DEF75→70")
	# Lower tier choice, then adding stronger choices, then removing them again.
	_with_items(["690_Corruption", "100_Crown", "152_CopperShield"])
	check(main.equipped["ring"]["_id"] == "690_Corruption" and main.equipped["hat"]["_id"] == "100_Crown" and main.equipped["shield"]["_id"] == "152_CopperShield" and main.max_hp == 209 and main.max_mp == 51 and main.max_stamina == 55 and main.player_damage == 8 and main.player_defense == 54, "lower modeled-sum set equips each available piece: HP209/MP51/ST55/ATK8/DEF54")
	for item_id in ["688_MarakaRing", "688_DamMask008", "694_RabbitSlayerShield"]:
		main.inventory[item_id] = 1
	main._recalc_stats(true)
	check(main.equipped["ring"]["_id"] == "688_MarakaRing" and main.equipped["hat"]["_id"] == "688_DamMask008" and main.equipped["shield"]["_id"] == "694_RabbitSlayerShield" and main.max_hp == 211 and main.max_mp == 84 and main.max_stamina == 82 and main.player_damage == 84 and main.player_defense == 71, "adding stronger owned pieces selects sums93/66/74 over88/18/4: HP211/MP84/ST82/ATK84/DEF71, keeping every alternative")
	for item_id in ["690_Corruption", "100_Crown", "152_CopperShield"]:
		main.inventory.erase(item_id)
	main._recalc_stats(true)
	check(main.equipped["ring"]["_id"] == "688_MarakaRing" and main.equipped["hat"]["_id"] == "688_DamMask008" and main.equipped["shield"]["_id"] == "694_RabbitSlayerShield" and main.max_hp == 211 and main.max_mp == 84 and main.max_stamina == 82 and main.player_damage == 84 and main.player_defense == 71, "removing weaker alternatives leaves current strongest set intact")
	# Zero modeled-stat items still occupy their slot, with no invented effect.
	_with_items(["105_SilverRing", "433_RingOfMAttack1", "483_HalloMask4"])
	print("    ZERO_EQUIP ring=", main.equipped["ring"].get("_id", ""), " hat=", main.equipped["hat"].get("_id", ""), " HUD=", main.stats_label.text.replace("\n", " | "))
	check(main.equipped["ring"]["_id"] == "105_SilverRing" and main.equipped["hat"]["_id"] == "483_HalloMask4" and main.max_hp == 162 and main.max_mp == 27 and main.max_stamina == 54 and main.player_damage == 5 and main.player_defense == 0, "SilverRing(regen property), RingOfMAttack(unmodeled magic8) and HalloMask4 still equip without changing modeled HP/MP/ST/ATK/DEF")
	check(main.stats_label.text.contains("Nhẫn: Silver Ring") and main.stats_label.text.contains("Mũ: Hallo Mask4") and main.equipped["ring"]["_id"] != "433_RingOfMAttack1", "zero-modeled tie picks higher original rarity50 vs1 and shows the actual worn item names")

	print("[v0.12 real attack uses worn ATK; crit capability stays honest]")
	_fresh_game(true)
	await process_frame
	_with_items(["123_RedSaberShield"])
	main._set_preset("normal", false)
	check(main.player_damage == 23 and main.player_defense == 5 and int(main.worn_attack_bonus) == 19 and main.max_hp == 120 and main.max_mp == 20 and main.max_stamina == 40, "Normal + RedSaberShield raw ATK19/DEF5: displayed damage4+19=23, defense5, no resource bonuses")
	main.enemies.clear()
	var target: Node2D = main._spawn_enemy("", false, 1.0, 1.0)
	target.hp = 100.0
	target.max_hp = 100.0
	target.position = main.player.position + Vector2(50.0, 0.0)
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(is_equal_approx(target.hp, 77.0) and absf(target.hp - 77.0) < 0.0001, "real Plunger swing through enemy.take_damage subtracts23 HP from100→77 using worn attack bonus")
	main.inventory = main._default_inventory()
	main.inventory["694_RabbitSlayerShield"] = 1
	main._recalc_stats(true)
	var deterministic := true
	for i in range(24):
		if main._roll_weapon_damage(main.equipped["weapon"]) != 51:
			deterministic = false
	check(deterministic and main.player_damage == 51 and float(main.equipped["shield"]["weapon_crit_raw_unmodeled"]) == 1.0, "Rabbit Shield raw ATK47 gives deterministic51 normal damage; raw crit capability1.0 recorded but crit chance/multiplier not invented")
	target.hp = 100.0
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(absf(target.hp - 49.0) < 0.0001, "second real swing with Rabbit Shield subtracts deterministic51 from reset target100→49")
	_with_items(full_ids)
	main._set_preset("easy", false)
	check(main._roll_weapon_damage(main.equipped["weapon"]) == 84 and main.player_damage == 84, "full Easy set hits for displayed84, including raw armor+ring+hat+shield ATK63 before preset")

	print("[v0.12 instant craft auto-equips each accessory slot]")
	_fresh_game(true)
	await process_frame
	_grant_and_craft("Craft_Helm_Crown")
	check(main._count_item("100_Crown") == 1 and main._equipment_owned("100_Crown") and main.equipped["hat"]["_id"] == "100_Crown" and main.max_hp == 186 and main.max_mp == 27 and main.max_stamina == 54 and main.player_damage == 5 and main.player_defense == 0, "real instant craft of original Crown auto-equips Hat: raw HP18 → Easy186, other stats unchanged")
	check(main._can_craft(main._recipe_by_id("Craft_Helm_Crown")) == false and main._make_recipe_row(main._recipe_by_id("Craft_Helm_Crown")) != null, "crafted accessory counts as owned for recipe gating/UI")
	_grant_and_craft("Craft_Ring_ArmorRing")
	check(main._count_item("317_ArmorRing") == 1 and main._equipment_owned("317_ArmorRing") and main.equipped["ring"]["_id"] == "317_ArmorRing" and main.max_hp == 186 and main.max_mp == 27 and main.max_stamina == 54 and main.player_damage == 5 and main.player_defense == 5, "real instant craft of original Armor Ring auto-equips and adds raw DEF5")
	_grant_and_craft("Craft_Shield_BlueShield")
	check(main._count_item("157_BlueShield") == 1 and main._equipment_owned("157_BlueShield") and main.equipped["shield"]["_id"] == "157_BlueShield" and main.max_hp == 200 and main.max_mp == 27 and main.max_stamina == 57 and main.player_damage == 5 and main.player_defense == 5, "real instant craft of original Blue Shield auto-equips raw HP10+ST2: combined Easy HP200, ST57, DEF5")
	var before_count: int = main._count_item("157_BlueShield")
	main._craft("Craft_Shield_BlueShield")
	check(main._count_item("157_BlueShield") == before_count and main._can_craft(main._recipe_by_id("Craft_Shield_BlueShield")) == false, "repeat craft of owned shield is rejected and does not duplicate it")

	print("[v0.12 hatch completion and pickup hooks]")
	_fresh_game(true)
	await process_frame
	main.craft_queue = [{"uid": 901, "recipe_id": "EggHatching_EventEgg1", "started_at": 0.0, "ready_at": 0.0}]
	var finished: int = main._poll_craft_queue(1.0)
	check(finished == 1 and main.craft_queue.is_empty() and main._count_item("480_HalloMask1") == 1 and main.equipped["hat"]["_id"] == "480_HalloMask1" and main.max_hp == 170 and main.max_mp == 27 and main.max_stamina == 54, "completed original Event Egg1 hatch adds Hallo Mask1 raw HP6 and auto-equips it: fresh Easy HP162→170")
	_fresh_game(true)
	await process_frame
	main.collect_pickup("690_PumpkinHelm25B", 1)
	check(main._count_item("690_PumpkinHelm25B") == 1 and main.equipped["hat"]["_id"] == "690_PumpkinHelm25B" and main.max_hp == 177 and main.max_mp == 42 and main.max_stamina == 69 and main.player_damage == 19 and main.player_defense == 14 and main.hp == 177 and main.mp == 42 and main.stamina == 69, "collect_pickup of original Pumpkin Helm25B auto-equips all model bonuses: HP177/MP42/ST69/ATK19/DEF14")
	check(_latest_toast() == "+1 Pumpkin Helm25B" and main.stats_label.text.contains("Mũ: Pumpkin Helm25B"), "pickup keeps its original Vietnamese toast and HUD refreshes accessory name")

	print("[v0.12 saved loadout / strongest owned restored]")
	_fresh_game(true)
	await process_frame
	main.inventory = main._default_inventory()
	for item_id in full_ids:
		main.inventory[item_id] = 1
	main.inventory["690_Corruption"] = 1
	main.inventory["100_Crown"] = 1
	main._recalc_stats(true)
	main.hp = main.max_hp - 10
	main.mp = main.max_mp - 3
	main.stamina = main.max_stamina - 4
	main.save_state()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(int(saved["version"]) == 3 and saved["inventory"].has("688_MarakaRing") and saved["inventory"].has("690_Corruption") and saved["inventory"].has("694_RabbitSlayerShield") and int(saved["hp"]) == 211 and int(saved["mp"]) == 81 and int(saved["stamina"]) == 78, "save v3 stores full accessory inventory alongside current HP211/MP81/ST78")
	main.in_game = false
	main.queue_free()
	await _frames()
	await _spawn_main()
	check(main.equipped["armor"]["_id"] == "117_IronArmor" and main.equipped["ring"]["_id"] == "688_MarakaRing" and main.equipped["hat"]["_id"] == "688_DamMask008" and main.equipped["shield"]["_id"] == "694_RabbitSlayerShield" and main._count_item("690_Corruption") == 1 and main._count_item("100_Crown") == 1, "reload restores all four best-owned accessories and keeps weaker alternatives in inventory")
	check(main.max_hp == 221 and main.max_mp == 84 and main.max_stamina == 82 and main.player_damage == 84 and main.player_defense == 75 and main.hp == 211 and main.mp == 81 and main.stamina == 78, "reload recomputes caps221/84/82 and restores saved current211/81/78 without full-heal")
	check(main.hp_label.text == "211 / 221" and main.mp_label.text == "81 / 84" and main.stamina_label.text == "78 / 82" and main.stats_label.text.contains("Nhẫn: Maraka Ring") and main.stats_label.text.contains("Khiên: Rabbit Slayer Shield"), "HUD before pressing start shows restored values and all accessory names")
	main.in_game = false
	main.queue_free()
	await _frames()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nACCESSORY EQUIPMENT RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
