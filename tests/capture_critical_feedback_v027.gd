extends SceneTree
## v0.27 GUI proof: real J raw1 Sword Cast with explicit test chance100.
## Default game chance remains1%; forcing100 only makes the rare toast observable.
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
	main.inventory = {"112_SwordBase": 1}
	main._recalc_stats(true)
	main._update_hud()
	main.crit_bridge_chance_percent_per_raw = 100.0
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
	print("BEFORE weapon=", main.equipped["weapon"]["_id"], " rawCrit=", main._raw_weapon_crit(main.equipped["weapon"]), " defaultChancePerRaw=", main.crit_bridge_chance_percent_per_raw, " testChance=", main._raw_weapon_crit(main.equipped["weapon"]) * main.crit_bridge_chance_percent_per_raw, " multiplier=", main.crit_bridge_multiplier, " targetHP=", target.hp, " targetX=", target.position.x - main.player.position.x)
	main.set_process(false)
	await _tap(KEY_J)
	await _frames(2)
	print("AFTER_REAL_J weapon=", main.equipped["weapon"]["_id"], " rawCrit=", main.last_attack_raw_weapon_crit, " chance=", main.last_attack_crit_chance_percent, " critical=", main.last_attack_critical, " feedback=", main.last_critical_feedback, " hits=", main.critical_hits, " enemyHP=", target.hp, " damage=", 500.0 - target.hp, " enemyKnockback=", target.knockback, " channel=", main.last_attack_damage_channel)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/34_v027_critical_feedback_sword_cast.png"))
	print("SHOT 34_v027_critical_feedback_sword_cast.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var ok: bool = err == OK and main.last_attack_raw_weapon_crit == 1.0 and main.last_attack_crit_chance_percent == 100.0 and main.last_attack_critical and main.last_critical_feedback == "CHÍ MẠNG! 6 • ×2.0" and main.critical_hits == 1 and is_equal_approx(target.hp, 494.0) and is_equal_approx(target.knockback, 145.0) and main.player_projectiles.is_empty() and int(main.projectiles_fired) == 0 and target.hit_flash > 0.0
	print("CAPTURE_OK ", ok)
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
