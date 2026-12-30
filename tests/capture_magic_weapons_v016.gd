extends SceneTree
## GUI evidence v0.16: a real J key press attacks with Ruby Staff II plus
## original worn gear; native-shaped magic damage reaches a live enemy.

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
	print("INITIAL preset=", main.preset_id, " HUD=", _hud())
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
		quit(1); return
	for e in main.enemies:
		if is_instance_valid(e):
			e.set_process(false)
			e.set_physics_process(false)
			if e != target:
				e.position = Vector2(-2000.0, -2000.0)
	# Use the existing Normal preset and actual original inventory IDs.
	main._set_preset("normal", false)
	main.inventory = {"404_RubyStaff2": 1, "558_ShatterSoulRing5": 1, "694_AngryMask4": 1, "665_MoonStaff": 1, "662_SummerDuckII": 1}
	main._recalc_stats(true)
	main._update_hud()
	target.position = main.player.position + Vector2(76.0, 0.0)
	target.hp = 500.0
	target.max_hp = 500.0
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.mp = main.max_mp
	var mp_before: int = main.mp
	print("BEFORE weapon=", main.equipped["weapon"]["_id"], " preset=", main.preset_id, " channel=", main.damage_channel, " physical=", main.player_damage, " magic=", main.player_magic_damage, " wornMagic=", main.worn_magic_attack_bonus, " wornAtk=", main.worn_attack_bonus, " targetHP=", target.hp, " mp=", mp_before, "/", main.max_mp)
	print("BEFORE_HUD ", _hud())
	await _tap(KEY_J)
	await _frames(1)
	print("AFTER_REAL_J channel=", main.last_attack_damage_channel, " targetHP=", target.hp, " damage=", 500.0 - target.hp, " mp=", main.mp, "/", main.max_mp, " mpSpent=", main.last_attack_mp_spent, " attack_cd=", main.player.attack_cd, " attack_anim=", main.player.attack_anim, " target_hit_flash=", target.hit_flash)
	print("AFTER_HUD ", _hud())
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/27_v016_native_magic_weapons.png"))
	print("SHOT 27_v016_native_magic_weapons.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var hud: String = main.stats_label.text
	var ok: bool = main.equipped["weapon"]["_id"] == "404_RubyStaff2" and main.damage_channel == "magic" and main.player_magic_damage == 129 and main.worn_magic_attack_bonus == 69 and is_equal_approx(target.hp, 371.0) and main.last_attack_damage_channel == "magic" and main.last_attack_mp_spent == 6 and main.mp == mp_before - 6 and main.mp_label.text == "%d / %d" % [main.mp, main.max_mp] and main.player.attack_cd > 0.0 and hud.contains("Công phép 129") and hud.contains("Vũ khí: Ruby Staff II") and hud.contains("Giáp: Summer Duck II") and hud.contains("Nhẫn: Shatter Soul Ring5") and hud.contains("Mũ: Angry Mask4") and hud.contains("Khiên: Moon Staff") and err == OK
	print("CAPTURE_OK ", ok)
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
