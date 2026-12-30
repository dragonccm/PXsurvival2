extends SceneTree
## v0.16 regression: native get_WeaponDmgM evidence, 17 offensive raw magic
## weapons, 138 worn magic-bonus rows, channel separation and live attack.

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

func _equip_only(inv: Dictionary) -> void:
	main.inventory = inv.duplicate()
	main._recalc_stats(true)

func _run() -> void:
	# Keep the level-sensitive physical control assertions deterministic even if
	# an earlier GUI capture left a progressed solo save in this test profile.
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var data: Dictionary = main.magic_weapons_data
	var native: Dictionary = data["native"]
	var bridge: Dictionary = data["bridge"]
	var summary: Dictionary = data["summary"]
	var offensive: Dictionary = data["offensive"]
	var healing: Dictionary = data["healing_staff"]
	var worn: Dictionary = data["worn_magic_bonus"]

	print("[v0.16 native magic damage evidence and raw catalog]")
	check(native["get_WeaponDmgM"]["rva"] == "0x1EC9F30" and native["get_WeaponDmgM"]["formula"] == "weapon.get_ExtraMagicAtk() + stats.DCMPBNHCAJI()", "native get_WeaponDmgM RVA0x1EC9F30 adds weapon ExtraMagicAtk and stats.DCMPBNHCAJI")
	check(native["get_ExtraMagicAtk"]["rva"] == "0x29E812C" and native["get_ExtraMagicAtk"]["reads"] == "ObscuredInt at ItemAsset+0x2BC", "get_ExtraMagicAtk RVA0x29E812C decrypts ObscuredInt at ItemAsset+0x2BC")
	check(native["stats_DCMPBNHCAJI"]["rva"] == "0x1F372D8" and str(native["stats_DCMPBNHCAJI"]["reads"]).contains("five ObscuredInt"), "stats.DCMPBNHCAJI RVA0x1F372D8 sums five stats entries; exact equipment mapping is an explicit bridge")
	check(bridge.has("offensive_channel") and bridge.has("stats_bridge") and bridge.has("healing_staff") and bridge.has("ranged_projectile"), "runtime catalog explicitly records routing, stat-sum, healing-staff and projectile boundaries")
	check(summary["raw_weapons"] == 202 and summary["extra_magic_atk_nonzero"] == 24 and summary["offensive_positive"] == 17 and summary["offensive_raw_sum"] == 2087, "raw canonical weapons: 24 nonzero extras = 17 positive offensive (sum2087) + 7 negative healing staffs")
	check(offensive.size() == 17 and healing.size() == 7 and summary["offensive_zero_physical_min"] == 12, "17 offensive rows include 12 with raw physical min=max0; seven healing staffs stay separate")
	var offensive_ids := {}
	var raw_sum := 0
	var raw_ok := true
	for id in offensive:
		var row: Dictionary = offensive[id]
		var rt: Dictionary = main.items_data[id]
		offensive_ids[id] = int(row["extra_magic_atk_raw"])
		raw_sum += int(row["extra_magic_atk_raw"])
		if int(row["extra_magic_atk_raw"]) <= 0 or int(rt["extra_magic_atk"]) != int(row["extra_magic_atk_raw"]) or int(rt["damage"]) != int(row["min_damage_raw"]) or int(rt["max_damage"]) != int(row["max_damage_raw"]) or str(rt["kind"]) != "weapon":
			raw_ok = false
	check(raw_ok and raw_sum == 2087, "all17 offensive catalog rows match runtime weapon kind, extra_magic_atk and physical damage bounds")
	check(offensive_ids == {"306_WeakBow": 5, "308_Bow": 11, "309_SteelBow": 56, "310_FireBow": 18, "311_JadeBow": 264, "312_MagmaBow": 59, "313_IcyBow": 69, "315_GreenGun": 5, "316_BlueGun": 10, "404_RubyStaff2": 60, "448_IronFist2": 42, "449_IronFist3": 98, "450_IronFist4": 192, "653_IronFist5": 223, "567_DevilCannon": 250, "570_DevilCannon2": 325, "571_DevilCannon3": 400}, "exact17 positive raw values: seven bows, two guns, three cannons, RubyStaff2, four upgraded IronFists")
	var magic_flag_rows: Array = native["raw_magic_flag_true"]
	check(magic_flag_rows.size() == 5 and magic_flag_rows.has("444_IronFist") and magic_flag_rows.has("653_IronFist5"), "raw _magic=true exists on five IronFists, including base IronFist extraMagicAtk0")
	check(not offensive.has("444_IronFist") and int(main.items_data["444_IronFist"]["extra_magic_atk"]) == 0, "base IronFist with zero magic bonus stays outside positive-magic seam")

	print("[seven healing staff enum assignments; casts remain open]")
	var seen_casts := {}
	var heal_ok := true
	for id in healing:
		var row: Dictionary = healing[id]
		var code := int(row["cast_magic_raw"])
		seen_casts[code] = int(seen_casts.get(code, 0)) + 1
		if int(row["extra_magic_atk_raw"]) != -5 or int(row["min_damage_raw"]) != 2 or int(row["max_damage_raw"]) != 2 or int(main.items_data[id]["extra_magic_atk"]) != -5 or int(row["death_effect_raw"]) != 10008 or str(row["cast_magic_name"]) == "" or code != int(native["castMagic_enum"]["values"].get(str(row["cast_magic_name"]), -1)):
			heal_ok = false
	check(heal_ok, "all seven Healing Staffs retain raw damage2..2, extraMagicAtk-5, deathEffect10008 and matching ABEHJECOGHC names")
	check(seen_casts == {10008: 1, 10009: 1, 10010: 1, 10011: 1, 10012: 1, 10013: 2}, "castMagic histogram: Healing..Healing5 once each, Healing6 twice (regular + CNY), raw10008..10013")
	var enum_values: Dictionary = native["castMagic_enum"]["values"]
	var enum_ok := enum_values.size() == 7
	var enum_expected := {"Healing": 10008, "Healing2": 10009, "Healing3": 10010, "Healing4": 10011, "Healing5": 10012, "Healing6": 10013, "Healing7": 10014}
	for enum_name in enum_expected:
		if not enum_values.has(enum_name) or int(enum_values[enum_name]) != int(enum_expected[enum_name]):
			enum_ok = false
	check(enum_ok, "native enum records Healing7=10014 while no raw weapon assigns it")
	check(int(healing["688_HealingStaff6"]["mp_use_raw"]) == 4 and int(healing["693_HealingStaff6CNY"]["mp_use_raw"]) == 3, "two Healing6 variants keep distinct raw mpUse4 versus3 (CNY), so they are not merged")
	check(str(healing["352_HealingStaff"]["modeled_channel"]) == "physical_fallback_cast_not_modeled" and bridge["healing_staff"].contains("remains open"), "negative staff extras are excluded from damage channel and actual healing cast magnitude remains explicitly open")

	print("[raw worn magic bonuses across all138 gear rows]")
	check(worn.size() == 138 and summary["worn_bonus_rows"] == 138 and summary["worn_bonus_sum"] == 758, "138 positive worn raw magic rows total758: 14 armor, 16 rings, 78 hats, 30 shields")
	var reported_counts: Dictionary = summary["worn_slot_counts"]
	var reported_sums: Dictionary = summary["worn_slot_sums"]
	check(int(reported_counts["armor"]) == 14 and int(reported_counts["ring"]) == 16 and int(reported_counts["hat"]) == 78 and int(reported_counts["shield"]) == 30 and int(reported_sums["armor"]) == 59 and int(reported_sums["ring"]) == 204 and int(reported_sums["hat"]) == 376 and int(reported_sums["shield"]) == 119, "slot counts and sums independently reconcile: armor59, rings204, hats376, shields119")
	var worn_ok := true
	var worn_slot_counts := {}
	var worn_slot_sums := {}
	for id in worn:
		var row: Dictionary = worn[id]
		var slot := str(row["slot"])
		var value := int(row["extra_magic_atk_raw"])
		worn_slot_counts[slot] = int(worn_slot_counts.get(slot, 0)) + 1
		worn_slot_sums[slot] = int(worn_slot_sums.get(slot, 0)) + value
		var rt_kind := str(main.items_data[id]["kind"])
		if value <= 0 or int(main.items_data[id].get("extra_magic_atk", -1)) != value or not (rt_kind == slot or (slot in ["ring", "hat", "shield"] and rt_kind == "material")):
			worn_ok = false
	var histogram_ok := worn_slot_counts == {"armor": 14, "hat": 78, "ring": 16, "shield": 30} and worn_slot_sums == {"armor": 59, "hat": 376, "ring": 204, "shield": 119}
	check(worn_ok and histogram_ok, "every worn row is positive and matches canonical runtime extra_magic_atk and raw slot (armor kind; accessory canonical kind material); independent histograms agree")

	print("[normal preset: all202 weapons partition into17 magic and185 physical]")
	main._set_preset("normal", false)
	var normal_magic_ok := true
	var deterministic_ok := true
	var normal_observed := {}
	for id in offensive:
		_equip_only({id: 1})
		var expected := maxi(1, int(round(float(offensive[id]["extra_magic_atk_raw"]))))
		normal_observed[id] = int(main.player_magic_damage)
		if str(main.equipped["weapon"].get("_id", "")) != id or main.damage_channel != "magic" or int(main.worn_magic_attack_bonus) != 0 or int(main.player_magic_damage) != expected:
			normal_magic_ok = false
		for sample in range(30):
			if main._roll_weapon_damage(main.equipped["weapon"]) != expected:
				deterministic_ok = false
	check(normal_magic_ok and normal_observed["306_WeakBow"] == 5 and normal_observed["311_JadeBow"] == 264 and normal_observed["571_DevilCannon3"] == 400, "Normal: all17 equip on cast and expose deterministic weapon-only magic attack equal raw extraMagicAtk (WeakBow5, Jade264, DevilCannonIII400)")
	check(deterministic_ok, "30 repeated rolls per17 weapons return the same integer: no physical roll, random spread, crit or elemental term enters modeled magic base")
	var physical_ok := true
	var physical_count := 0
	var physical_zero_ids := []
	for id in main.items_data:
		if str(main.items_data[id]["kind"]) != "weapon" or offensive.has(id):
			continue
		physical_count += 1
		_equip_only({id: 1})
		if str(main.equipped["weapon"].get("_id", "")) != id or main.damage_channel != "physical" or int(main.player_magic_damage) != 0:
			physical_ok = false
			print("    physical partition mismatch ", id)
		if int(main.items_data[id]["damage"]) == 0 and int(main.items_data[id]["extra_magic_atk"]) <= 0:
			physical_zero_ids.append(id)
			if main._roll_weapon_damage(main.equipped["weapon"]) != 1:
				physical_ok = false
				print("    zero roll mismatch ", id, " value=", main._roll_weapon_damage(main.equipped["weapon"]), " wdmg=", main.equipped["weapon"].get("damage"), " wmax=", main.equipped["weapon"].get("max_damage"), " wornatk=", main.worn_attack_bonus, " level=", main.level, " preset=", main.preset_id, " presetdmg=", main._preset().get("player_damage"))
	check(physical_ok and physical_count == 185, "remaining185 weapons stay physical with player_magic_damage0; legacy zero-damage utility weapons retain floor1")
	check(physical_zero_ids.size() == 9 and physical_zero_ids.has("14_PistolSilver") and physical_zero_ids.has("269_Bazooka_T2") and physical_zero_ids.has("Sword"), "nine raw zero-physical/zero-magic weapon assets are left on the old physical path; catalog does not guess a magic-stat term for them")
	_equip_only({"83_Plunger": 1, "102_FireStaff": 1, "444_IronFist": 1, "352_HealingStaff": 1})
	var nonmagic_ok := true
	for id in ["83_Plunger", "102_FireStaff", "444_IronFist", "352_HealingStaff"]:
		_equip_only({id: 1})
		if main.damage_channel != "physical" or int(main.player_magic_damage) != 0:
			nonmagic_ok = false
			print("    nonmagic mismatch ", id, " channel=", main.damage_channel, " magic=", main.player_magic_damage)
	_equip_only({"444_IronFist": 1})
	check(nonmagic_ok and main._roll_weapon_damage(main.equipped["weapon"]) == 3, "Plunger, FireStaff, base IronFist(_magic=true but extra0) and negative HealingStaff use legacy physical rolls (IronFist3)")

	print("[Easy preset scales modeled magic sum; auto-equip can select magic-only weapons]")
	main._set_preset("easy", false)
	var easy_ok := true
	var easy_observed := {}
	for id in offensive:
		_equip_only({id: 1})
		var expected := int(round(float(offensive[id]["extra_magic_atk_raw"]) * 1.25))
		easy_observed[id] = [int(main.player_magic_damage), main._roll_weapon_damage(main.equipped["weapon"])]
		if int(main.player_magic_damage) != expected or main._roll_weapon_damage(main.equipped["weapon"]) != expected:
			easy_ok = false
	check(easy_ok and easy_observed["306_WeakBow"] == [6, 6] and easy_observed["404_RubyStaff2"] == [75, 75] and easy_observed["653_IronFist5"] == [279, 279], "Easy x1.25 rounds all17 raw bases consistently: WeakBow5→6, RubyStaffII60→75, IronFistV223→279")
	main._set_preset("normal", false)
	_equip_only({"83_Plunger": 1, "306_WeakBow": 1})
	check(str(main.equipped["weapon"]["_id"]) == "306_WeakBow" and main.damage_channel == "magic", "auto-equip compares modeled attack: WeakBow score5 beats starter Plunger physical score4, so zero-physical bow becomes usable")
	_equip_only({"83_Plunger": 1, "404_RubyStaff2": 1})
	check(str(main.equipped["weapon"]["_id"]) == "404_RubyStaff2" and main._roll_weapon_damage(main.equipped["weapon"]) == 60, "RubyStaffII modeled attack60 beats Plunger4 and its live damage is60, not raw physical5")
	_equip_only({"306_WeakBow": 1, "311_JadeBow": 1, "571_DevilCannon3": 1, "653_IronFist5": 1})
	check(str(main.equipped["weapon"]["_id"]) == "571_DevilCannon3" and main._roll_weapon_damage(main.equipped["weapon"]) == 400, "among several owned magic weapons auto-equip picks largest modeled attack DevilCannonIII400 over Jade264/IronFist223/WeakBow5")
	_equip_only({"83_Plunger": 1, "448_IronFist2": 1})
	check(str(main.equipped["weapon"]["_id"]) == "448_IronFist2" and main._roll_weapon_damage(main.equipped["weapon"]) == 42, "IronFistII magic score42 beats its raw physical3 and Plunger4, so upgraded magic melee is also selectable")

	print("[worn raw magic terms: armor/ring/hat/shield only, each additive once]")
	var reps := [["ring", "558_ShatterSoulRing5", 32], ["hat", "694_AngryMask4", 13], ["shield", "665_MoonStaff", 14], ["armor", "662_SummerDuckII", 10]]
	var gear_ok := true
	for rep in reps:
		var slot := str(rep[0])
		var gear_id := str(rep[1])
		var value := int(rep[2])
		_equip_only({"306_WeakBow": 1, gear_id: 1})
		var expected := 5 + value
		if str(main.equipped[slot].get("_id", "")) != gear_id or int(main.worn_magic_attack_bonus) != value or main.damage_channel != "magic" or int(main.player_magic_damage) != expected or main._roll_weapon_damage(main.equipped["weapon"]) != expected:
			gear_ok = false
			print("    gear mismatch ", slot, " ", gear_id, " worn=", main.worn_magic_attack_bonus, " damage=", main.player_magic_damage)
	check(gear_ok, "one piece per slot adds its raw magic once: ring+32→37, hat+13→18, shield+14→19, armor+10→15 with WeakBow base5")
	var full_inv := {"306_WeakBow": 1}
	for rep in reps:
		full_inv[str(rep[1])] = 1
	_equip_only(full_inv)
	check(main.equipped["armor"]["_id"] == "662_SummerDuckII" and main.equipped["ring"]["_id"] == "558_ShatterSoulRing5" and main.equipped["hat"]["_id"] == "694_AngryMask4" and main.equipped["shield"]["_id"] == "665_MoonStaff", "all four representative pieces equip simultaneously; names/kinds are original though some names say Mask/Staff")
	check(int(main.worn_magic_attack_bonus) == 69 and int(main.player_magic_damage) == 74 and main._roll_weapon_damage(main.equipped["weapon"]) == 74, "Normal full set: weapon5 + worn(32+13+14+10=69) = magic attack74; weapon itself is not also counted in worn sum")
	main._update_hud()
	check(main.stats_label.text.contains("Công phép 74") and main.stats_label.text.contains("Vũ khí: Weak Bow") and not main.stats_label.text.contains("Công 0"), "HUD identifies magical channel: Công phép74 rather than misleading physical zero")
	var full_easy := int(round(74.0 * 1.25))
	main._set_preset("easy", false)
	check(int(main.worn_magic_attack_bonus) == 69 and int(main.player_magic_damage) == full_easy and main._roll_weapon_damage(main.equipped["weapon"]) == full_easy and full_easy == 93, "Easy scales the combined modeled base: (5+69)*1.25=92.5→93, worn bonus preserved across preset switch")
	main._set_preset("normal", false)
	_equip_only(full_inv)
	_equip_only({"83_Plunger": 1, "558_ShatterSoulRing5": 1, "694_AngryMask4": 1, "665_MoonStaff": 1, "662_SummerDuckII": 1})
	var physical_expected := maxi(1, int(round(4.0 + float(main.worn_attack_bonus))))
	var physical_actual: int = main._roll_weapon_damage(main.equipped["weapon"])
	if physical_actual != physical_expected:
		print("    physical separation diagnostic worn_atk=", main.worn_attack_bonus, " worn_magic=", main.worn_magic_attack_bonus, " expected=", physical_expected, " actual=", physical_actual, " level=", main.level)
	check(int(main.worn_magic_attack_bonus) == 69 and int(main.player_magic_damage) == 0 and main.damage_channel == "physical" and physical_actual == physical_expected, "same69 worn magic does not enter Plunger physical roll; physical keeps its separate raw extraAtk sum")
	_equip_only({"306_WeakBow": 1})
	main._update_hud()
	check(int(main.worn_magic_attack_bonus) == 0 and int(main.player_magic_damage) == 5 and main.stats_label.text.contains("Công phép 5"), "removing worn gear drops magic attack from74 back to weapon-only5")

	print("[live try_player_attack integration: magic damage reaches enemies and MP bridge remains separate]")
	main._on_start_pressed()
	await process_frame
	await process_frame
	main._spawn_timer = 9999.0
	if main.enemies.is_empty():
		main._spawn_enemy("")
		await process_frame
	var target: Node2D = null
	for candidate in main.enemies:
		if is_instance_valid(candidate) and not candidate.dead:
			target = candidate
			break
	check(target != null, "started solo run provides a live enemy target for real attack dispatch")
	if target != null:
		for e in main.enemies:
			if is_instance_valid(e):
				e.set_process(false)
				e.set_physics_process(false)
				if e != target:
					e.position = Vector2(-2000.0, -2000.0)
		main._set_preset("normal", false)
		_equip_only({"306_WeakBow": 1, "307_ArrowCharges": 1})
		target.position = main.player.position + Vector2(70.0, 0.0)
		target.hp = 500.0
		target.max_hp = 500.0
		main.player.facing = 1
		main.player.attack_cd = 0.0
		main.mp = main.max_mp
		var mp_before: int = main.mp
		var before: float = target.hp
		main.try_player_attack()
		check(is_equal_approx(before - target.hp, 0.0) and main.last_attack_spawned_projectile and main.last_projectile_channel == "magic", "v0.17 WeakBow releases a real projectile carrying the magic channel; no instant melee HP removal on keypress")
		main._tick_player_projectiles(0.1)
		check(is_equal_approx(before - target.hp, 5.0) and main.last_attack_damage_channel == "magic" and main.last_projectile_resolution == "hit", "actual WeakBow projectile removes exactly5 enemy HP on arrival in Normal and records magic channel")
		check(main.last_attack_mp_spent == 0 and main.mp == mp_before and main.player.attack_cd > 0.0, "WeakBow mpUse0 spends no MP; raw energy5 shots remain an open bridge, not silently charged as MP")
		_equip_only({"404_RubyStaff2": 1, "558_ShatterSoulRing5": 1, "694_AngryMask4": 1, "665_MoonStaff": 1, "662_SummerDuckII": 1})
		target.position = main.player.position + Vector2(70.0, 0.0)
		target.hp = 500.0
		target.max_hp = 500.0
		main.inventory = {"404_RubyStaff2": 1, "558_ShatterSoulRing5": 1, "694_AngryMask4": 1, "665_MoonStaff": 1, "662_SummerDuckII": 1, "69_RejPotion": 1}
		main._recalc_stats(true)
		main.player.attack_cd = 0.0
		main.mp = main.max_mp
		mp_before = main.mp
		before = target.hp
		main.try_player_attack()
		check(is_equal_approx(before - target.hp, 0.0) and main.last_attack_spawned_projectile and main.last_projectile_channel == "magic" and main.last_attack_damage_channel == "magic" and main.player_magic_damage == 129 and int(main.player_projectile_damage) == 0, "v0.18 RubyStaffII + full worn magic set releases a real magic projectile carrying129: raw60 + armor10 + ring32 + hat13 + shield14, no physical5/worn ATK/raw ammo84; no instant HP removal")
		main._tick_player_projectiles(0.1)
		check(is_equal_approx(before - target.hp, 129.0) and main.last_projectile_resolution == "hit" and main.player_projectiles.is_empty() and main.last_attack_mp_spent == 6 and main.mp == mp_before - 6 and main.mp_label.text == "%d / %d" % [main.mp, main.max_mp], "same RubyStaffII cast keeps raw mpUse6 deduction/HUD refresh and its flying bolt removes exactly129 HP on arrival")
		_equip_only({"83_Plunger": 1})
		target.hp = 500.0
		target.max_hp = 500.0
		target.position = main.player.position + Vector2(70.0, 0.0)
		main.player.attack_cd = 0.0
		before = target.hp
		main.try_player_attack()
		check(is_equal_approx(before - target.hp, 4.0) and main.last_attack_damage_channel == "physical" and int(main.player_magic_damage) == 0, "actual Plunger control swing still removes4 HP on physical channel")

	print("\nMAGIC WEAPONS v0.16 RESULT: %d passed, %d failed" % [passed, failed])
	main.in_game = false
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
