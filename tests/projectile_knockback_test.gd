extends SceneTree
## v0.19: raw ammo ItemAsset.knockbackMultiplier reaches real projectile
## impacts. Zero no longer inherits melee knockback; nonzero scales the
## explicit Enemy impulse bridge, accumulates, reverses with facing and decays.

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

func _freeze_enemy(enemy: Node2D, at: Vector2, hp_value: float = 500.0) -> void:
	enemy.set_process(false)
	enemy.set_physics_process(false)
	enemy.position = at
	enemy.hp = hp_value
	enemy.max_hp = hp_value
	enemy.dead = false
	enemy.is_boss = false
	enemy.speed = 0.0
	enemy.attack_cd = 9999.0
	enemy.knockback = 0.0
	enemy.hit_flash = 0.0

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var catalog17: Dictionary = main.projectiles_data
	var catalog18: Dictionary = main.staff_projectiles_data

	print("[v0.19 raw ItemAsset.knockbackMultiplier catalog evidence]")
	var nonzero_expected := {"103_Fireball": 2.0, "176_CrazyCannonBall": 2.0, "209_IceBall": 3.0, "215_HolyStaffAmmo": 1.0, "273_CrazyCannonBall_T2": 2.0, "279_CrazyCannonBall_T3": 2.0, "332_RubyStaffAmmo": 1.0, "334_SapphireStaffAmmo": 1.0, "386_SnowMakerSnowBall": 2.0, "568_CrazyCannonBall_T4": 2.0}
	var merged_ammo: Dictionary = {}
	for catalog in [catalog17, catalog18]:
		for ammo_id in catalog["ammo_types"]:
			var ammo_row: Dictionary = catalog["ammo_types"][ammo_id]
			if bool(ammo_row["modeled_family"]):
				merged_ammo[ammo_id] = ammo_row
	var raw_rows_ok: bool = merged_ammo.size() == 18 and nonzero_expected.size() == 10
	var raw_nonzero_count := 0
	var raw_zero_count := 0
	var raw_zero_resources := 0
	for ammo_id in merged_ammo:
		var ammo_row: Dictionary = merged_ammo[ammo_id]
		var raw_kb := float(ammo_row["raw_knockback_multiplier"])
		if raw_kb > 0.0:
			raw_nonzero_count += 1
			if not nonzero_expected.has(ammo_id) or not is_equal_approx(raw_kb, float(nonzero_expected[ammo_id])):
				raw_rows_ok = false
		else:
			raw_zero_count += 1
			if raw_kb != 0.0 or nonzero_expected.has(ammo_id):
				raw_rows_ok = false
		if int(ammo_row["raw_energy"]) == 0 and int(ammo_row["raw_status_effect"]) == 0 and float(ammo_row["raw_status_duration"]) == 0.0:
			raw_zero_resources += 1
		else:
			raw_rows_ok = false
	check(raw_rows_ok and raw_nonzero_count == 10 and raw_zero_count == 8 and raw_zero_resources == 18, "canonical18 modeled ammo types: exact10 nonzero raw knockback values Fireball2, all four CannonBalls2, SnowBall2, IceBall3, Holy/Ruby/Sapphire1; other8 exactly0; all18 raw energy/status/duration0")
	var expected_by_weapon := {}
	for id in nonzero_expected:
		expected_by_weapon[id] = float(nonzero_expected[id])
	var weapon_zero_expected := ["101_LaserGun", "14_PistolSilver", "183_Bazooka", "269_Bazooka_T2", "275_Bazooka_T3", "306_WeakBow", "308_Bow", "309_SteelBow", "310_FireBow", "311_JadeBow", "312_MagmaBow", "313_IcyBow", "315_GreenGun", "316_BlueGun", "31_Pistol", "210_GoldStaff", "212_MagicWand"]
	var all_profiles_ok: bool = catalog17["modeled"].size() + catalog18["modeled"].size() == 31 and weapon_zero_expected.size() == 17
	var profile_nonzero_count := 0
	for catalog in [catalog17, catalog18]:
		for weapon_id in catalog["modeled"]:
			var profile: Dictionary = catalog["modeled"][weapon_id]
			var ammo_id := str(profile["ammo_id"])
			var expected := float(nonzero_expected.get(ammo_id, 0.0))
			var got: float = main._projectile_knockback_multiplier(profile)
			if not is_equal_approx(got, expected):
				all_profiles_ok = false
				print("    kb mismatch ", weapon_id, " ammo=", ammo_id, " got=", got, " expected=", expected)
			if got > 0.0:
				profile_nonzero_count += 1
	check(all_profiles_ok and profile_nonzero_count == 14, "all31 modeled launchers resolve multiplier from linked type19 ammo, never weapon value:14 shooters nonzero (seven v0.17 cannons/snow/Devils + seven v0.18 staff lines),17 zero")
	var nonzero_weapons_expected := {"175_CannonGun": 2.0, "272_CannonGun_T2": 2.0, "278_CannonGun_T3": 2.0, "387_SnowMaker": 2.0, "567_DevilCannon": 2.0, "570_DevilCannon2": 2.0, "571_DevilCannon3": 2.0, "102_FireStaff": 2.0, "208_BlueStaff": 3.0, "214_HolyStaff": 1.0, "331_RubyStaff": 1.0, "333_SapphireStaff_BOOBY": 1.0, "390_CandyStaff": 3.0, "404_RubyStaff2": 1.0}
	var nonzero_weapons_ok: bool = nonzero_weapons_expected.size() == 14
	for weapon_id in nonzero_weapons_expected:
		var catalog: Dictionary = catalog17 if catalog17["modeled"].has(weapon_id) else catalog18
		if not catalog["modeled"].has(weapon_id) or not is_equal_approx(main._projectile_knockback_multiplier(catalog["modeled"][weapon_id]), float(nonzero_weapons_expected[weapon_id])):
			nonzero_weapons_ok = false
	for weapon_id in weapon_zero_expected:
		var catalog: Dictionary = catalog17 if catalog17["modeled"].has(weapon_id) else catalog18
		if not catalog["modeled"].has(weapon_id) or main._projectile_knockback_multiplier(catalog["modeled"][weapon_id]) != 0.0:
			nonzero_weapons_ok = false
	check(nonzero_weapons_ok, "exact14 weapon IDs mapped to their raw ammo multiplier: CannonGun/T2/T3, SnowMaker, three Devil Cannons, Fire/Blue/Holy/Ruby/Sapphire/Candy Staff and RubyII; every other modeled weapon including Bazookas/Arrows/Laser weapons resolves0")

	print("[v0.19 live projectile impulse versus raw multiplier]")
	main._on_start_pressed()
	await process_frame
	await process_frame
	main._spawn_timer = 9999.0
	# Deterministic grounded target: random zone pools can pick a flying bee,
	# whose own _physics_process moves to hover altitude after the magic shot.
	# That would remove it vertically from later frozen-lane impact fixtures.
	var target: Node2D = main._spawn_enemy("slime")
	await process_frame
	main._spawn_timer = 9999.0
	check(target != null and is_instance_valid(target) and str(target.enemy_key) == "slime" and not bool(target.flying), "deterministic grounded slime fixture spawned through real _spawn_enemy; full Enemy._physics_process remains usable between shots")
	for candidate in main.enemies:
		if is_instance_valid(candidate) and not candidate.dead:
			candidate.set_process(false)
			candidate.set_physics_process(false)
			if candidate != target:
				candidate.position = Vector2(-2000.0, -2000.0)
	check(target != null and target.has_method("take_damage") and main.last_projectile_hit_knockback_multiplier == 0.0 and main.last_projectile_hit_knockback_impulse == 0.0, "real solo enemy actor ready; new last-hit multiplier/impulse telemetry starts at zero")
	main._set_preset("normal", false)

	# v0.20: Plunger immediately passes its own raw weapon multiplier2.0 →290.
	# The raw0..3 ammo projectile cases below remain independent of this.
	_equip_only({"83_Plunger": 1})
	_freeze_enemy(target, main.player.position + Vector2(70.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(not main.last_attack_spawned_projectile and main.player_projectiles.is_empty() and is_equal_approx(target.hp, 496.0) and is_equal_approx(target.knockback, 290.0) and int(main.projectiles_fired) == 0 and is_equal_approx(main.last_swing_knockback_multiplier, 2.0) and is_equal_approx(main.last_swing_knockback_impulse_total, 290.0) and int(main.last_swing_knockback_targets) == 1, "melee Plunger v0.20 control: immediate4 HP, raw weapon multiplier2.0 →290 impulse now consumed; still no projectile/fired increment")

	# raw0: the old unconditional145 must disappear entirely.
	_equip_only({"101_LaserGun": 1})
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var shot: Dictionary = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and int(main.projectiles_fired) == 1 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and shot.size() > 0 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 0.0) and int(shot["damage"]) == 7 and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 0.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 0.0), "raw0 LaserGun bullet spawns damage7 with shot multiplier0; target500 HP/zero impulse before arrival, last-hit telemetry reset0")
	main._tick_player_projectiles(0.3)
	check(is_equal_approx(target.hp, 493.0) and target.knockback == 0.0 and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 0.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 0.0) and int(main.projectiles_fired) == 1 and int(main.projectiles_hit) == 1 and int(main.projectiles_expired) == 0, "Laser bullet hits for7 HP but adds exactly zero knockback, records raw multiplier0 and applied impulse0; no inheritance from prior melee145")
	target._physics_process(0.1)
	check(absf(target.position.x - (main.player.position.x + 180.0)) < 0.001 and target.knockback == 0.0 and is_equal_approx(target.hp, 493.0), "zero-impulse Laser hit leaves enemy at+x180 after0.1s physics tick with zero knockback velocity/decay; only HP reduced")

	# raw1: HolyStaffAmmo51 carries normal baseline145.
	_equip_only({"214_HolyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(160.0, 0.0))
	main.player.attack_cd = 0.0
	var mp_before: int = main.mp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and shot.size() > 0 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 1.0) and int(shot["damage"]) == 51 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and int(main.projectiles_fired) == 2, "raw1 Holy bolt launches with shot multiplier1.0/damage51, MP−1; no impulse before impact, fired2")
	main._tick_player_projectiles(0.8)
	check(is_equal_approx(target.hp, 449.0) and is_equal_approx(target.knockback, 145.0) and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 1.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 145.0) and int(main.projectiles_hit) == 2, "Holy hit removes51 HP and adds raw1×145=145 normal impulse; Enemy returns applied145, main records multiplier1/impulse145")
	var x_before: float = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 14.5) < 0.01 and is_equal_approx(target.knockback, 77.0) and is_equal_approx(target.hp, 449.0), "existing Enemy physics consumes impulse: +14.5px displacement in0.1s, decay145→77 via680/s, no extra HP change")

	# raw2: physical Crazy Cannon III Balls2 on non-boss (290) and boss (110).
	_equip_only({"175_CannonGun": 1, "186_CrazyCannonCharges": 1})
	_freeze_enemy(target, main.player.position + Vector2(250.0, 0.0))
	main.player.attack_cd = 0.0
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 1 and main._count_item("186_CrazyCannonCharges") == 0 and shot.size() > 0 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 2.0) and int(shot["damage"]) == 102 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and int(main.projectiles_fired) == 3, "raw2 Crazy Cannon III Ball keeps charged raw damage102 and writes shot multiplier2.0 before impact; no instant HP/knockback, fired3")
	main._tick_player_projectiles(0.4)
	check(is_equal_approx(target.hp, 398.0) and is_equal_approx(target.knockback, 290.0) and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 2.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 290.0) and int(main.projectiles_hit) == 3, "Cannon physical hit removes102 HP and adds raw2×145=290 impulse to non-boss; telemetry multiplier2/impulse290")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 29.0) < 0.01 and is_equal_approx(target.knockback, 222.0) and is_equal_approx(target.hp, 398.0), "Cannon impulse moves enemy+29px on next0.1s physics update and decays290→222 with HP unchanged")

	# raw3 facing left: BlueStaff IceBall is the largest multiplier, sign follows shot.
	_equip_only({"208_BlueStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(-170.0, 0.0))
	main.player.facing = -1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and shot.size() > 0 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 3.0) and int(shot["damage"]) == 21 and int(shot["facing"]) == -1 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and int(main.projectiles_fired) == 4, "raw3 leftward Ice Ball has shot multiplier3.0/damage21/facing−1 and no pre-impact impulse, fired4")
	main._tick_player_projectiles(1.0)
	check(is_equal_approx(target.hp, 479.0) and is_equal_approx(target.knockback, -435.0) and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 3.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, -435.0) and int(main.projectiles_hit) == 4, "IceBall hit removes21 HP and adds signed raw3×145=−435 impulse for leftward shot; telemetry multiplier3/impulse−435")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - (-43.5)) < 0.01 and is_equal_approx(target.knockback, -367.0) and is_equal_approx(target.hp, 479.0), "leftward Enemy physics displaces−43.5px in0.1s and decays−435→−367, proving signed recovery not absolute push")

	# raw1 magic payload goes through the same impulse path.
	_equip_only({"404_RubyStaff2": 1, "558_ShatterSoulRing5": 1, "694_AngryMask4": 1, "665_MoonStaff": 1, "662_SummerDuckII": 1})
	_freeze_enemy(target, main.player.position + Vector2(180.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	mp_before = main.mp
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and main.last_attack_mp_spent == 6 and main.mp == mp_before - 6 and main.player_magic_damage == 129 and shot.size() > 0 and str(shot["channel"]) == "magic" and int(shot["damage"]) == 129 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 1.0) and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and int(main.projectiles_fired) == 5, "RubyII magic projectile uses raw RubyStaffAmmo knockback1.0 alongside payload129/MP−6; magic channel has no special knockback bypass, target untouched at launch, fired5")
	main._tick_player_projectiles(0.75)
	check(is_equal_approx(target.hp, 371.0) and is_equal_approx(target.knockback, 145.0) and main.last_projectile_resolution == "hit" and str(main.last_projectile_channel) == "magic" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 1.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 145.0) and int(main.projectiles_hit) == 5, "magic RubyII bolt hit removes129 HP and adds raw1×145=145 physical impulse; telemetry channel magic/mult1/impulse145; hit5")
	x_before = target.position.x
	target._physics_process(0.05)
	check(absf((target.position.x - x_before) - 7.25) < 0.01 and is_equal_approx(target.knockback, 111.0) and is_equal_approx(target.hp, 371.0), "magic-shot knockback is real shared Enemy motion: +7.25px in0.05s and decay145→111, HP remains371")

	# A raw0 shot must also reset last-hit telemetry and add nothing to residual velocity.
	_equip_only({"101_LaserGun": 1})
	main.player.attack_cd = 0.0
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and shot.size() > 0 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 0.0) and main.last_projectile_resolution == "flying" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 0.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 0.0) and target.knockback == 111.0 and int(main.projectiles_fired) == 6, "fresh raw0 Laser shot resets last-hit multiplier/impulse to0 while flying and leaves residual magic-knockback111 on target unchanged before arrival; fired6")
	main._tick_player_projectiles(0.4)
	check(is_equal_approx(target.hp, 364.0) and is_equal_approx(target.knockback, 111.0) and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 0.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 0.0) and int(main.projectiles_hit) == 6, "raw0 Laser hit removes7 HP but adds no impulse to residual111; zero multiplier means additive0, not clearing existing knockback; hit6")

	# Same raw2 ammo on boss uses existing smaller base55 → impulse110.
	_equip_only({"175_CannonGun": 1, "186_CrazyCannonCharges": 1})
	_freeze_enemy(target, main.player.position + Vector2(250.0, 0.0))
	target.is_boss = true
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.last_attack_spawned_projectile and target.is_boss and int(main.projectiles_fired) == 7 and is_equal_approx(target.knockback, 0.0) and is_equal_approx(target.hp, 500.0), "boss fixture raw2 Cannon shot launched, fired7; before impact boss still500 HP and zero knockback")
	main._tick_player_projectiles(0.4)
	check(is_equal_approx(target.hp, 398.0) and is_equal_approx(target.knockback, 110.0) and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 2.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 110.0) and int(main.projectiles_hit) == 7, "boss raw2 Cannon hit: damage still102, impulse uses existing boss base55×2=110 rather than145×2; returned/telemetry impulse110")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 11.0) < 0.01 and is_equal_approx(target.knockback, 42.0) and is_equal_approx(target.hp, 398.0), "boss displaced+11px in0.1s with impulse decay110→42; smaller boss impulse proven in actual motion")
	target.is_boss = false

	# Two physical hits before any physics update accumulate their impulses.
	_equip_only({"214_HolyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(160.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.player_projectiles.size() == 2 and int(main.projectiles_fired) == 9 and target.knockback == 0.0 and is_equal_approx(target.hp, 500.0), "two Holy projectiles coexist in flight (fired8→9), target still500 HP/zero impulse before either arrival")
	main._tick_player_projectiles(0.8)
	check(main.player_projectiles.is_empty() and is_equal_approx(target.hp, 398.0) and is_equal_approx(target.knockback, 290.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 145.0) and int(main.projectiles_hit) == 9 and int(main.projectiles_fired) == 9, "both Holy bolts hit for51+51=102 HP and add145+145=290 accumulated impulse; per-hit telemetry reports145, projectiles empty, fired9=hit9")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 29.0) < 0.01 and is_equal_approx(target.knockback, 222.0) and is_equal_approx(target.hp, 398.0), "accumulated290 impulse produces combined+29px displacement in0.1s and decays to222, HP unchanged")

	# Expiry never grants knockback even when ammo multiplier is1.
	_equip_only({"214_HolyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(400.0, 0.0))
	main.player.attack_cd = 0.0
	main.try_player_attack()
	shot = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
	check(main.last_attack_spawned_projectile and shot.size() > 0 and is_equal_approx(float(shot["raw_knockback_multiplier"]), 1.0) and int(main.projectiles_fired) == 10 and target.knockback == 0.0 and is_equal_approx(target.hp, 500.0), "raw1 Holy shot exists with multiplier1.0 but target is far+400; fired10, no impulse without contact")
	main._tick_player_projectiles(1.1)
	check(main.player_projectiles.is_empty() and main.last_projectile_resolution == "expired" and target.knockback == 0.0 and is_equal_approx(target.hp, 500.0) and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 0.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 0.0) and int(main.projectiles_expired) == 1 and int(main.projectiles_hit) == 9, "expired raw1 Holy shot adds no knockback and never sets hit telemetry; final fired10=hit9+expired1, hit telemetry remains0")

	print("\nPROJECTILE KNOCKBACK v0.19 RESULT: %d passed, %d failed" % [passed, failed])
	main.in_game = false
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
