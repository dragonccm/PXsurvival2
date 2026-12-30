extends SceneTree
## GUI evidence v0.21/v0.22: real J Healing Staff II cast, solo player HP100→110,
## MP20→18 raw cost2, no damage or knockback to a slime inside former melee arc.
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
	for e in main.enemies:
		if is_instance_valid(e):
			e.set_process(false)
			e.set_physics_process(false)
			if e != target:
				e.position = Vector2(-2000.0, -2000.0)
	main._set_preset("normal", false)
	main.inventory = {"354_HealingStaff2": 1}
	main._recalc_stats(true)
	main.hp = 100
	main.mp = 20
	main._update_resource_ui()
	main._update_hud()
	target.position = main.player.position + Vector2(80.0, 0.0)
	target.hp = 500.0
	target.max_hp = 500.0
	target.is_boss = false
	target.speed = 0.0
	target.attack_cd = 9999.0
	target.knockback = 0.0
	target.hit_flash = 0.0
	main.player.facing = 1
	main.player.attack_cd = 0.0
	var before: String = main.stats_label.text.replace("\n", " | ")
	print("BEFORE weapon=", main.equipped["weapon"]["_id"], " preset=", main.preset_id, " hp=", main.hp, "/", main.max_hp, " mp=", main.mp, "/", main.max_mp, " weaponDamagePreview=", main.player_damage, " targetHP=", target.hp, " targetX=", target.position.x - main.player.position.x, " targetKnockback=", target.knockback)
	print("BEFORE_HUD ", before)
	main.set_process(false)
	await _tap(KEY_J)
	await _frames(2)
	var after: String = main.stats_label.text.replace("\n", " | ")
	print("AFTER_REAL_J weapon=", main.last_healing_cast_id, " tier=", main.last_healing_cast_tier, " potency=", main.last_healing_cast_potency, " restored=", main.last_healing_cast_restored, " feedback=", main.last_heal_feedback, " success=", main.last_healing_cast_success, " hp=", main.hp, "/", main.max_hp, " mp=", main.mp, "/", main.max_mp, " mpSpent=", main.last_attack_mp_spent, " channel=", main.last_attack_damage_channel, " casts=", main.healing_cast_count, " restoredTotal=", main.healing_restored_total, " spawnedProjectile=", main.last_attack_spawned_projectile, " fired=", main.projectiles_fired, " enemyHP=", target.hp, " enemyKnockback=", target.knockback, " enemyRelativeX=", target.position.x - main.player.position.x)
	print("AFTER_HUD ", after)
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/33_v022_healing_staff_ii_feedback.png"))
	print("SHOT 33_v022_healing_staff_ii_feedback.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var ok: bool = err == OK and main.last_healing_cast_id == "354_HealingStaff2" and main.last_healing_cast_tier == 2 and main.last_healing_cast_potency == 10 and main.last_healing_cast_restored == 10 and main.last_heal_feedback == "+10 HP" and main.last_healing_cast_success and main.hp == 110 and main.max_hp == 120 and main.mp == 18 and main.max_mp == 20 and main.last_attack_mp_spent == 2 and main.last_attack_damage_channel == "healing" and main.healing_cast_count == 1 and main.healing_restored_total == 10 and not main.last_attack_spawned_projectile and main.player_projectiles.is_empty() and int(main.projectiles_fired) == 0 and is_equal_approx(target.hp, 500.0) and target.knockback == 0.0 and target.hit_flash == 0.0 and main.hp_label.text == "110 / 120" and main.mp_label.text == "18 / 20" and after.contains("Vũ khí: Healing Staff II")
	print("CAPTURE_OK ", ok)
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
