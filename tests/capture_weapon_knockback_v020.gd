extends SceneTree
## GUI evidence v0.20: real J starter Plunger immediate swing carries raw weapon
## knockbackMultiplier2.0. Damage4 still immediate; impulse290 moves a grounded
## slime +29px in first0.1s physics update and +51.2px after the second.

var main: Node

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _tap(key: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)

func _hud() -> String:
	return main.stats_label.text.replace("\n", " | ")

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	main._on_start_pressed()
	await _frames(3)
	main._spawn_timer = 9999.0
	var target: Node2D = main._spawn_enemy("slime")
	await _frames(2)
	main._spawn_timer = 9999.0
	if target == null or not is_instance_valid(target):
		print("NO_TARGET")
		quit(1)
		return
	for e in main.enemies:
		if is_instance_valid(e):
			e.set_process(false)
			e.set_physics_process(false)
			if e != target:
				e.position = Vector2(-2000.0, -2000.0)
	main._set_preset("normal", false)
	main.inventory = {"83_Plunger": 1}
	main._recalc_stats(true)
	main._update_hud()
	target.position = main.player.position + Vector2(110.0, 0.0)
	target.hp = 500.0
	target.max_hp = 500.0
	target.is_boss = false
	target.speed = 0.0
	target.attack_cd = 9999.0
	target.knockback = 0.0
	target.hit_flash = 0.0
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.mp = main.max_mp
	var mp_before: int = main.mp
	var raw_kb: float = main._weapon_knockback_multiplier(main.equipped["weapon"])
	print("BEFORE weapon=", main.equipped["weapon"]["_id"], " preset=", main.preset_id, " channel=", main.damage_channel, " damage=", main.player_damage, " projectileDamage=", main.player_projectile_damage, " targetHP=", target.hp, " targetX=", target.position.x - main.player.position.x, " rawWeaponKnockback=", raw_kb, " knockback=", target.knockback, " mp=", mp_before, "/", main.max_mp)
	print("BEFORE_HUD ", _hud())
	main.set_process(false)
	await _tap(KEY_J)
	await _frames(1)
	var hit_ok: bool = not main.last_attack_spawned_projectile and main.player_projectiles.is_empty() and is_equal_approx(target.hp, 496.0) and is_equal_approx(target.knockback, 290.0) and is_equal_approx(main.last_swing_knockback_multiplier, 2.0) and is_equal_approx(main.last_swing_knockback_impulse_total, 290.0) and int(main.last_swing_knockback_targets) == 1 and int(main.projectiles_fired) == 0 and main.last_attack_dry_fire == false and main.last_attack_mp_spent == 0
	print("AFTER_REAL_J spawnedProjectile=", main.last_attack_spawned_projectile, " activeShots=", main.player_projectiles.size(), " fired=", main.projectiles_fired, " targetHP=", target.hp, " damage=", 500.0 - target.hp, " channel=", main.last_attack_damage_channel, " mpSpent=", main.last_attack_mp_spent, " mp=", main.mp, "/", main.max_mp, " swingMultiplier=", main.last_swing_knockback_multiplier, " swingImpulseTotal=", main.last_swing_knockback_impulse_total, " targets=", main.last_swing_knockback_targets, " targetKnockback=", target.knockback, " targetX=", target.position.x - main.player.position.x)
	var x_before: float = target.position.x
	target._physics_process(0.1)
	var x_after: float = target.position.x
	print("AFTER_0.1S_PHYSICS targetHP=", target.hp, " xDelta=", x_after - x_before, " targetX=", target.position.x - main.player.position.x, " targetKnockback=", target.knockback, " hitFlash=", target.hit_flash)
	var first_tick_ok: bool = absf((x_after - x_before) - 29.0) < 0.01 and is_equal_approx(target.knockback, 222.0) and is_equal_approx(target.hp, 496.0)
	# Second physics interval also lets the0.14s hit-flash modulate return to
	# normal colour, so the still clearly shows the displaced original slime.
	target._physics_process(0.1)
	print("AFTER_0.2S_PHYSICS targetHP=", target.hp, " totalXDelta=", target.position.x - x_before, " targetX=", target.position.x - main.player.position.x, " targetKnockback=", target.knockback, " hitFlash=", target.hit_flash)
	var motion_ok: bool = first_tick_ok and absf((target.position.x - x_before) - 51.2) < 0.01 and is_equal_approx(target.knockback, 154.0) and target.hit_flash == 0.0 and is_equal_approx(target.hp, 496.0) and (target.position.x - main.player.position.x) > 116.0
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/31_v020_raw_weapon_knockback_plunger.png"))
	print("SHOT 31_v020_raw_weapon_knockback_plunger.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var hud: String = main.stats_label.text
	var ok: bool = hit_ok and motion_ok and str(main.equipped["weapon"]["_id"]) == "83_Plunger" and main.damage_channel == "physical" and int(main.player_damage) == 4 and is_equal_approx(raw_kb, 2.0) and main.mp == 20 and main.mp_label.text == "20 / 20" and int(main.projectiles_fired) == 0 and int(main.projectiles_hit) == 0 and int(main.projectiles_expired) == 0 and hud.contains("Công 4") and hud.contains("Vũ khí: Plunger") and err == OK
	print("CAPTURE_OK ", ok)
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
