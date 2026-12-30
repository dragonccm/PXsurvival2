extends SceneTree
## v0.20: all202 raw native Weapon assets have knockbackMultiplier evidence.
## The171 not linked to modeled ammo pass their own raw multiplier on immediate
## swings. Raw0..2.5 changes real Enemy knockback/motion; projectile weapons
## retain linked-ammo v0.19 behavior.

var passed := 0
var failed := 0
var main: Node
var enemy_target: Node2D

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

func _ready_swing(weapon_id: String, at_offset: float, baseline_facing: int = 1) -> void:
	_equip_only({weapon_id: 1})
	_freeze_enemy(enemy_target, main.player.position + Vector2(at_offset, 0.0))
	main.player.facing = baseline_facing
	main.player.attack_cd = 0.0

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var data: Dictionary = main.weapon_knockback_data
	var rows: Dictionary = data.get("weapons", {})

	print("[v0.20 raw Weapon.knockbackMultiplier catalog, all202]")
	var summary: Dictionary = data.get("summary", {})
	check(int(data.get("schema", 0)) == 1 and str(data.get("version", "")) == "0.20.0" and data.get("native_field", {}).get("name", "") == "ItemAsset.knockbackMultiplier" and str(data.get("native_field", {}).get("offset", "")) == "0x318" and rows.size() == 202 and int(summary.get("raw_type0_weapons", 0)) == 202 and int(summary.get("runtime_kind_weapon", 0)) == 202 and int(summary.get("native_class_weapon", 0)) == 202, "catalog schema/version/native field+0x318;202 raw type0 assets match202 runtime kind weapon/native_class Weapon")
	var hist := {}
	var values_ok: bool = true
	var allowed := [0.0, 1.0, 1.5, 2.0, 2.5]
	for weapon_id in rows:
		var row: Dictionary = rows[weapon_id]
		var raw_value := float(row["raw_knockback_multiplier"])
		if not allowed.has(raw_value) or int(row["raw_type"]) != 0 or str(row["runtime_kind"]) != "weapon" or str(row["native_class"]) != "Weapon":
			values_ok = false
		hist[raw_value] = int(hist.get(raw_value, 0)) + 1
		var helper_value: float = main._weapon_knockback_multiplier({"_id": weapon_id})
		if not is_equal_approx(helper_value, raw_value):
			values_ok = false
	check(values_ok and rows.size() == 202 and is_equal_approx(main._weapon_knockback_multiplier({"_id": "missing_weapon"}), 0.0) and is_equal_approx(main._weapon_knockback_multiplier({}), 0.0), "all202 helper lookups return their catalog raw value; missing/empty weapon resolves0 without fallback invention")
	check(int(hist.get(0.0, 0)) == 73 and int(hist.get(1.0, 0)) == 111 and int(hist.get(1.5, 0)) == 9 and int(hist.get(2.0, 0)) == 7 and int(hist.get(2.5, 0)) == 2, "raw histogram all202:0×73,1×111,1.5×9,2×7,2.5×2; only these five float values")
	var all_profiles: Array = []
	var immediate_rows_ok: bool = true
	var linked_count := 0
	for catalog in [main.projectiles_data, main.staff_projectiles_data]:
		for weapon_id in catalog["modeled"]:
			all_profiles.append(weapon_id)
			if rows.has(weapon_id):
				var linked_row: Dictionary = rows[weapon_id]
				if str(linked_row["attack_route"]) != "linked_ammo_projectile" or float(linked_row["raw_knockback_multiplier"]) != 0.0:
					immediate_rows_ok = false
				linked_count += 1
			else:
				immediate_rows_ok = false
	check(all_profiles.size() == 31 and linked_count == 31 and immediate_rows_ok and int(summary.get("linked_ammo_projectile", 0)) == 31, "31 modeled projectile launchers are present, tagged linked_ammo_projectile and own raw weapon multiplier0; they keep v0.19 ammo source")
	var immediate_hist := {}
	var immediate_ids := 0
	var immediate_magic_positive: Array = []
	for weapon_id in rows:
		var row: Dictionary = rows[weapon_id]
		if str(row["attack_route"]) == "immediate_weapon_swing":
			immediate_ids += 1
			var raw_value := float(row["raw_knockback_multiplier"])
			immediate_hist[raw_value] = int(immediate_hist.get(raw_value, 0)) + 1
			if int(row["raw_extra_magic_atk"]) > 0:
				immediate_magic_positive.append(weapon_id)
	immediate_magic_positive.sort()
	check(immediate_ids == 171 and int(summary.get("immediate_weapon_swing", 0)) == 171 and int(immediate_hist.get(0.0, 0)) == 42 and int(immediate_hist.get(1.0, 0)) == 111 and int(immediate_hist.get(1.5, 0)) == 9 and int(immediate_hist.get(2.0, 0)) == 7 and int(immediate_hist.get(2.5, 0)) == 2 and int(summary.get("immediate_nonzero_weapons", 0)) == 129 and int(summary.get("immediate_zero_weapons", 0)) == 42, "immediate route covers171 assets:129 have positive raw knockback (111×1,9×1.5,7×2,2×2.5),42 are exactly0")
	var expected_special := {"83_Plunger": 2.0, "81_Excalibur": 2.0, "120_Plunger2": 2.0, "344_HallowStaff": 2.0, "84_KingsMace": 2.0, "85_KnightsMantle": 2.0, "87_WoodKing": 2.0, "576_MoonEclipse": 1.5, "588_RedSword": 1.5, "596_EmperSword": 1.5, "599_ChocoSword": 1.5, "685_CnyCracker": 2.5, "685_CnyCracker2": 2.5, "108_RedSaber": 0.0, "286_LongSword": 0.0, "Sword": 0.0, "112_SwordBase": 1.0, "252_VolSword": 1.0, "444_IronFist": 1.0}
	var special_ok := true
	for weapon_id in expected_special:
		if not rows.has(weapon_id) or not is_equal_approx(float(rows[weapon_id]["raw_knockback_multiplier"]), float(expected_special[weapon_id])):
			special_ok = false
	check(special_ok, "specific assets confirmed: starter Plunger, Excalibur, Drain Buster, Hallow Staff, King's Mace, Knight's Mantle and Wood King2.0; MoonEclipse/RedSword/EmperSword/ChocoSword1.5; two CnyCrackers2.5; RedSaber/LongSword/Sword0; SwordBase/VolSword/IronFist1")
	var expected_ids := ["448_IronFist2", "449_IronFist3", "450_IronFist4", "653_IronFist5"]
	check(immediate_magic_positive == expected_ids and immediate_magic_positive.size() == 4 and int(rows["448_IronFist2"]["raw_extra_magic_atk"]) == 42 and int(rows["449_IronFist3"]["raw_extra_magic_atk"]) == 98 and int(rows["450_IronFist4"]["raw_extra_magic_atk"]) == 192 and int(rows["653_IronFist5"]["raw_extra_magic_atk"]) == 223 and immediate_magic_positive.all(func(id): return is_equal_approx(float(rows[id]["raw_knockback_multiplier"]), 1.0)), "four positive-magic immediate Iron Fists retain raw42/98/192/223 extras and each raw knockback1.0; original IronFist extra0 is not in positive-magic set")

	print("[v0.20 live immediate Weapon swings, raw0..2.5]")
	main._on_start_pressed()
	await process_frame
	await process_frame
	main._spawn_timer = 9999.0
	var target: Node2D = main._spawn_enemy("slime")
	await process_frame
	main._spawn_timer = 9999.0
	enemy_target = target
	check(target != null and is_instance_valid(target) and str(target.enemy_key) == "slime" and not bool(target.flying) and main.weapon_knockback_data.get("weapons", {}).size() == 202, "real solo started; deterministic grounded slime target and202-row weapon knockback catalog loaded by main")
	for candidate in main.enemies:
		if is_instance_valid(candidate):
			candidate.set_process(false)
			candidate.set_physics_process(false)
			if candidate != target:
				candidate.position = Vector2(-2000.0, -2000.0)
	main._set_preset("normal", false)
	var counters_start_ok: bool = int(main.projectiles_fired) == 0 and int(main.projectiles_hit) == 0 and int(main.projectiles_expired) == 0 and main.player_projectiles.is_empty() and main.last_swing_knockback_multiplier == 0.0 and main.last_swing_knockback_impulse_total == 0.0 and int(main.last_swing_knockback_targets) == 0
	check(counters_start_ok, "fresh immediate-attack telemetry multiplier/total/targets all0; no projectile counters/active shots from start")

	# Direct two-argument Enemy API still defaults to scale1 for legacy callers.
	_freeze_enemy(target, main.player.position + Vector2(90.0, 0.0))
	var direct_impulse := float(target.take_damage(1.0, 1))
	check(is_equal_approx(direct_impulse, 145.0) and is_equal_approx(target.knockback, 145.0) and is_equal_approx(target.hp, 499.0), "direct legacy Enemy.take_damage(amount,dir) still returns/adds default base145; optional third parameter defaults1")

	# raw2.0 facing left: starter Plunger damage4, signed impulse−290.
	_ready_swing("83_Plunger", -80.0, -1)
	main.try_player_attack()
	check(not main.last_attack_spawned_projectile and main.player_projectiles.is_empty() and is_equal_approx(target.hp, 496.0) and is_equal_approx(target.knockback, -290.0) and is_equal_approx(main.last_swing_knockback_multiplier, 2.0) and is_equal_approx(main.last_swing_knockback_impulse_total, -290.0) and int(main.last_swing_knockback_targets) == 1 and int(main.projectiles_fired) == 0, "Plunger raw2 leftward J-logic: immediate damage4 HP500→496, signed raw2×145=−290 impulse; telemetry mult2,total−290,targets1, fired still0")
	var x_before: float = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - (-29.0)) < 0.01 and is_equal_approx(target.knockback, -222.0) and is_equal_approx(target.hp, 496.0), "Plunger raw2 leftward impulse moves enemy−29px in0.1s physics, decays−290→−222; damage not applied twice")

	# raw0 RedSaber: damage still19, exactly zero push.
	_ready_swing("108_RedSaber", 80.0, 1)
	main.try_player_attack()
	check(is_equal_approx(target.hp, 481.0) and target.knockback == 0.0 and main.last_swing_knockback_multiplier == 0.0 and main.last_swing_knockback_impulse_total == 0.0 and int(main.last_swing_knockback_targets) == 1 and not main.last_attack_spawned_projectile, "RedSaber raw0 immediate swing still deals19 HP (500→481) but adds exactly0 impulse; telemetry mult/total0, one target reached, no projectile")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf(target.position.x - x_before) < 0.001 and target.knockback == 0.0 and is_equal_approx(target.hp, 481.0), "raw0 immediate target stays at+80 relative after0.1s physics; previous melee-style base145 no longer leaks into zero-multiplier weapons")

	# raw1 Sword Cast: previous base145 is now explicitly raw-backed.
	_ready_swing("112_SwordBase", 80.0, 1)
	main.try_player_attack()
	check(is_equal_approx(target.hp, 497.0) and is_equal_approx(target.knockback, 145.0) and is_equal_approx(main.last_swing_knockback_multiplier, 1.0) and is_equal_approx(main.last_swing_knockback_impulse_total, 145.0) and int(main.last_swing_knockback_targets) == 1 and main.last_attack_damage_channel == "physical", "Sword Cast raw1 physical immediate damage3 HP500→497 adds145; telemetry mult1,total145,targets1")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 14.5) < 0.01 and is_equal_approx(target.knockback, 77.0) and is_equal_approx(target.hp, 497.0), "raw1 Sword impulse moves enemy+14.5px in0.1s and decays145→77; HP remains497")

	# raw0 adds nothing to residual velocity and leaves it intact.
	_equip_only({"108_RedSaber": 1})
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(is_equal_approx(target.hp, 478.0) and is_equal_approx(target.knockback, 77.0) and main.last_swing_knockback_multiplier == 0.0 and main.last_swing_knockback_impulse_total == 0.0 and int(main.last_swing_knockback_targets) == 1, "second raw0 RedSaber hit on target still sliding with kb77 removes19 HP497→478 but adds0 and keeps residual77; zero is additive nothing, not a velocity reset")

	# raw1.5 Moon Eclipse: fractional multiplier produces real217.5 impulse.
	_ready_swing("576_MoonEclipse", 80.0, 1)
	main.try_player_attack()
	check(is_equal_approx(target.hp, 385.0) and is_equal_approx(target.knockback, 217.5) and is_equal_approx(main.last_swing_knockback_multiplier, 1.5) and is_equal_approx(main.last_swing_knockback_impulse_total, 217.5) and int(main.last_swing_knockback_targets) == 1, "Moon Eclipse raw1.5 immediate damage115 HP500→385 adds145×1.5=217.5; telemetry mult1.5,total217.5,targets1")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 21.75) < 0.01 and is_equal_approx(target.knockback, 149.5) and is_equal_approx(target.hp, 385.0), "raw1.5 fractional impulse survives into Enemy physics: +21.75px in0.1s and217.5→149.5; HP385 unchanged")

	# raw2.5 Cny Cracker: largest raw value144 damage362.5 impulse.
	_ready_swing("685_CnyCracker", 80.0, 1)
	main.try_player_attack()
	check(is_equal_approx(target.hp, 356.0) and is_equal_approx(target.knockback, 362.5) and is_equal_approx(main.last_swing_knockback_multiplier, 2.5) and is_equal_approx(main.last_swing_knockback_impulse_total, 362.5) and int(main.last_swing_knockback_targets) == 1, "Cny Cracker raw2.5 immediate damage144 HP500→356 adds145×2.5=362.5; telemetry mult2.5,total362.5,targets1")
	x_before = target.position.x
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 36.25) < 0.01 and is_equal_approx(target.knockback, 294.5) and is_equal_approx(target.hp, 356.0), "raw2.5 maximum impulse moves enemy+36.25px in0.1s, decays362.5→294.5; HP356 preserved")

	# Immediate positive-magic Iron Fist keeps v0.16 payload and now raw1 scale.
	_ready_swing("448_IronFist2", 80.0, 1)
	var mp_before: int = main.mp
	main.try_player_attack()
	check(main.player_magic_damage == 42 and main.last_attack_damage_channel == "magic" and main.last_attack_mp_spent == 2 and main.mp == mp_before - 2 and is_equal_approx(target.hp, 458.0) and is_equal_approx(target.knockback, 145.0) and is_equal_approx(main.last_swing_knockback_multiplier, 1.0) and is_equal_approx(main.last_swing_knockback_impulse_total, 145.0) and int(main.last_swing_knockback_targets) == 1 and int(main.projectiles_fired) == 0, "Iron Fist II remains immediate magic: Công phép42, MP−2, HP500→458 plus raw weapon1.0 impulse145; telemetry mult1,total145,targets1, still zero projectiles fired")
	x_before = target.position.x
	var hp_before_physics: float = target.hp
	target._physics_process(0.1)
	check(absf((target.position.x - x_before) - 14.5) < 0.01 and is_equal_approx(target.knockback, 77.0) and is_equal_approx(target.hp, hp_before_physics), "Iron Fist II magic hit uses same real Enemy impulse motion+14.5px/decay145→77 in0.1s with no additional HP loss")

	# One swing with raw2 reaches two targets: each gets damage4+290, telemetry totals580.
	var second: Node2D = main._spawn_enemy("slime")
	await process_frame
	main._spawn_timer = 9999.0
	_equip_only({"83_Plunger": 1})
	_freeze_enemy(target, main.player.position + Vector2(70.0, 0.0))
	_freeze_enemy(second, main.player.position + Vector2(109.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(second != null and is_instance_valid(second) and is_equal_approx(target.hp, 496.0) and is_equal_approx(second.hp, 496.0) and is_equal_approx(target.knockback, 290.0) and is_equal_approx(second.knockback, 290.0) and is_equal_approx(main.last_swing_knockback_multiplier, 2.0) and is_equal_approx(main.last_swing_knockback_impulse_total, 580.0) and int(main.last_swing_knockback_targets) == 2 and int(main.projectiles_fired) == 0, "one raw2 Plunger swing hits two slime targets in arc: each500→496 HP and receives290 impulse; telemetry reports mult2,total580,targets2, shared raw multiplier one roll; no projectile fired")

	# Starting a projectile clears immediate-swing telemetry but does not apply raw weapon0/impulse to target.
	_equip_only({"390_CandyStaff": 1})
	_freeze_enemy(target, main.player.position + Vector2(160.0, 0.0))
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.last_attack_spawned_projectile and main.player_projectiles.size() == 1 and int(main.projectiles_fired) == 1 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and main.last_swing_knockback_multiplier == 0.0 and main.last_swing_knockback_impulse_total == 0.0 and int(main.last_swing_knockback_targets) == 0, "Candy Staff projectile start: active shot count1/fired1, no immediate target damage or knockback; immediate-swing telemetry resets to0/0/0 instead of retaining prior Plunger totals")

	print("\nWEAPON KNOCKBACK v0.20 RESULT: %d passed, %d failed" % [passed, failed])
	main.in_game = false
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
