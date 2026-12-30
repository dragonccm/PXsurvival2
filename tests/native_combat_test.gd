extends SceneTree
## v0.5.0 regression for ARM64-derived cadence and original weapon damage bounds.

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

func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var items: Dictionary = main.items_data
	print("[v0.5 native weapon cadence — FLBIOBNHJMA]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261230
	for id in ["83_Plunger", "46_Gradius", "108_RedSaber", "663_LavamoonBlade2", "269_Bazooka_T2"]:
		var weapon: Dictionary = items[id]
		var speed := float(weapon["weapon_speed"])
		var low := 0.010099999606609344 if absf(speed - 0.5) < 0.000001 else 0.00009999999747378752
		var seen_low := false
		var all_inside := true
		var samples_min := INF
		var samples_max := -INF
		var total := 0.0
		for i in range(1200):
			var d: float = main.weapon_attack_delay(weapon, rng)
			total += d
			samples_min = minf(samples_min, d)
			samples_max = maxf(samples_max, d)
			if d < speed + low - 0.0000001 or d > speed + 0.05000000074505806 + 0.0000001:
				all_inside = false
			if d < speed + 0.01005:
				seen_low = true
		if absf(speed - 0.5) < 0.000001:
			check(all_inside and not seen_low, "%s speed 0.50 always adds [0.0101, 0.05], never enters the generic low tail" % id)
		else:
			check(all_inside and seen_low, "%s adds [0.0001, 0.05]; sampled %.3f–%.3f, mean %.3f" % [id, samples_min, samples_max, total / 1200.0])
	check(is_equal_approx(main.weapon_attack_delay({}, rng), 0.5312299728393555), "missing weapon uses native fallback 0.5312299728393555")
	var fixed_rng := RandomNumberGenerator.new()
	fixed_rng.seed = 7
	var a_delay: float = main.weapon_attack_delay(items["83_Plunger"], fixed_rng)
	fixed_rng.seed = 7
	var b_delay: float = main.weapon_attack_delay(items["83_Plunger"], fixed_rng)
	check(a_delay == b_delay and a_delay >= 0.4001000059 and a_delay <= 0.45000002, "injected RNG makes cadence reproducible and Plunger delay stays in native interval")
	print("[v0.5 active attack integration]")
	main._on_start_pressed()
	await process_frame
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var first_cd: float = main.player.attack_cd
	check(first_cd >= 0.4001000059 and first_cd <= 0.45000002, "starter Plunger swing uses native-derived delay, not old fixed 0.43: %.6fs" % first_cd)
	main.try_player_attack()
	check(main.player.attack_cd == first_cd, "active cooldown remains unchanged while a second attack is blocked")
	check(main.player.attack_anim > 0.0 and main.player.weapon_sprite.visible, "swing animation still starts with the recovered cadence")
	print("[original min/max weapon roll; solo modifiers still layered]")
	var plunger: Dictionary = items["83_Plunger"]
	var fixed_damage := true
	for i in range(80):
		if main._roll_weapon_damage(plunger) != 5:
			fixed_damage = false
	check(fixed_damage, "Plunger 4..4 under easy x1.25 always deals 5; old +-8% synthetic spread removed")
	check(main._roll_weapon_damage(items["46_Gradius"]) == 6, "Gradius 5..5 under easy x1.25 rounds to 6, matching displayed minimum")
	main._set_preset("normal", false)
	var lava: Dictionary = items["663_LavamoonBlade2"]
	var lo := 999
	var hi := -1
	for i in range(1500):
		var rolled: int = main._roll_weapon_damage(lava)
		lo = mini(lo, rolled)
		hi = maxi(hi, rolled)
	check(lo == 125 and hi == 151, "LavamoonBlade2 samples original bounds 125..151 in normal mode (observed %d..%d)" % [lo, hi])
	main._set_preset("easy", false)
	lo = 999
	hi = -1
	for i in range(1500):
		var rolled_easy: int = main._roll_weapon_damage(lava)
		lo = mini(lo, rolled_easy)
		hi = maxi(hi, rolled_easy)
	check(lo >= 156 and hi <= 189 and hi - lo >= 25, "easy x1.25 scales both original bounds: round(125*1.25)=156 .. round(151*1.25)=189 (observed %d..%d)" % [lo, hi])
	check(is_equal_approx(float(lava["crit"]), 1.0) and is_equal_approx(float(items["83_Plunger"]["crit"]), 0.0), "native _weaponCrit values remain available (Lavamoon 1.0, Plunger 0.0); crit application not yet wired")
	main._add_item("663_LavamoonBlade2", 1)
	main._recalc_stats(false)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.equipped["weapon"]["_id"] == "663_LavamoonBlade2" and main.player.attack_cd >= 0.51009999 and main.player.attack_cd <= 0.55000002, "equipping Lavamoon switches live gate to speed 0.5 + [0.0101,0.05] = [0.5101,0.55]")
	print("\nNATIVE COMBAT RESULT: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
