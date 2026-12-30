extends SceneTree
## GUI evidence v0.17: real J press launches an original CannonGun projectile
## at raw-linked speed/payload, consumes a raw charge and later damages a live enemy.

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
	main.inventory = {"175_CannonGun": 1, "186_CrazyCannonCharges": 1}
	main._recalc_stats(true)
	main._update_hud()
	target.position = main.player.position + Vector2(250.0, 0.0)
	target.hp = 500.0
	target.max_hp = 500.0
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.mp = main.max_mp
	var mp_before: int = main.mp
	print("BEFORE weapon=", main.equipped["weapon"]["_id"], " preset=", main.preset_id, " channel=", main.damage_channel, " physical=", main.player_damage, " projectileDamage=", main.player_projectile_damage, " targetHP=", target.hp, " charges=", main._count_item("186_CrazyCannonCharges"), " mp=", mp_before, "/", main.max_mp)
	print("BEFORE_HUD ", _hud())
	# Detect the real key dispatch, then advance flight deterministically for a
	# mid-flight still. Input callbacks still run while only _process is paused.
	main.set_process(false)
	await _tap(KEY_J)
	await _frames(1)
	var launched: bool = main.player_projectiles.size() == 1
	var flight: Dictionary = main.player_projectiles[0] if launched else {}
	print("AFTER_REAL_J spawned=", main.last_attack_spawned_projectile, " ammoSpent=", main.last_attack_ammo_spent, " charges=", main._count_item("186_CrazyCannonCharges"), " targetHP=", target.hp, " mp=", main.mp, "/", main.max_mp, " mpSpent=", main.last_attack_mp_spent, " attack_cd=", main.player.attack_cd, " shots=", main.player_projectiles.size(), " damage=", flight.get("damage", 0), " velocity=", flight.get("velocity", Vector2.ZERO), " lifetime=", flight.get("lifetime", 0.0))
	if launched:
		main._tick_player_projectiles(0.2)
		flight = main.player_projectiles[0] if main.player_projectiles.size() == 1 else {}
		print("MID_FLIGHT targetHP=", target.hp, " shots=", main.player_projectiles.size(), " age=", flight.get("age", -1.0), " xOffset=", (flight.get("position", Vector2.ZERO) as Vector2).x - main.player.position.x, " damage=", flight.get("damage", 0), " resolution=", main.last_projectile_resolution)
	else:
		print("MID_FLIGHT missing projectile")
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/28_v017_original_cannon_projectile.png"))
	print("SHOT 28_v017_original_cannon_projectile.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var mid_ok: bool = launched and main.player_projectiles.size() == 1 and is_equal_approx(target.hp, 500.0) and is_equal_approx(float(flight.get("age", -1.0)), 0.2) and absf((flight.get("position", Vector2.ZERO) as Vector2).x - main.player.position.x - 142.0) < 0.01 and int(flight.get("damage", 0)) == 102
	main._tick_player_projectiles(0.2)
	print("AFTER_IMPACT targetHP=", target.hp, " damage=", 500.0 - target.hp, " shots=", main.player_projectiles.size(), " resolution=", main.last_projectile_resolution, " hitDamage=", main.last_projectile_hit_damage, " fired=", main.projectiles_fired, " hit=", main.projectiles_hit, " expired=", main.projectiles_expired)
	var hud: String = main.stats_label.text
	var ok: bool = mid_ok and main.equipped["weapon"]["_id"] == "175_CannonGun" and main.damage_channel == "physical" and int(main.player_projectile_damage) == 102 and main.last_attack_spawned_projectile and main.last_attack_ammo_spent == 1 and main._count_item("186_CrazyCannonCharges") == 0 and main.last_attack_mp_spent == 0 and main.mp == mp_before and is_equal_approx(target.hp, 398.0) and main.player_projectiles.is_empty() and main.last_projectile_resolution == "hit" and int(main.last_projectile_hit_damage) == 102 and int(main.projectiles_fired) == 1 and int(main.projectiles_hit) == 1 and int(main.projectiles_expired) == 0 and hud.contains("Công đạn 102") and hud.contains("Vũ khí: Crazy Cannon III") and err == OK
	print("CAPTURE_OK ", ok)
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
