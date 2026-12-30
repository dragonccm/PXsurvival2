extends SceneTree
## v0.18: nine offensive staff/wand raw ammo links fly as real transient shots.
## Eight physical staffs use raw ammo damage; RubyStaffII keeps its v0.16 magic payload.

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
	main._update_hud()

func _freeze_enemy(enemy: Node2D, at: Vector2, hp_value: float = 5000.0) -> void:
	enemy.set_process(false)
	enemy.set_physics_process(false)
	enemy.position = at
	enemy.hp = hp_value
	enemy.max_hp = hp_value
	enemy.knockback = 0.0

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var data: Dictionary = main.staff_projectiles_data
	var native: Dictionary = data["native"]
	var bridge: Dictionary = data["bridge"]
	var summary: Dictionary = data["summary"]
	var modeled: Dictionary = data["modeled"]
	var legacy: Dictionary = data["unmodeled_legacy"]

	print("[v0.18 raw offensive staff links and catalog]")
	check(int(data["schema"]) == 1 and str(data["version"]) == "0.18.0" and str(native["item_ammo_field"]).contains("+0x340") and str(native["swing_ammo_reads"]).contains("0x29E1204") and bool(native["ammo_asset_damage_read"]) and not bool(native["player_projectile_damage_consumer_complete"]) and not bool(native["healing_cast_model_complete"]), "v0.18 catalog reuses measured raw ammo PPtr/damage reads and explicitly leaves native shot consumer and healing cast unresolved")
	check(int(summary["raw_weapons"]) == 202 and int(summary["raw_ammo_links"]) == 43 and int(summary["previous_modeled_weapons"]) == 22 and int(summary["new_staff_weapons"]) == 9 and int(summary["total_modeled_weapons_v018"]) == 31 and int(summary["remaining_legacy_weapons"]) == 12 and int(summary["remaining_healing_staffs"]) == 7 and int(summary["remaining_iron_fists"]) == 5, "43 raw links partitioned as22 prior flight +9 new offensive staffs =31 real-flight;12 remain legacy exactly7 Healing Staffs and5 Iron Fists")
	check(int(summary["raw_ammo_types_referenced"]) == 20 and int(summary["new_modeled_ammo_types"]) == 7 and int(summary["previous_modeled_ammo_types"]) == 11 and int(summary["total_modeled_ammo_types_v018"]) == 18 and int(summary["raw_ammo_types_unmodeled"]) == 2, "seven newly modeled staff ammo assets bring coverage to18 of20 raw ammo types; only HealingBullet and IronFistAmmo stay unmodeled")
	check(int(summary["new_charged_projectile_weapons"]) == 0 and int(summary["total_charged_projectile_weapons"]) == 17 and int(summary["new_magic_payload_projectiles"]) == 1 and int(summary["new_physical_raw_ammo_payload_projectiles"]) == 8 and int(summary["total_magic_payload_projectiles"]) == 13 and int(summary["total_physical_raw_ammo_payload_projectiles"]) == 18, "new staffs add zero charge-gated weapons: one magic weapon payload +eight physical raw-ammo payloads; grand totals31=13 magic+18 physical")
	var expected_ids := {"102_FireStaff": true, "208_BlueStaff": true, "210_GoldStaff": true, "212_MagicWand": true, "214_HolyStaff": true, "331_RubyStaff": true, "333_SapphireStaff_BOOBY": true, "390_CandyStaff": true, "404_RubyStaff2": true}
	var ids_ok: bool = modeled.size() == 9
	for id in modeled:
		if not expected_ids.has(id):
			ids_ok = false
	check(ids_ok and legacy.size() == 12 and not legacy.has("102_FireStaff") and legacy.has("352_HealingStaff") and legacy.has("444_IronFist"), "exact9 new IDs: Fire/Blue/Golden/Holy/Ruby/Sapphire/Candy Staff, Magic Wand and Ruby Staff II; legacy catalog holds only7 Healing +5 IronFist entries")
	var rows_ok := true
	var physical_ids := ["102_FireStaff", "208_BlueStaff", "210_GoldStaff", "212_MagicWand", "214_HolyStaff", "331_RubyStaff", "333_SapphireStaff_BOOBY", "390_CandyStaff"]
	for id in modeled:
		var row: Dictionary = modeled[id]
		var rt: Dictionary = main.items_data[id]
		var ammo_rt: Dictionary = main.items_data[str(row["ammo_id"])]
		var should_magic: bool = int(rt["extra_magic_atk"]) > 0
		if (str(row["channel"]) == "magic") != should_magic or should_magic != (id == "404_RubyStaff2"):
			rows_ok = false
		if int(ammo_rt["native_type"]) != 19 or int(ammo_rt["damage"]) != int(row["raw_ammo_damage_min"]) or int(ammo_rt["max_damage"]) != int(row["raw_ammo_damage_max"]):
			rows_ok = false
		if load(str(row["icon"])) == null or int(rt["native_type"]) != 0 or str(row["charge_item_id"]) != "" or float(row["raw_ammo_speed"]) <= 0.0 or float(row["raw_lifetime"]) <= 0.0:
			rows_ok = false
	check(rows_ok, "all9 rows match canonical raw weapon/ammo runtime entries, load original icon textures, have positive raw speed/lifetime and empty ammoLookup; only RubyStaffII has positive extra-magic channel")
	var expected_ammo := {"103_Fireball": [18, 0.2, 1.5], "209_IceBall": [21, 0.25, 1.5], "211_GoldStaffBall": [25, 0.25, 1.5], "213_MiniFireball": [3, 0.25, 1.0], "215_HolyStaffAmmo": [51, 0.3, 1.0], "332_RubyStaffAmmo": [84, 0.3, 1.0], "334_SapphireStaffAmmo": [65, 0.3, 1.0]}
	var tuning_ok: bool = data["ammo_types"].size() == 7
	for id in expected_ammo:
		var raw_values: Array = expected_ammo[id]
		if not data["ammo_types"].has(id):
			tuning_ok = false
			continue
		var ammo_row: Dictionary = data["ammo_types"][id]
		if int(ammo_row["raw_ammo_damage_min"]) != int(raw_values[0]) or int(ammo_row["raw_ammo_damage_max"]) != int(raw_values[0]) or absf(float(ammo_row["raw_ammo_speed"]) - float(raw_values[1])) > 0.000001 or absf(float(ammo_row["raw_lifetime"]) - float(raw_values[2])) > 0.000001 or absf(float(ammo_row["raw_y_buffer"]) - 0.4) > 0.000001 or int(ammo_row["raw_energy"]) != 0 or int(ammo_row["raw_status_effect"]) != 0:
			tuning_ok = false
	check(tuning_ok and expected_ammo.size() == 7, "seven new ammo assets decode exact raw bounds: Fireball18/.2/1.5s, IceBall21/.25/1.5s, GoldBall25/.25/1.5s, MiniFireball3/.25/1s, Holy51/.3/1s, Ruby84/.3/1s, Sapphire65/.3/1s; energy/status0")
	check(is_equal_approx(float(modeled["331_RubyStaff"]["raw_ammo_damage_min"]), 84.0) and str(modeled["331_RubyStaff"]["channel"]) == "physical" and is_equal_approx(float(modeled["404_RubyStaff2"]["raw_ammo_damage_min"]), 84.0) and int(modeled["404_RubyStaff2"]["raw_weapon_extra_magic_atk"]) == 60 and str(modeled["404_RubyStaff2"]["channel"]) == "magic", "same Ruby Staff Ammo84: base RubyStaff is physical raw-ammo shooter while upgraded RubyStaffII stays magic with raw weapon extra60 and ignores ammo84 for payload")
	var legacy_ok: bool = legacy.size() == 12
	for id in legacy:
		if str(legacy[id]["reason"]).findn("Healing") < 0 and str(legacy[id]["reason"]).findn("IronFist") < 0:
			legacy_ok = false
	check(legacy_ok and str(legacy["352_HealingStaff"]["ammo_id"]) == "353_HealingBullet" and str(legacy["444_IronFist"]["ammo_id"]) == "445_IronFistAmmo", "all12 retained legacy entries explain Healing-bullet healing or IronFist melee-effect semantics; raw HealingBullet/IronFistAmmo links preserved")
	check(str(bridge["speed"]).contains("600.0") and str(bridge["motion"]).contains("horizontal") and str(bridge["physical_payload"]).contains("raw weapon2..5") and str(bridge["magic_payload"]).contains("RubyStaffII") and str(bridge["charge"]).contains("ammoLookup") and str(bridge["resources"]).contains("RubyStaffII6"), "bridge distinguishes physical ammo payload18..84 from old weapon damage2..5, RubyStaffII magic payload from ammo84, unlimited no-charge shots and separately spent raw MP")

	print("[v0.18 derived payloads and autoequip]")
	main._set_preset("normal", false)
	var normal_expected := {"102_FireStaff": 18, "208_BlueStaff": 21, "210_GoldStaff": 25, "212_MagicWand": 3, "214_HolyStaff": 51, "331_RubyStaff": 84, "333_SapphireStaff_BOOBY": 65, "390_CandyStaff": 21}
	var normal_ok := true
	for id in normal_expected:
		_equip_only({id: 1})
		var expected: int = normal_expected[id]
		if not main._is_projectile_weapon(main.equipped["weapon"]) or main.damage_channel != "physical" or int(main.player_projectile_damage) != expected or main._damage_hud_text() != "Công đạn %d" % expected or not main.stats_label.text.contains("Công đạn %d" % expected):
			normal_ok = false
			print("    staff Normal payload mismatch ", id, " got ", main.player_projectile_damage)
	check(normal_ok and normal_expected.size() == 8, "Normal physical Channel: all8 staff/wands expose raw ammo damage Fire18, Blue21, Gold25, Wand3, Holy51, Ruby84, Sapphire65, Candy21 and live HUD Công đạn matches")
	var old_roll_expected := {"102_FireStaff": 2, "208_BlueStaff": 3, "210_GoldStaff": 3, "212_MagicWand": 1, "214_HolyStaff": 5, "331_RubyStaff": 5, "333_SapphireStaff_BOOBY": 4, "390_CandyStaff": 3}
	var old_roll_ok := true
	for id in old_roll_expected:
		_equip_only({id: 1})
		if main._roll_weapon_damage(main.equipped["weapon"]) != int(old_roll_expected[id]):
			old_roll_ok = false
	check(old_roll_ok and old_roll_expected.size() == 8, "v0.18 does not overwrite _roll_weapon_damage legacy weapon-only roll: Fire2/Blue3/Gold3/Wand1/Holy5/Ruby5/Sapphire4/Candy3; only actual released staff shot uses raw ammo payload")
	main._set_preset("easy", false)
	var easy_expected := {"102_FireStaff": 23, "208_BlueStaff": 26, "210_GoldStaff": 31, "212_MagicWand": 4, "214_HolyStaff": 64, "331_RubyStaff": 105, "333_SapphireStaff_BOOBY": 81, "390_CandyStaff": 26}
	var easy_ok := true
	for id in easy_expected:
		_equip_only({id: 1})
		if int(main.player_projectile_damage) != int(easy_expected[id]) or not main._damage_hud_text().contains(str(easy_expected[id])):
			easy_ok = false
			print("    staff Easy payload mismatch ", id, " got ", main.player_projectile_damage)
	check(easy_ok and easy_expected.size() == 8, "Easy×1.25 rounds raw staff ammo payloads: Fire18→23, Blue21→26, Gold25→31, Wand3→4, Holy51→64, Ruby84→105, Sapphire65→81, Candy21→26; HUD tracks all8")
	main._set_preset("normal", false)
	_equip_only({"404_RubyStaff2": 1})
	check(main.damage_channel == "magic" and int(main.player_magic_damage) == 60 and int(main.player_projectile_damage) == 0 and main._projectile_physical_damage(main._projectile_profile(main.equipped["weapon"])) == 0 and main._damage_hud_text() == "Công phép 60" and main.stats_label.text.contains("Công phép 60") and main._roll_weapon_damage(main.equipped["weapon"]) == 60, "Normal RubyStaffII: projectile profile recognized but magic channel exposes weapon payload60/HUD Công phép60, not raw RubyStaff Ammo84 or base physical weapon5")
	main._set_preset("easy", false)
	_equip_only({"404_RubyStaff2": 1})
	check(main._damage_hud_text() == "Công phép 75" and int(main.player_magic_damage) == 75 and int(main.player_projectile_damage) == 0, "Easy RubyStaffII retains v0.16 magic payload60×1.25=75, not ammo84×1.25=105")
	main._set_preset("normal", false)
	_equip_only({"83_Plunger": 1, "102_FireStaff": 1})
	check(str(main.equipped["weapon"]["_id"]) == "102_FireStaff" and int(main.player_projectile_damage) == 18, "autoequip sees new real shot payload: Fire Staff raw ammo18 beats starter Plunger legacy4")
	_equip_only({"83_Plunger": 1, "331_RubyStaff": 1})
	check(str(main.equipped["weapon"]["_id"]) == "331_RubyStaff" and int(main.player_projectile_damage) == 84, "autoequip chooses base RubyStaff raw shot84 over Plunger4 when owned; physical staff score is not limited to old weapon damage5")
	_equip_only({"83_Plunger": 1, "404_RubyStaff2": 1})
	check(str(main.equipped["weapon"]["_id"]) == "404_RubyStaff2" and int(main.player_magic_damage) == 60 and main.damage_channel == "magic", "RubyStaffII still chosen through v0.16 positive magic score while merged flight profile keeps it out of physical projectile HUD damage")

	print("[v0.18 live staff flight, payload, MP and original sprites]")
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
	check(target != null and main.player_projectiles.is_empty() and main.projectiles_fired == 0, "real solo run provides live enemy; zero transient shots/counters before first staff cast")
	for e in main.enemies:
		if is_instance_valid(e):
			e.set_process(false)
			e.set_physics_process(false)
	main._set_preset("normal", false)

	_equip_only({"102_FireStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(120.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.mp = main.max_mp
	var mp_before: int = main.mp
	var hp_before: float = target.hp
	main.try_player_attack()
	var shot: Dictionary = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and not main.last_attack_dry_fire and main.last_attack_ammo_spent == 0 and main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and main.player.attack_cd > 0.0 and main._damage_hud_text() == "Công đạn 18" and is_equal_approx(target.hp, hp_before), "Fire Staff Normal: consumes no inventory charge, spends raw mpUse1, launches without instant HP loss; HUD Công đạn18 instead of old weapon2")
	check(shot.size() > 0 and int(shot["damage"]) == 18 and str(shot["ammo_id"]) == "103_Fireball" and str(shot["channel"]) == "physical" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(120.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.5) and float(shot["age"]) == 0.0 and shot["node"] is Sprite2D and (shot["node"] as Sprite2D).texture != null and not (shot["node"] as Sprite2D).flip_h and main.player_projectiles.size() == 1 and int(main.projectiles_fired) == 1, "Fire Staff shot is real Sprite2D using original Fireball texture: locked payload18, raw speed.2→120px/s, lifetime1.5s, age0, facing right; fired1")
	main._tick_player_projectiles(0.5)
	check(is_equal_approx(target.hp, hp_before) and main.player_projectiles.size() == 1 and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 82.0)) < 0.001 and absf(float(main.player_projectiles[0]["age"]) - 0.5) < 0.0001 and int(main.projectiles_hit) == 0, "after0.5s slow Fireball travelled60px to player+82, remains short of target+120 and removes no HP")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(hp_before - target.hp, 18.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.last_projectile_hit_damage) == 18 and str(main.last_projectile_channel) == "physical" and int(main.projectiles_fired) == 1 and int(main.projectiles_hit) == 1 and int(main.projectiles_expired) == 0, "next0.3s swept movement hits at0.8s total age for exactly raw ammo18 HP, removes shot and records hit1/fired1")

	_equip_only({"208_BlueStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(-170.0, 0.0))
	main.player.facing = -1
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and main._damage_hud_text() == "Công đạn 21" and is_equal_approx(target.hp, hp_before) and shot.size() > 0 and int(shot["damage"]) == 21 and str(shot["ammo_id"]) == "209_IceBall" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(-150.0, 0.0)) and (shot["node"] as Sprite2D).flip_h and load("res://assets/extracted/sprites/IceBall @1104.png") == (shot["node"] as Sprite2D).texture and int(shot["damage"]) != main._roll_weapon_damage(main.equipped["weapon"]), "Blue Staff spends MP1 and releases leftward original IceBall sprite at−150px/s for raw21 damage, not legacy physical roll3; target unchanged at launch")
	main._tick_player_projectiles(0.5)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x - 97.0)) < 0.001, "leftward Ice Ball after0.5s is75px from its eye-line origin (player−97) and still short of target−170")
	main._tick_player_projectiles(0.5)
	check(is_equal_approx(hp_before - target.hp, 21.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and main.last_projectile_hit_enemy_id == target.get_instance_id() and int(main.projectiles_fired) == 2 and int(main.projectiles_hit) == 2 and int(main.projectiles_expired) == 0, "swept leftward Ice Ball hits at1.0s total flight for raw21 HP and despawns; fired2=hit2")

	main._set_preset("normal", false)
	_equip_only({"210_GoldStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(120.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and main._damage_hud_text() == "Công đạn 25" and shot.size() > 0 and int(shot["damage"]) == 25 and str(shot["ammo_id"]) == "211_GoldStaffBall" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(150.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.5) and (shot["node"] as Sprite2D).texture == load("res://assets/extracted/sprites/GoldBall @1102.png") and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 3, "Golden Staff consumes raw MP1, fires its distinct original GoldBall sprite at150px/s/lifetime1.5s, payload raw25/HUD Công đạn25, no instant hit; fired3")
	main._tick_player_projectiles(0.2)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 52.0)) < 0.001, "Gold Ball after0.2s moved30px to player+52 with target at+120 still untouched")
	main._tick_player_projectiles(0.5)
	check(is_equal_approx(hp_before - target.hp, 25.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 3, "Gold Ball arrives during next0.5s sweep at0.7s age and removes raw25 HP once")

	_equip_only({"212_MagicWand": 1})
	_freeze_enemy(target, main.player.position + Vector2(300.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 0 and main.mp == mp_before and main._damage_hud_text() == "Công đạn 3" and shot.size() > 0 and int(shot["damage"]) == 3 and str(shot["ammo_id"]) == "213_MiniFireball" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(150.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.0) and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 4, "Magic Wand raw mpUse0 launches its original Fireball-based MiniFireball sprite at150px/s, lifetime1s, payload3; no instant damage, fired4")
	main._tick_player_projectiles(0.5)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float(main.player_projectiles[0]["age"]) - 0.5) < 0.0001 and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 97.0)) < 0.001, "Mini Fireball at0.5s still active at its maximum nominal midpoint player+97, target+300 far outside range")
	main._tick_player_projectiles(0.6)
	check(main.player_projectiles.is_empty() and is_equal_approx(target.hp, hp_before) and main.last_projectile_resolution == "expired" and int(main.projectiles_expired) == 1 and int(main.projectiles_fired) == 4 and int(main.projectiles_hit) == 3, "Mini Fireball age1.1 exceeds raw1.0s lifetime: expires without damage; counters fired4=hit3+expired1")
	_equip_only({"212_MagicWand": 1})
	_freeze_enemy(target, main.player.position + Vector2(100.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	check(main.last_attack_spawned_projectile and not main.last_attack_dry_fire and main.last_attack_ammo_spent == 0 and main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 5, "Magic Wand with no inventory ammo charge fires again immediately after cooldown reset; no dry flag/ammo spent, fired5, target still full")
	main._tick_player_projectiles(0.3)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 67.0)) < 0.001, "second Mini Fireball at0.3s is atplayer+67 and has not reached near target+100")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(hp_before - target.hp, 3.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 4 and int(main.projectiles_fired) == 5 and int(main.projectiles_expired) == 1, "second projectile arrives at0.6s age and removes raw MiniFireball3 HP; fired5=hit4+expired1")

	main._set_preset("normal", false)
	_equip_only({"214_HolyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(160.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and main._damage_hud_text() == "Công đạn 51" and shot.size() > 0 and int(shot["damage"]) == 51 and str(shot["ammo_id"]) == "215_HolyStaffAmmo" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(180.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.0) and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 6, "Holy Staff spends MP1 and launches original HolyStaffAmmo sprite at180px/s/lifetime1s for raw51/HUD Công đạn51, rather than old weapon5; no immediate hit")
	main._tick_player_projectiles(0.8)
	check(is_equal_approx(hp_before - target.hp, 51.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 5, "Holy bolt impacts at0.8s age and removes exactly51 HP, then despawns")

	_equip_only({"331_RubyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(150.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 4 and main.mp == mp_before - 4 and main._damage_hud_text() == "Công đạn 84" and shot.size() > 0 and int(shot["damage"]) == 84 and str(shot["ammo_id"]) == "332_RubyStaffAmmo" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(180.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.0) and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 7, "base Ruby Staff is a physical shooter: spends raw MP4, fires linked Ruby Staff Ammo at180px/s for raw84/HUD Công đạn84, no instant damage, fired7")
	main._tick_player_projectiles(0.5)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 112.0)) < 0.001, "Ruby Staff bolt after0.5s moved90px to player+112 while target at+150 remains alive at full HP")
	main._tick_player_projectiles(0.25)
	check(is_equal_approx(hp_before - target.hp, 84.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 6, "Ruby Staff bolt hits on next0.25s swept update at0.75s age and removes raw84 HP once")

	_equip_only({"333_SapphireStaff_BOOBY": 1})
	_freeze_enemy(target, main.player.position + Vector2(120.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 3 and main.mp == mp_before - 3 and main._damage_hud_text() == "Công đạn 65" and shot.size() > 0 and int(shot["damage"]) == 65 and str(shot["ammo_id"]) == "334_SapphireStaffAmmo" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(180.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.0) and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 8, "Sapphire Staff spends MP3, launches raw Sapphire Staff Ammo65 at180px/s/lifetime1s, HUD Công đạn65; old weapon roll4 is not shot damage")
	main._tick_player_projectiles(0.5)
	check(is_equal_approx(hp_before - target.hp, 65.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 7 and int(main.projectiles_fired) == 8 and int(main.projectiles_expired) == 1, "Sapphire bolt reaches target+120 during0.5s swept update and removes65 HP; fired8=hit7+expired1")

	_equip_only({"390_CandyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(100.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 2 and main.mp == mp_before - 2 and main._damage_hud_text() == "Công đạn 21" and shot.size() > 0 and int(shot["damage"]) == 21 and str(shot["ammo_id"]) == "209_IceBall" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(150.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.5) and (shot["node"] as Sprite2D).texture == load("res://assets/extracted/sprites/IceBall @1104.png") and is_equal_approx(target.hp, hp_before) and int(main.projectiles_fired) == 9, "Candy Staff spends raw MP2, reuses raw IceBall ammo sprite/tuning at150px/s/lifetime1.5s with physical payload21, HUD Công đạn21; no instant damage, fired9")
	main._tick_player_projectiles(0.3)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 67.0)) < 0.001, "Candy Ice Ball at0.3s is atplayer+67 and has not reached target+100")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(hp_before - target.hp, 21.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 8, "Candy projectile hits at0.6s total age for exactly21 HP and is removed")

	_equip_only({"404_RubyStaff2": 1, "558_ShatterSoulRing5": 1, "694_AngryMask4": 1, "665_MoonStaff": 1, "662_SummerDuckII": 1})
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	var magic_ready: bool = main.damage_channel == "magic" and int(main.player_magic_damage) == 129 and int(main.player_projectile_damage) == 0 and main.worn_magic_attack_bonus == 69 and main._damage_hud_text() == "Công phép 129"
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(magic_ready and main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 0 and main.last_attack_mp_spent == 6 and main.mp == mp_before - 6 and main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and shot.size() > 0 and int(shot["damage"]) == 129 and str(shot["channel"]) == "magic" and str(shot["ammo_id"]) == "332_RubyStaffAmmo" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(180.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 1.0) and int(main.projectiles_fired) == 10, "RubyStaffII + full worn magic gear: Normal payload129 (weapon60+armor10+ring32+hat13+shield14), MP−6, real physical-speed flight180px/s1s carrying magic damage129; raw ammo84 added nowhere, no instant HP loss")
	main._tick_player_projectiles(0.5)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 112.0)) < 0.001 and str(main.last_projectile_channel) == "magic" and int(main.projectiles_hit) == 8, "magic RubyStaffII bolt after0.5s atplayer+112 still flying toward target+180, target HP unchanged")
	main._tick_player_projectiles(0.25)
	check(is_equal_approx(hp_before - target.hp, 129.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and str(main.last_projectile_channel) == "magic" and int(main.last_projectile_hit_damage) == 129 and int(main.projectiles_hit) == 9 and int(main.projectiles_fired) == 10 and int(main.projectiles_expired) == 1, "RubyStaffII flying bolt removes exactly129 HP on arrival, records magic hit damage129/channel magic; final counters fired10=hit9+expired1, zero active")

	print("[v0.18 retained immediate Healing/IronFist controls]")
	var remaining_rows_ok: bool = legacy.size() == 12
	for id in legacy:
		_equip_only({id: 1})
		if main._is_projectile_weapon(main.equipped["weapon"]) or int(main.player_projectile_damage) != 0:
			remaining_rows_ok = false
	check(remaining_rows_ok, "all7 Healing Staff variants and5 Iron Fists remain non-projectile under merged v0.17+v0.18 catalogs even when auto-equipped")
	_equip_only({"448_IronFist2": 1})
	_freeze_enemy(target, main.player.position + Vector2(70.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	mp_before = main.mp
	hp_before = target.hp
	var fist_ready: bool = main.damage_channel == "magic" and int(main.player_magic_damage) == 42 and main._damage_hud_text() == "Công phép 42"
	main.try_player_attack()
	check(fist_ready and not main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 0 and main.last_attack_mp_spent == 2 and main.mp == mp_before - 2 and main.player_projectiles.is_empty() and is_equal_approx(hp_before - target.hp, 42.0) and int(main.projectiles_fired) == 10 and int(main.projectiles_hit) == 9 and int(main.projectiles_expired) == 1, "Iron Fist II remains prior immediate melee-effect magic hit: Normal42 HUD Công phép42, raw mpUse2, no projectile/fired increment, target loses42 immediately; projectile totals unchanged")

	print("\nSTAFF PROJECTILES v0.18 RESULT: %d passed, %d failed" % [passed, failed])
	main.in_game = false
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
