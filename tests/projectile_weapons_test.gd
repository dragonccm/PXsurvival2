extends SceneTree
## v0.17: raw ammo links/icons/tuning, real transient flight, collision, charge use,
## physical ammo payload bridge and magic projectile payload continuity.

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

func _freeze_enemy(enemy: Node2D, at: Vector2, hp_value: float = 1000.0) -> void:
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
	var data: Dictionary = main.projectiles_data
	var native: Dictionary = data["native"]
	var bridge: Dictionary = data["bridge"]
	var summary: Dictionary = data["summary"]
	var modeled: Dictionary = data["modeled"]
	var legacy: Dictionary = data["unmodeled_legacy"]

	print("[v0.17 raw ammo links and projectile catalog]")
	check(int(data["schema"]) == 1 and str(data["version"]) == "0.17.0" and str(native["item_ammo_field"]).contains("+0x340") and str(native["item_ammo_lookup_field"]).contains("+0x388") and bool(native["ammo_asset_damage_read"]) and not bool(native["player_projectile_damage_consumer_complete"]), "catalog records raw ItemAsset.ammo+0x340, ammoLookup+0x388, measured damage reads and incomplete native flight consumer")
	check(str(native["swing_resource_gate"]).contains("0x270CDFC") and str(native["swing_resource_gate"]).contains("0x27041F4") and str(native["swing_ammo_reads"]).contains("0x270D498") and str(native["swing_ammo_reads"]).contains("0x29E1204"), "native evidence points to Swing, ConsumeAmmo and direct ammo/get_Damage reads")
	check(int(summary["raw_weapons"]) == 202 and int(summary["raw_ammo_links"]) == 43 and int(summary["modeled_weapons"]) == 22 and int(summary["unmodeled_legacy_weapons"]) == 21, "202 raw weapons →43 ammo links partitioned into22 real-flight families and21 prior legacy links")
	check(int(summary["raw_ammo_types_referenced"]) == 20 and int(summary["modeled_ammo_types"]) == 11 and int(summary["charged_projectile_weapons"]) == 17 and int(summary["magic_payload_projectiles"]) == 12 and int(summary["physical_raw_ammo_payload_projectiles"]) == 10, "20 referenced ammo assets;11 modeled types;17 charge-gated launchers;12 magic +10 physical payloads")
	var expected_modeled := {"101_LaserGun": true, "14_PistolSilver": true, "175_CannonGun": true, "183_Bazooka": true, "269_Bazooka_T2": true, "272_CannonGun_T2": true, "275_Bazooka_T3": true, "278_CannonGun_T3": true, "306_WeakBow": true, "308_Bow": true, "309_SteelBow": true, "310_FireBow": true, "311_JadeBow": true, "312_MagmaBow": true, "313_IcyBow": true, "315_GreenGun": true, "316_BlueGun": true, "31_Pistol": true, "387_SnowMaker": true, "567_DevilCannon": true, "570_DevilCannon2": true, "571_DevilCannon3": true}
	var modeled_ids_ok := modeled.size() == 22
	for id in modeled:
		if not expected_modeled.has(id):
			modeled_ids_ok = false
	var expected_charged := ["175_CannonGun", "183_Bazooka", "269_Bazooka_T2", "272_CannonGun_T2", "275_Bazooka_T3", "278_CannonGun_T3", "306_WeakBow", "308_Bow", "309_SteelBow", "310_FireBow", "311_JadeBow", "312_MagmaBow", "313_IcyBow", "387_SnowMaker", "567_DevilCannon", "570_DevilCannon2", "571_DevilCannon3"]
	var charged_ok := true
	var magic_ok := true
	var icons_ok := true
	var runtime_match := true
	for id in modeled:
		var row: Dictionary = modeled[id]
		var rt: Dictionary = main.items_data[id]
		var has_charge := str(row["charge_item_id"]) != ""
		if has_charge != (id in expected_charged):
			charged_ok = false
		if has_charge and (not main.items_data.has(str(row["charge_item_id"])) or main.items_data[str(row["charge_item_id"])]["native_type"] != 12):
			charged_ok = false
		var should_magic: bool = int(rt["extra_magic_atk"]) > 0
		if (str(row["channel"]) == "magic") != should_magic or should_magic != (id in ["306_WeakBow", "308_Bow", "309_SteelBow", "310_FireBow", "311_JadeBow", "312_MagmaBow", "313_IcyBow", "315_GreenGun", "316_BlueGun", "567_DevilCannon", "570_DevilCannon2", "571_DevilCannon3"]):
			magic_ok = false
		if load(str(row["icon"])) == null:
			icons_ok = false
		var stereo: Dictionary = main.items_data[str(row["ammo_id"])]
		if float(row["raw_ammo_speed"]) <= 0.0 or float(row["raw_lifetime"]) <= 0.0 or int(stereo["damage"]) != int(row["raw_ammo_damage_min"]) or int(stereo["max_damage"]) != int(row["raw_ammo_damage_max"]) or int(rt["native_type"]) != 0:
			runtime_match = false
	check(modeled_ids_ok, "exact22 modeled IDs: seven bows, four laser weapons, two pistols, six cannon/bazooka launchers, SnowMaker and three Devil Cannons")
	check(charged_ok and expected_charged.size() == 17, "17 exact charged weapon IDs point to real raw type12 ammoLookup consumables; other five modeled weapons are unlimited")
	check(magic_ok and icons_ok and runtime_match and main._count_item("307_ArrowCharges") == 0, "every modeled row has raw magic/physical partition, loaded original ammo icon and matching runtime ammo damage; main default inventory starts without charge bridge")
	var arrow: Dictionary = data["ammo_types"]["305_Arrow"]
	var laser_ammo: Dictionary = data["ammo_types"]["104_Laser"]
	var ball_ammo: Dictionary = data["ammo_types"]["176_CrazyCannonBall"]
	check(is_equal_approx(float(arrow["raw_ammo_speed"]), 0.7) and is_equal_approx(float(arrow["raw_lifetime"]), 0.6) and is_equal_approx(float(arrow["raw_y_buffer"]), 0.4) and int(arrow["raw_ammo_damage_min"]) == 8, "Arrow raw tuning recovered: speed0.7, lifetime0.6, yBuffer0.4, damage8")
	check(is_equal_approx(float(laser_ammo["raw_ammo_speed"]), 1.0) and is_equal_approx(float(laser_ammo["raw_lifetime"]), 0.5) and int(laser_ammo["raw_ammo_damage_min"]) == 7 and int(ball_ammo["raw_ammo_damage_min"]) == 102 and int(ball_ammo["raw_ammo_damage_max"]) == 102, "Laser raw speed1/lifetime0.5/damage7 and Crazy Cannon III Ball raw damage102 recover from ItemAssets")
	var legacy_expected := {"101": false, "102_FireStaff": true, "208_BlueStaff": true, "210_GoldStaff": true, "212_MagicWand": true, "214_HolyStaff": true, "331_RubyStaff": true, "333_SapphireStaff_BOOBY": true, "352_HealingStaff": true, "354_HealingStaff2": true, "355_HealingStaff3": true, "366_HealingStaff4": true, "390_CandyStaff": true, "404_RubyStaff2": true, "444_IronFist": true, "448_IronFist2": true, "449_IronFist3": true, "450_IronFist4": true, "554_HealingStaff5": true, "653_IronFist5": true, "688_HealingStaff6": true, "693_HealingStaff6CNY": true}
	legacy_expected.erase("101")
	var legacy_ok := legacy.size() == 21
	for id in legacy_expected:
		if not legacy.has(id):
			legacy_ok = false
	check(legacy_ok and legacy.has("102_FireStaff") and legacy.has("404_RubyStaff2") and legacy.has("352_HealingStaff") and legacy.has("448_IronFist2") and str(legacy["404_RubyStaff2"]["channel"]) == "magic", "other9 staff/wand families + five Iron Fists + seven Healing Staffs retain all raw ammo links but stay prior immediate-hit path")
	check(str(bridge["speed"]).contains("600.0") and str(bridge["motion"]).contains("horizontal") and str(bridge["lifetime"]).contains("_lifeTime") and str(bridge["physical_payload"]).contains("level and worn") and str(bridge["charge"]).contains("ammoLookup"), "bridge explicitly records600px/s scalar, horizontal motion, lifetime, physical payload exclusions and ammoLookup gating")

	print("[v0.17 derived damage and channel selection]")
	main._set_preset("normal", false)
	_equip_only({"14_PistolSilver": 1})
	check(main.damage_channel == "physical" and int(main.player_projectile_damage) == 4 and main._damage_hud_text() == "Công đạn 4" and main.stats_label.text.contains("Công đạn 4") and main._roll_weapon_damage(main.equipped["weapon"]) == 1, "Normal PistolSilver: real bullet payload4 / HUD Công đạn4 while legacy _roll_weapon_damage stays old floor1")
	var physical_expected := {"101_LaserGun": 7, "14_PistolSilver": 4, "31_Pistol": 4, "175_CannonGun": 102, "272_CannonGun_T2": 39, "278_CannonGun_T3": 78, "183_Bazooka": 144, "269_Bazooka_T2": 72, "275_Bazooka_T3": 89, "387_SnowMaker": 19}
	var physical_normal_ok := true
	for id in physical_expected:
		_equip_only({id: 1})
		var expected: int = physical_expected[id]
		if int(main.player_projectile_damage) != expected or main._damage_hud_text() != "Công đạn %d" % expected or main._projectile_physical_damage(main._projectile_profile(main.equipped["weapon"])) != expected:
			physical_normal_ok = false
			print("    physical projectile mismatch ", id, " got ", main.player_projectile_damage)
	check(physical_normal_ok and physical_expected.size() == 10, "Normal: all10 physical launchers use exact raw ammo damage: Laser7, bullets4, cannon102/39/78, bazooka144/72/89, snowball19; HUD matches each")
	main._set_preset("easy", false)
	_equip_only({"14_PistolSilver": 1})
	check(int(main.player_projectile_damage) == 5 and main._damage_hud_text() == "Công đạn 5" and main._projectile_physical_damage(main._projectile_profile(main.equipped["weapon"])) == 5, "Easy x1.25: raw pistol bullet4→5 and HUD Công đạn5")
	_equip_only({"101_LaserGun": 1})
	check(int(main.player_projectile_damage) == 9, "Easy x1.25: raw laser needle7→8.75 rounds9")
	_equip_only({"175_CannonGun": 1})
	check(int(main.player_projectile_damage) == 128, "Easy x1.25: raw Crazy Cannon III ball102→127.5 rounds128")
	_equip_only({"387_SnowMaker": 1})
	check(int(main.player_projectile_damage) == 24, "Easy x1.25: raw snowball19→23.75 rounds24")
	main._set_preset("normal", false)
	var magic_rows_ok := true
	for id in modeled:
		_equip_only({id: 1})
		var row: Dictionary = modeled[id]
		if str(row["channel"]) == "magic":
			if int(main.player_projectile_damage) != 0 or main._projectile_physical_damage(row) != 0 or main.damage_channel != "magic" or int(main.player_magic_damage) != int(row["raw_weapon_extra_magic_atk"]):
				magic_rows_ok = false
			if id == "306_WeakBow" and not (main._damage_hud_text() == "Công phép 5" and main._roll_weapon_damage(main.equipped["weapon"]) == 5):
				magic_rows_ok = false
			if id == "571_DevilCannon3" and not (main._damage_hud_text() == "Công phép 400" and main._roll_weapon_damage(main.equipped["weapon"]) == 400):
				magic_rows_ok = false
		elif int(main.player_magic_damage) != 0 or main.damage_channel != "physical":
			magic_rows_ok = false
	check(magic_rows_ok, "Normal all22 rows:12 magic launchers keep v0.16 weapon-only payloads (WeakBow5, DevilCannonIII400) with zero ammo-damage mixing;10 physical launchers remain physical")
	main._set_preset("easy", false)
	_equip_only({"306_WeakBow": 1})
	check(main._damage_hud_text() == "Công phép 6" and int(main.player_magic_damage) == 6 and int(main.player_projectile_damage) == 0, "Easy WeakBow projectile payload remains modeled magic6, not raw arrow8 or physical HUD")
	main._set_preset("normal", false)
	_equip_only({"83_Plunger": 1, "101_LaserGun": 1})
	check(str(main.equipped["weapon"]["_id"]) == "101_LaserGun" and int(main.player_projectile_damage) == 7, "auto-equip sees modeled ammo payload: LaserGun7 beats starter Plunger4")
	_equip_only({"83_Plunger": 1, "175_CannonGun": 1})
	check(str(main.equipped["weapon"]["_id"]) == "175_CannonGun" and int(main.player_projectile_damage) == 102, "auto-equip selects charged Crazy Cannon raw102 over Plunger4 when owned")
	_equip_only({"83_Plunger": 1, "175_CannonGun": 1, "183_Bazooka": 1})
	check(str(main.equipped["weapon"]["_id"]) == "183_Bazooka" and int(main.player_projectile_damage) == 144, "among physical launchers auto-equip picks Bazooka raw144 over Cannon102 and Plunger4")

	print("[v0.17 live launch, flight, hit and charge consumption]")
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
	check(target != null and main.player_projectiles.is_empty() and main.projectiles_fired == 0, "real solo run starts with live enemy target and zero transient shots")
	for e in main.enemies:
		if is_instance_valid(e):
			e.set_process(false)
			e.set_physics_process(false)
	main._set_preset("normal", false)
	_equip_only({"306_WeakBow": 1, "307_ArrowCharges": 2})
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.mp = main.max_mp
	var mp_before: int = main.mp
	var hp_before: float = target.hp
	main.try_player_attack()
	var shot: Dictionary = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 1 and main._count_item("307_ArrowCharges") == 1 and main.player.attack_cd > 0.0 and main.last_attack_damage_channel == "magic", "WeakBow J-equivalent launch consumes exactly one original Arrow charge, starts cooldown and records magic channel")
	check(is_equal_approx(target.hp, hp_before) and shot.size() > 0 and int(shot["damage"]) == 5 and str(shot["channel"]) == "magic" and str(shot["ammo_id"]) == "305_Arrow" and (shot["velocity"] as Vector2).is_equal_approx(Vector2(420.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 0.6) and float(shot["age"]) == 0.0 and shot["node"] is Sprite2D and (shot["node"] as Sprite2D).texture != null and main.player_projectiles.size() == 1, "keypress only spawns real Sprite2D projectile: damage5 locked, velocity420px/s from raw0.7×600, lifetime0.6, original arrow texture; target HP unchanged")
	check(main.last_attack_mp_spent == 0 and main.mp == mp_before and main._count_item("307_ArrowCharges") == 1 and int(main.projectiles_fired) == 1 and int(main.projectiles_hit) == 0, "WeakBow raw mpUse0 spends no MP, raw energy5 stays uncharged bridge; one launched / zero hit before flight")
	main._tick_player_projectiles(0.1)
	check(is_equal_approx(target.hp, hp_before) and main.player_projectiles.size() == 1 and absf(float((main.player_projectiles[0]["position"] as Vector2).x) - (main.player.position.x + 64.0)) < 0.001 and int(main.projectiles_hit) == 0, "after0.1s arrow travelled42px to player+64 and still has not reached target at+180; HP unchanged")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(hp_before - target.hp, 5.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.last_projectile_hit_damage) == 5 and int(main.last_projectile_hit_enemy_id) == target.get_instance_id() and int(main.projectiles_fired) == 1 and int(main.projectiles_hit) == 1, "after another0.3s swept arrow collision crosses target at+180, removes exactly5 HP, reports hit enemy/damage and consumes the projectile once")
	main.player.attack_cd = 0.0
	hp_before = target.hp
	main.try_player_attack()
	check(main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 1 and main._count_item("307_ArrowCharges") == 0 and main.player_projectiles.size() == 1, "second shot uses the last charge and removes Arrow from inventory exactly at zero")
	main._tick_player_projectiles(0.5)
	check(is_equal_approx(hp_before - target.hp, 5.0) and main.player_projectiles.is_empty() and main._count_item("307_ArrowCharges") == 0 and int(main.projectiles_hit) == 2, "swept0.5s update crosses target in one tick without tunnelling; second magic projectile deals5 and is removed")
	main.player.attack_cd = 0.0
	hp_before = target.hp
	mp_before = main.mp
	var fired_before: int = main.projectiles_fired
	main.try_player_attack()
	check(main.last_attack_dry_fire and not main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 0 and main.player.attack_cd > 0.0 and main.player_projectiles.is_empty() and main._count_item("307_ArrowCharges") == 0 and int(main.projectiles_fired) == fired_before and is_equal_approx(target.hp, hp_before) and main.mp == mp_before, "empty Arrow stack: WeakBow still performs dry swing/cooldown but launches nothing, spends no ammo and deals no damage")

	_equip_only({"14_PistolSilver": 1})
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	main.player.attack_cd = 0.0
	main.mp = main.max_mp
	hp_before = target.hp
	main.try_player_attack()
	check(main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 0 and main.last_attack_dry_fire == false and main.last_attack_mp_spent == 0 and main._damage_hud_text() == "Công đạn 4" and main.player_projectiles.size() == 1 and str(main.player_projectiles[0]["channel"]) == "physical" and int(main.player_projectiles[0]["damage"]) == 4 and is_equal_approx(target.hp, hp_before), "Normal PistolSilver has no raw ammoLookup: unlimited bullet4 launches without charge or MP, target not hit instantly")
	main._tick_player_projectiles(0.05)
	check(is_equal_approx(target.hp, hp_before) and main.player_projectiles.size() == 1 and int(main.projectiles_hit) == 2, "bullet halfway at+10.5px centre displacement remains in flight at0.05s; target HP still unchanged")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(hp_before - target.hp, 4.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and main.last_projectile_channel == "physical" and int(main.last_projectile_hit_damage) == 4 and int(main.projectiles_hit) == 3, "pistol bullet arrives on0.3s tick at0.35s total age and removes raw ammo4 physical HP with no legacy floor1 result")

	main._set_preset("easy", false)
	_equip_only({"14_PistolSilver": 1})
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	main.player.attack_cd = 0.0
	hp_before = target.hp
	main.try_player_attack()
	main._tick_player_projectiles(0.35)
	check(is_equal_approx(hp_before - target.hp, 5.0) and int(main.last_projectile_hit_damage) == 5 and main.player_projectiles.is_empty() and main._damage_hud_text() == "Công đạn 5" and int(main.projectiles_hit) == 4, "Easy real pistol projectile carries preset-scaled raw bullet damage5 and removes exactly5 HP on hit")

	main._set_preset("normal", false)
	_equip_only({"175_CannonGun": 1, "186_CrazyCannonCharges": 2})
	_freeze_enemy(target, main.player.position + Vector2(250.0, 0.0))
	main.player.attack_cd = 0.0
	hp_before = target.hp
	main.try_player_attack()
	check(main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 1 and main._count_item("186_CrazyCannonCharges") == 1 and main._damage_hud_text() == "Công đạn 102" and main.player_projectiles.size() == 1 and int(main.player_projectiles[0]["damage"]) == 102 and (main.player_projectiles[0]["velocity"] as Vector2).is_equal_approx(Vector2(600.0, 0.0)) and is_equal_approx(float(main.player_projectiles[0]["lifetime"]), 0.5) and is_equal_approx(target.hp, hp_before), "charged CannonGun Normal: consumes its own raw Crazy Cannon Charges, launches heavy102 physical ball at600px/s,0.5s lifetime, HUD Công đạn102")
	main._tick_player_projectiles(0.1)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before), "Normal cannonball at+60px has not yet reached target at+250; heavy payload is not melee-instant")
	main._tick_player_projectiles(0.1)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before), "Normal cannonball at+120px still in transit before target hitbox")
	main._tick_player_projectiles(0.1)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before), "Normal cannonball after0.3s total at+180px centre displacement still short of target at+250")
	main._tick_player_projectiles(0.1)
	check(is_equal_approx(hp_before - target.hp, 102.0) and main.player_projectiles.is_empty() and int(main.projectiles_hit) == 5 and main.last_projectile_resolution == "hit", "fourth0.1s tick age0.4: swept cannonball reaches target at+250 and removes exactly raw102 HP, then despawns before0.5s lifetime")

	_equip_only({"183_Bazooka": 1, "185_BazookaMissileCharges": 1})
	_freeze_enemy(target, main.player.position + Vector2(340.0, 0.0))
	main.player.attack_cd = 0.0
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 1 and main._count_item("185_BazookaMissileCharges") == 0 and main._damage_hud_text() == "Công đạn 144" and shot.size() > 0 and int(shot["damage"]) == 144 and (shot["velocity"] as Vector2).is_equal_approx(Vector2(150.0, 0.0)) and is_equal_approx(float(shot["lifetime"]), 2.0) and is_equal_approx(target.hp, hp_before), "Bazooka consumes Missile Charges, launches raw144 physical missile slowly150px/s, lifetime2s, HUD Công đạn144")
	main._tick_player_projectiles(1.0)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and is_equal_approx(float(main.player_projectiles[0]["age"]), 1.0), "slow Bazooka missile still active and harmless after1.0s at+150px travel; target at+340 beyond its centre")
	main._tick_player_projectiles(1.0)
	check(is_equal_approx(hp_before - target.hp, 144.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.projectiles_hit) == 6, "second1.0s swept update reaches target at+300px travel before lifetime2s expires and removes144 HP")

	_equip_only({"306_WeakBow": 1, "307_ArrowCharges": 1})
	_freeze_enemy(target, main.player.position + Vector2(600.0, 0.0))
	main.player.attack_cd = 0.0
	hp_before = target.hp
	var expired_before: int = main.projectiles_expired
	main.try_player_attack()
	main._tick_player_projectiles(0.5)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and int(main.projectiles_expired) == expired_before and is_equal_approx(float(main.player_projectiles[0]["age"]), 0.5), "Arrow beyond range: after0.5s at+210px flight still active below raw0.6 lifetime and target far away untouched")
	main._tick_player_projectiles(0.2)
	check(main.player_projectiles.is_empty() and is_equal_approx(target.hp, hp_before) and main.last_projectile_resolution == "expired" and int(main.projectiles_expired) == expired_before + 1 and int(main.projectiles_hit) == 6, "after0.2s more age0.7 exceeds raw0.6 lifetime: projectile expires and removes no HP")

	_equip_only({"306_WeakBow": 1, "307_ArrowCharges": 1})
	_freeze_enemy(target, main.player.position + Vector2(-170.0, 0.0))
	main.player.facing = -1
	main.player.attack_cd = 0.0
	hp_before = target.hp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(shot.size() > 0 and (shot["velocity"] as Vector2).is_equal_approx(Vector2(-420.0, 0.0)) and (shot["node"] as Sprite2D).flip_h and float((shot["origin"] as Vector2).x) < main.player.position.x and is_equal_approx(target.hp, hp_before), "facing left launches toward negative x at−420px/s from left eye-line, flips original arrow sprite; no instant damage")
	main._tick_player_projectiles(0.05)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before), "leftward arrow after0.05s at−21px travel remains in flight")
	main._tick_player_projectiles(0.2)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before), "leftward arrow after0.25s total at−105px still short of target−170")
	main._tick_player_projectiles(0.1)
	check(is_equal_approx(hp_before - target.hp, 5.0) and main.player_projectiles.is_empty() and int(main.projectiles_hit) == 7 and main.last_projectile_resolution == "hit", "leftward arrow reaches target on0.35s tick and removes same5 magic HP")

	var far_enemy: Node2D = main._spawn_enemy("")
	await process_frame
	main._spawn_timer = 9999.0
	check(far_enemy != null and is_instance_valid(far_enemy) and far_enemy != target and not far_enemy.dead, "second original enemy actor available for multi-target ordering test")
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	_freeze_enemy(far_enemy, main.player.position + Vector2(300.0, 0.0))
	_equip_only({"306_WeakBow": 1, "307_ArrowCharges": 1})
	main.player.facing = 1
	main.player.attack_cd = 0.0
	hp_before = target.hp
	var far_before: float = far_enemy.hp
	main.try_player_attack()
	main._tick_player_projectiles(0.05)
	check(main.player_projectiles.size() == 1 and is_equal_approx(target.hp, hp_before) and is_equal_approx(far_enemy.hp, far_before), "two-target lane: arrow at+21px flight not yet touching nearest target")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(hp_before - target.hp, 5.0) and is_equal_approx(far_enemy.hp, far_before) and main.player_projectiles.is_empty() and int(main.projectiles_hit) == 8 and main.last_projectile_hit_enemy_id == target.get_instance_id(), "0.3s swept arrow hits nearest living target at+180 for5, is consumed by first hit and leaves farther enemy at+300 at full HP")

	print("[v0.17 legacy path continuity and transient lifetime]")
	main._set_preset("normal", false)
	_equip_only({"352_HealingStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(70.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.hp = 100
	hp_before = target.hp
	var legacy_immediate_ok: bool = not main._is_projectile_weapon(main.equipped["weapon"]) and int(main.player_projectile_damage) == 0 and main._damage_hud_text() == "Công 2"
	main.try_player_attack()
	check(legacy_immediate_ok and not main.last_attack_spawned_projectile and main.player_projectiles.is_empty() and is_equal_approx(target.hp, hp_before) and main.hp == 105 and main.last_attack_damage_channel == "healing" and main.last_healing_cast_success and main.last_healing_cast_restored == 5 and main._roll_weapon_damage(main.equipped["weapon"]) == 2 and int(main.projectiles_fired) == 9 and int(main.projectiles_hit) == 8 and int(main.projectiles_expired) == 1, "v0.21 HealingStaff still has raw non-projectile link/HUD Công2 but now consumes MP1 to cast provisional heal5: ownHP100→105, enemy HP untouched; fired9=hit8+expired1 exactly")
	var legacy_rows_ok := true
	var runtime_legacy: Dictionary = main.staff_projectiles_data["unmodeled_legacy"]
	for id in runtime_legacy:
		_equip_only({id: 1})
		if main._is_projectile_weapon(main.equipped["weapon"]) or int(main.player_projectile_damage) != 0:
			legacy_rows_ok = false
	check(legacy_rows_ok and legacy.size() == 21 and runtime_legacy.size() == 12, "v0.17 catalog keeps21 legacy raw rows; under v0.18 only remaining12 Healing/IronFist rows stay non-projectile when auto-equipped while nine offensive staffs moved to new flight catalog")
	_equip_only({"306_WeakBow": 1, "307_ArrowCharges": 3})
	_freeze_enemy(target, main.player.position + Vector2(600.0, 0.0))
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.player_projectiles.size() == 1 and main._count_item("307_ArrowCharges") == 2 and int(main.projectiles_fired) == 10, "active WeakBow shot exists before zone transition with one additionally consumed charge")
	main.enter_zone(main.current_zone_index, false)
	await process_frame
	check(main.player_projectiles.is_empty() and int(main.projectiles_fired) == 10 and int(main.projectiles_hit) == 8 and int(main.projectiles_expired) == 1 and main._count_item("307_ArrowCharges") == 2, "zone transition clears the transient shot/node without refunding its consumed charge; counters remain fired10 = hit8 + expired1 + zone-cleared1")

	print("\nPROJECTILE WEAPONS v0.17 RESULT: %d passed, %d failed" % [passed, failed])
	main.in_game = false
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
