extends SceneTree
## v0.21: seven raw castMagic Healing Staffs consume raw MP and heal the solo
## player instead of hitting enemies. Potency5*tier is an explicit bridge only.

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

func _arm(weapon_id: String, test_hp: int, test_mp: int) -> void:
	main.inventory = {weapon_id: 1}
	main._recalc_stats(true)
	main.hp = test_hp
	main.mp = test_mp
	main._update_resource_ui()
	main._update_hud()
	main.player.attack_cd = 0.0
	main.player.facing = 1

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var data: Dictionary = main.healing_staffs_data
	var rows: Dictionary = data.get("weapons", {})
	var expected_order := [["352_HealingStaff", 10008, 1, 5, 1], ["354_HealingStaff2", 10009, 2, 10, 2], ["355_HealingStaff3", 10010, 2, 15, 3], ["366_HealingStaff4", 10011, 3, 20, 4], ["554_HealingStaff5", 10012, 3, 25, 5], ["688_HealingStaff6", 10013, 4, 30, 6], ["693_HealingStaff6CNY", 10013, 3, 30, 6]]
	print("[v0.21 raw castMagic Healing Staff catalog]")
	var catalog_ok: bool = rows.size() == 7 and int(data.get("schema", 0)) == 1 and str(data.get("version", "")) == "0.21.0"
	for entry in expected_order:
		var id: String = entry[0]
		if not rows.has(id):
			catalog_ok = false
			continue
		var row: Dictionary = rows[id]
		if int(row["cast_magic_raw"]) != int(entry[1]) or int(row["raw_mp_use"]) != int(entry[2]) or int(row["bridge_heal_amount"]) != int(entry[3]) or int(row["tier_from_cast_enum"]) != int(entry[4]):
			catalog_ok = false
		if int(row["raw_extra_magic_atk"]) != -5 or int(row["raw_ammo_damage"]) != 5 or str(row["raw_ammo"]) != "353_HealingBullet" or not is_equal_approx(float(row["raw_weapon_speed"]), 3.0) or main._healing_staff_profile({"_id": id}).is_empty():
			catalog_ok = false
	check(catalog_ok, "exact seven IDs: castMagic10008/9/10/11/12/13/13; raw MP1/2/2/3/3/4/3; tier1/2/3/4/5/6/6; provisional5×tier potency5/10/15/20/25/30/30; extra−5,HealingBullet raw damage5,speed3")
	check(data.get("bridge", {}).has("native_magnitude_recovered") and data["bridge"]["native_magnitude_recovered"] == false and str(data.get("bridge", {}).get("potency", "")).contains("extraMagicAtk") and int(data.get("summary", {}).get("healing_weapons", 0)) == 7 and rows.values().all(func(r): return str(r["description"]).contains("heals everyone within radius")), "catalog explicitly marks potency provisional (abs extraMagicAtk5×enum tier), not recovered native magnitude; original description says consumes MP and heals everyone within radius")
	var non_healers_ok := true
	for id in ["83_Plunger", "214_HolyStaff", "215_HolyStaffAmmo", "101_LaserGun", "448_IronFist2"]:
		if not main._healing_staff_profile({"_id": id}).is_empty():
			non_healers_ok = false
	check(non_healers_ok, "Plunger, Holy Staff, ammo row, Laser and IronFistII resolve no healing profile; branch is seven raw castMagic staff IDs only")

	print("[v0.21 real solo casts: all seven variants]")
	main._on_start_pressed()
	await process_frame
	await process_frame
	main._spawn_timer = 9999.0
	var enemy: Node2D = main._spawn_enemy("slime")
	await process_frame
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
	check(main.healing_cast_count == 0 and main.healing_restored_total == 0 and not main.last_healing_cast_success and is_equal_approx(enemy.knockback, 0.0), "fresh counts0/0 and idle cast telemetry false; grounded slime in melee/heal radius marked for no-damage/no-knockback observation")
	var each_ok := true
	var sum_potency := 0
	for entry in expected_order:
		var id: String = entry[0]
		_arm(id, 100, 20)
		main.try_player_attack()
		var row: Dictionary = rows[id]
		sum_potency += int(entry[3])
		var expected_hp := mini(main.max_hp, 100 + int(entry[3]))
		var expected_restored := expected_hp - 100
		var good: bool = is_equal_approx(enemy.hp, 500.0) and enemy.knockback == 0.0 and not main.last_attack_spawned_projectile and main.last_attack_dry_fire == false and main.last_attack_damage_channel == "healing" and main.last_attack_mp_spent == int(entry[2]) and main.mp == 20 - int(entry[2]) and main.hp == expected_hp and main.last_healing_cast_id == id and main.last_healing_cast_tier == int(entry[4]) and main.last_healing_cast_potency == int(entry[3]) and main.last_healing_cast_restored == expected_restored and main.last_healing_cast_success and main.last_heal_feedback == "+%d HP" % expected_restored and str(row["name"]) != ""
		if not good:
			each_ok = false
			print("    cast mismatch ", id, " hp=", main.hp, " mp=", main.mp, " spent=", main.last_attack_mp_spent, " enemyHP=", enemy.hp, " kb=", enemy.knockback, " restored=", main.last_healing_cast_restored, " success=", main.last_healing_cast_success)
	check(each_ok, "all seven real try_player_attack casts: HP100→105/110/115/120/120/120/120 (capped), raw MP20→19/18/18/17/17/16/17, actual restored5/10/15/20/20/20/20, channel healing, correct id/tier/potency/success; enemy80px remains500 HP/kb0, no projectile/ammo spent/dry")
	check(main.healing_cast_count == 7 and main.healing_restored_total == 110 and sum_potency == 135 and int(main.projectiles_fired) == 0 and int(main.projectiles_hit) == 0 and int(main.projectiles_expired) == 0 and main.player_projectiles.is_empty(), "cumulative successful casts7, actual restored110 of nominal135 because three casts cap at max120; projectiles counters/hits remain0/0/0 and active list empty")

	print("[v0.21 caps, MP gating and non-healing regression]")
	_arm("352_HealingStaff", main.max_hp, 20)
	main.try_player_attack()
	check(main.max_hp == 120 and main.hp == 120 and main.mp == 19 and main.last_attack_mp_spent == 1 and main.last_healing_cast_success and main.last_healing_cast_potency == 5 and main.last_healing_cast_restored == 0 and main.last_heal_feedback == "ĐẦY HP" and main.healing_cast_count == 8 and main.healing_restored_total == 110, "full-HP cast still consumes raw MP1→19 and succeeds with potency5/restored0/count8 and explicit ĐẦY HP feedback (not +0); no waste-heal added to restored total")
	_arm("688_HealingStaff6", 100, 20)
	main.try_player_attack()
	check(main.hp == 120 and main.mp == 16 and main.last_healing_cast_potency == 30 and main.last_healing_cast_restored == 20 and main.last_heal_feedback == "+20 HP" and main.healing_cast_count == 9 and main.healing_restored_total == 130, "Healing Staff VI from HP100: potency30 but actual restored only20 to cap120, MP20→16 (−4), count9/total130; feedback uses actual +20 HP not nominal +30")
	_arm("688_HealingStaff6", 100, 3)
	main.try_player_attack()
	check(main.hp == 100 and main.mp == 3 and main.last_attack_mp_spent == 0 and not main.last_healing_cast_success and main.last_healing_cast_restored == 0 and main.last_heal_feedback == "THIẾU MP" and main.last_healing_cast_id == "688_HealingStaff6" and main.last_healing_cast_potency == 30 and main.healing_cast_count == 9 and main.healing_restored_total == 130 and is_equal_approx(enemy.hp, 500.0) and enemy.knockback == 0.0, "MP3 < raw cost4: no MP deducted, hp100 unchanged, success false/restored0/explicit THIẾU MP feedback, counters stay9/130; telemetry names attempted staff/potency30; enemy still untouched")
	_arm("688_HealingStaff6", 100, 4)
	main.try_player_attack()
	check(main.hp == 120 and main.mp == 0 and main.last_attack_mp_spent == 4 and main.last_healing_cast_success and main.last_healing_cast_restored == 20 and main.last_heal_feedback == "+20 HP" and main.healing_cast_count == 10 and main.healing_restored_total == 150, "exact MP4 pays full cost→0 and heals HP100→120 (restored20,+20 HP feedback); successful count10/total150")
	_arm("693_HealingStaff6CNY", 105, 20)
	main.try_player_attack()
	check(main.hp == 120 and main.mp == 17 and main.last_attack_mp_spent == 3 and main.last_healing_cast_tier == 6 and main.last_healing_cast_potency == 30 and main.last_healing_cast_restored == 15 and main.last_heal_feedback == "+15 HP" and main.healing_cast_count == 11 and main.healing_restored_total == 165, "CNY variant castMagic10013 tier6 potency30 costs raw3 not4: HP105→120 restores15 (+15 HP feedback), MP20→17, count11/total165")
	_arm("83_Plunger", 100, 20)
	enemy.hp = 500.0
	enemy.knockback = 0.0
	enemy.position = main.player.position + Vector2(80.0, 0.0)
	main.try_player_attack()
	check(main.hp == 100 and main.mp == 20 and main.last_healing_cast_id == "" and not main.last_healing_cast_success and main.last_healing_cast_potency == 0 and main.last_healing_cast_restored == 0 and main.last_heal_feedback == "" and main.healing_cast_count == 11 and main.healing_restored_total == 165 and is_equal_approx(enemy.hp, 496.0) and is_equal_approx(enemy.knockback, 290.0) and main.last_attack_damage_channel == "physical" and is_equal_approx(main.last_swing_knockback_multiplier, 2.0), "non-healer Plunger resets heal telemetry+feedback and still deals4 HP/adds raw2 impulse290; player HP100/MP20 unchanged; cumulative counts stay11/165")
	print("\nHEALING STAFFS v0.21 RESULT: %d passed, %d failed" % [passed, failed])
	main.in_game = false
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
