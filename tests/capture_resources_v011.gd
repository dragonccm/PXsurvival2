extends SceneTree
## GUI evidence v0.11: actual FireStaff swings spend MP, QoL dash spends ST,
## LionB summon restores clamped HP/MP/ST and the HUD shows the real values.

var main: Node

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	print("INITIAL preset=", main.preset_id, " HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text)
	main._on_start_pressed()
	await _frames(2)
	main.inventory = {"102_FireStaff": 1}
	main._recalc_stats(true)
	main._add_item("634_LionB", 1)
	main.active_pet_id = ""
	main.hp = main.max_hp - 5
	for i in range(8):
		main.player.attack_cd = 0.0
		main.try_player_attack()
	print("AFTER_8_FIRESTAFF_SWINGS mp=", main.mp, "/", main.max_mp, " last_cost=", main.last_attack_mp_spent, " attack_cd=", main.player.attack_cd)
	main.on_player_dash()
	print("AFTER_DASH stamina=", main.stamina, "/", main.max_stamina, " spent=", main.last_dash_stamina_spent, " hp=", main.hp, "/", main.max_hp)
	main._cycle_pet()
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/22_v011_mp_stamina_pet_restore.png"))
	print("SHOT 22_v011_mp_stamina_pet_restore.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var latest: Label = main.toasts_box.get_child(main.toasts_box.get_child_count() - 1).get_child(0) as Label
	print("TOAST ", latest.text)
	print("FINAL HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " companion=", main.active_pet_id)
	print("BARS hp=", main.hp_bar.value, "/", main.hp_bar.max_value, " mp=", main.mp_bar.value, "/", main.mp_bar.max_value, " st=", main.stamina_bar.value, "/", main.stamina_bar.max_value)
	print("HUD_STATS ", main.stats_label.text.replace("\n", " | "))
	var ok: bool = main.max_mp == 27 and main.max_stamina == 54 and main.mp == 21 and main.stamina == 51 and main.hp == main.max_hp - 3 and main.mp_label.text == "21 / 27" and main.stamina_label.text == "51 / 54" and main.hp_label.text == "%d / %d" % [main.max_hp - 3, main.max_hp] and latest.text == "Đã gọi pet: Lion B  •  Hồi +2 HP  •  Hồi +2 MP  •  Hồi +2 ST" and main.companion != null
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
