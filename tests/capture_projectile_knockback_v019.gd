extends SceneTree
## GUI evidence v0.19: real J Ice Ball hit carries raw IceBall knockbackMultiplier3.
## It adds435 impulse to normal Enemy, then existing physics moves target43.5px
## in0.1s and decays impulse to367. Screenshot captures post-impact displacement.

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
	if main.enemies.is_empty():
		main._spawn_enemy("")
		await _frames(2)
	var target: Node2D = null
	for candidate in main.enemies:
		if is_instance_valid(candidate) and not candidate.dead:
			target = candidate
			break
	# Force a known ground slime so full Enemy._physics_process keeps it on the
	# visible floor while proving the impulse displacement (random bee is flying).
	var ground_target: Node2D = main._spawn_enemy("slime")
	await _frames(2)
	main._spawn_timer = 9999.0
	if ground_target != null and is_instance_valid(ground_target):
		target = ground_target
	if target == null:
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
	main.inventory = {"208_BlueStaff": 1}
	main._recalc_stats(true)
	main._update_hud()
	target.position = main.player.position + Vector2(170.0, 0.0)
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
	print("BEFORE weapon=", main.equipped["weapon"]["_id"], " preset=", main.preset_id, " channel=", main.damage_channel, " physical=", main.player_damage, " projectileDamage=", main.player_projectile_damage, " targetHP=", target.hp, " targetX=", target.position.x - main.player.position.x, " rawKnockback=", main._projectile_knockback_multiplier(main._projectile_profile(main.equipped["weapon"])), " knockback=", target.knockback, " mp=", mp_before, "/", main.max_mp)
	print("BEFORE_HUD ", _hud())
	main.set_process(false)
	await _tap(KEY_J)
	await _frames(1)
	var launched: bool = main.player_projectiles.size() == 1
	var flight: Dictionary = main.player_projectiles[0] if launched else {}
	print("AFTER_REAL_J spawned=", main.last_attack_spawned_projectile, " ammoSpent=", main.last_attack_ammo_spent, " targetHP=", target.hp, " targetKnockback=", target.knockback, " mp=", main.mp, "/", main.max_mp, " mpSpent=", main.last_attack_mp_spent, " shots=", main.player_projectiles.size(), " damage=", flight.get("damage", 0), " multiplier=", flight.get("raw_knockback_multiplier", -1.0), " velocity=", flight.get("velocity", Vector2.ZERO), " lifetime=", flight.get("lifetime", 0.0))
	var launch_ok: bool = launched and main.last_attack_spawned_projectile and main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and mp_before == 20 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and int(flight.get("damage", 0)) == 21 and is_equal_approx(float(flight.get("raw_knockback_multiplier", -1.0)), 3.0) and (flight.get("velocity", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(150.0, 0.0)) and is_equal_approx(float(flight.get("lifetime", 0.0)), 1.5)
	if launched:
		main._tick_player_projectiles(1.0)
		print("AFTER_IMPACT targetHP=", target.hp, " damage=", 500.0 - target.hp, " shots=", main.player_projectiles.size(), " resolution=", main.last_projectile_resolution, " hitMultiplier=", main.last_projectile_hit_knockback_multiplier, " appliedImpulse=", main.last_projectile_hit_knockback_impulse, " targetKnockback=", target.knockback, " targetX=", target.position.x - main.player.position.x, " fired=", main.projectiles_fired, " hit=", main.projectiles_hit)
	else:
		print("AFTER_IMPACT missing projectile")
	var impact_ok: bool = launched and is_equal_approx(target.hp, 479.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and is_equal_approx(main.last_projectile_hit_knockback_multiplier, 3.0) and is_equal_approx(main.last_projectile_hit_knockback_impulse, 435.0) and is_equal_approx(target.knockback, 435.0) and absf((target.position.x - main.player.position.x) - 170.0) < 0.01
	var x_before: float = target.position.x
	target._physics_process(0.1)
	var x_after: float = target.position.x
	print("AFTER_0.1S_PHYSICS targetHP=", target.hp, " xDelta=", x_after - x_before, " targetX=", target.position.x - main.player.position.x, " targetKnockback=", target.knockback, " hitFlash=", target.hit_flash)
	var first_tick_ok: bool = absf((x_after - x_before) - 43.5) < 0.01 and is_equal_approx(target.knockback, 367.0) and is_equal_approx(target.hp, 479.0)
	# Advance one more existing physics interval so the0.14s hit-flash modulate
	# returns to normal colour for the still and shows continued slide/decay.
	target._physics_process(0.1)
	print("AFTER_0.2S_PHYSICS targetHP=", target.hp, " totalXDelta=", target.position.x - x_before, " targetX=", target.position.x - main.player.position.x, " targetKnockback=", target.knockback, " hitFlash=", target.hit_flash)
	var motion_ok: bool = first_tick_ok and absf((target.position.x - x_before) - 80.2) < 0.01 and is_equal_approx(target.knockback, 299.0) and target.hit_flash == 0.0 and is_equal_approx(target.hp, 479.0)
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/30_v019_raw_knockback_iceball.png"))
	print("SHOT 30_v019_raw_knockback_iceball.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var hud: String = main.stats_label.text
	var ok: bool = launch_ok and impact_ok and motion_ok and main.equipped["weapon"]["_id"] == "208_BlueStaff" and main.damage_channel == "physical" and int(main.player_damage) == 3 and int(main.player_projectile_damage) == 21 and main.last_attack_ammo_spent == 0 and main.mp == 19 and main.mp_label.text == "19 / 20" and int(main.projectiles_fired) == 1 and int(main.projectiles_hit) == 1 and int(main.projectiles_expired) == 0 and hud.contains("Công đạn 21") and hud.contains("Vũ khí: Blue Staff") and err == OK
	print("CAPTURE_OK ", ok)
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
