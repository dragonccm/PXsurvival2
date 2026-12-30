extends SceneTree
## v0.24: raw _weaponCrit extraction + attack telemetry. No critical damage invented.
var main: Node
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._on_start_pressed()
	await process_frame
	await process_frame
	main._spawn_timer = 9999.0
	var d: Dictionary = main.weapon_crit_data
	var rows: Dictionary = d.get("weapons", {})
	var hist: Dictionary = d.get("summary", {}).get("histogram", {})
	var bad := 0
	for id in rows:
		if not main.weapon_knockback_data["weapons"].has(id) or str(rows[id]["native_class"]) != "Weapon":
			bad += 1
		if not is_equal_approx(float(rows[id]["raw_weapon_crit"]), main._raw_weapon_crit({"_id": id})):
			bad += 1
	var ok1: bool = rows.size() == 202 and bad == 0 and int(d["schema"]) == 1 and str(d["version"]) == "0.25.0" and str(d["native_field"]["offset"]) == "0x31C" and str(d["native_evidence"]["ItemAsset.get_Crit"]["rva"]) == "0x29EC684" and is_equal_approx(float(hist.get("0.0", -1)), 81.0) and is_equal_approx(float(hist.get("1.0", -1)), 121.0) and int(d["summary"]["eligible"]) == 121 and int(d["summary"]["not_eligible"]) == 81
	print("PASS_CATALOG ", ok1, " rows=", rows.size(), " mismatches=", bad, " histogram=", hist)
	var ok2: bool = str(rows["101_LaserGun"]["attack_route"]) == "linked_ammo_projectile" and str(rows["112_SwordBase"]["attack_route"]) == "immediate_weapon_swing" and is_equal_approx(main._raw_weapon_crit({"_id": "112_SwordBase"}), 1.0) and is_equal_approx(main._raw_weapon_crit({"_id": "108_RedSaber"}), 0.0) and is_equal_approx(main._raw_weapon_crit({"_id": "missing"}), 0.0)
	print("PASS_LOOKUP ", ok2)
	main.inventory = {"112_SwordBase": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var sword_ok: bool = is_equal_approx(main.last_attack_raw_weapon_crit, 1.0) and main.last_attack_damage_channel == "physical"
	main.inventory = {"108_RedSaber": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var saber_ok: bool = main.last_attack_raw_weapon_crit == 0.0
	main.inventory = {"352_HealingStaff": 1}
	main._recalc_stats(true)
	main.hp = 100
	main.mp = 20
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var heal_ok: bool = is_equal_approx(main.last_attack_raw_weapon_crit, 1.0) and main.last_healing_cast_success and main.last_heal_feedback == "+5 HP"
	var ok3: bool = sword_ok and saber_ok and heal_ok
	print("PASS_LIVE_TELEMETRY ", ok3, " sword=", sword_ok, " saber=", saber_ok, " healing=", heal_ok)
	var enemy: Node2D = main._spawn_enemy("slime")
	main._spawn_timer = 9999.0
	enemy.set_process(false)
	enemy.set_physics_process(false)
	enemy.position = main.player.position + Vector2(80.0, 0.0)
	enemy.hp = 500.0
	enemy.max_hp = 500.0
	enemy.speed = 0.0
	enemy.attack_cd = 9999.0
	enemy.knockback = 0.0
	main._set_preset("normal", false)
	main.crit_bridge_chance_percent_per_raw = 100.0
	main.inventory = {"112_SwordBase": 1}
	main._recalc_stats(true)
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var crit_ok: bool = main.last_attack_critical and is_equal_approx(main.last_attack_crit_chance_percent, 100.0) and is_equal_approx(enemy.hp, 494.0) and is_equal_approx(enemy.knockback, 145.0) and main.critical_hits == 1 and main.last_critical_feedback == "CHÍ MẠNG! 6 • ×2.0"
	main.inventory = {"108_RedSaber": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var raw0_ok: bool = not main.last_attack_critical and main.last_attack_crit_chance_percent == 0.0 and main.last_critical_feedback == "" and is_equal_approx(enemy.hp, 475.0) and main.critical_hits == 1
	main.crit_bridge_chance_percent_per_raw = 0.0
	main.inventory = {"112_SwordBase": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var miss_ok: bool = not main.last_attack_critical and main.last_attack_crit_chance_percent == 0.0 and main.last_critical_feedback == "" and is_equal_approx(enemy.hp, 472.0) and main.critical_hits == 1
	var ok4: bool = crit_ok and raw0_ok and miss_ok
	print("PASS_CRIT_BRIDGE ", ok4, " forcedCrit=", crit_ok, " raw0=", raw0_ok, " disabled=", miss_ok)
	main.crit_bridge_chance_percent_per_raw = 1.0
	main.crit_bridge_rng.seed = 12345
	var trials := 10000
	var wins := 0
	for i in range(trials):
		if main._roll_immediate_critical({"_id": "112_SwordBase"}):
			wins += 1
	var raw0_wins := 0
	for i in range(100):
		if main._roll_immediate_critical({"_id": "108_RedSaber"}):
			raw0_wins += 1
	var ok5: bool = wins >= 70 and wins <= 130 and raw0_wins == 0 and is_equal_approx(main.last_attack_crit_chance_percent, 0.0)
	print("PASS_BRIDGE_1PCT_SEEDED ", ok5, " seed=12345 trials=", trials, " wins=", wins, " raw0trials=100 raw0wins=", raw0_wins)
	main.crit_bridge_chance_percent_per_raw = 100.0
	main.inventory = {"112_SwordBase": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.player.facing = 1
	enemy.position = main.player.position + Vector2(2000.0, 0.0)
	main.try_player_attack()
	var ok6: bool = not main.last_attack_critical and main.last_attack_crit_chance_percent == 0.0 and main.last_critical_feedback == "" and main.critical_hits == 1 and is_equal_approx(enemy.hp, 472.0)
	print("PASS_WHIFF_NO_CRIT_ROLL ", ok6, " forcedChanceWouldBe=100 finalChance=", main.last_attack_crit_chance_percent, " critical=", main.last_attack_critical, " hits=", main.critical_hits)
	enemy.position = main.player.position + Vector2(70.0, 0.0)
	enemy.hp = 500.0
	enemy.knockback = 0.0
	var second: Node2D = main._spawn_enemy("slime")
	main._spawn_timer = 9999.0
	second.set_process(false)
	second.set_physics_process(false)
	second.position = main.player.position + Vector2(100.0, 0.0)
	second.hp = 500.0
	second.max_hp = 500.0
	second.speed = 0.0
	second.attack_cd = 9999.0
	second.knockback = 0.0
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var ok7: bool = main.last_attack_critical and main.critical_hits == 2 and int(main.last_swing_knockback_targets) == 2 and is_equal_approx(enemy.hp, 494.0) and is_equal_approx(second.hp, 494.0) and is_equal_approx(enemy.knockback, 145.0) and is_equal_approx(second.knockback, 145.0) and is_equal_approx(main.last_swing_knockback_impulse_total, 290.0)
	print("PASS_SHARED_ROLL_TWO_TARGETS ", ok7, " hits=", main.critical_hits, " targets=", main.last_swing_knockback_targets, " hp=", enemy.hp, "/", second.hp, " kb=", enemy.knockback, "/", second.knockback, " impulseTotal=", main.last_swing_knockback_impulse_total)
	main.crit_bridge_multiplier = 3.0
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var ok8: bool = main.last_attack_critical and main.last_critical_feedback == "CHÍ MẠNG! 9 • ×3.0" and main.critical_hits == 3 and is_equal_approx(enemy.hp, 485.0) and is_equal_approx(second.hp, 485.0)
	print("PASS_CONFIGURABLE_MULTIPLIER ", ok8, " mult=3.0 feedback=", main.last_critical_feedback, " hp=", enemy.hp, "/", second.hp, " hits=", main.critical_hits)
	main.crit_bridge_multiplier = 2.0
	var passed: int = int(ok1) + int(ok2) + int(ok3) + int(ok4) + int(ok5) + int(ok6) + int(ok7) + int(ok8)
	print("WEAPON CRIT v0.31 RESULT: ", passed, " passed, ", 8 - passed, " failed")
	main.queue_free()
	await process_frame
	quit(0 if passed == 8 else 1)
