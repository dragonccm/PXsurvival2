extends SceneTree
## GUI evidence v0.12: original body+ring+hat+shield worn together; final
## accessory arrives by the real collect_pickup hook and auto-equips.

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
	print("INITIAL HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " ATK=", main.player_damage, " DEF=", main.player_defense)
	main._on_start_pressed()
	await _frames(2)
	# Body, ring and hat are owned originals; manual helper refresh mirrors any
	# inventory grant. The fourth item enters through actual pickup gameplay.
	for item_id in ["117_IronArmor", "688_MarakaRing", "688_DamMask008"]:
		main._add_item(item_id, 1)
	main._recalc_stats(true)
	main._update_hud()
	print("THREE_ITEMS ring=", main.equipped["ring"]["_id"], " hat=", main.equipped["hat"]["_id"], " HP=", main.max_hp, " ATK=", main.player_damage, " DEF=", main.player_defense)
	main.collect_pickup("694_RabbitSlayerShield", 1)
	await _frames(2)
	print("FULL_SET weapon=", main.equipped["weapon"]["_id"], " armor=", main.equipped["armor"]["_id"], " ring=", main.equipped["ring"]["_id"], " hat=", main.equipped["hat"]["_id"], " shield=", main.equipped["shield"]["_id"])
	print("FULL_STATS HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " ATK=", main.player_damage, " DEF=", main.player_defense, " worn_atk=", main.worn_attack_bonus)
	print("HUD_STATS ", main.stats_label.text.replace("\n", " | "))
	main.enemies.clear()
	var target: Node2D = main._spawn_enemy("", false, 1.0, 1.0)
	target.hp = 500.0
	target.max_hp = 500.0
	target.position = main.player.position + Vector2(55.0, 0.0)
	main.player.facing = 1
	main.player.attack_cd = 0.0
	main.try_player_attack()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/23_v012_original_accessories_full_set.png"))
	print("AFTER_REAL_HIT target_hp=", target.hp, "/", target.max_hp, " lost=", 500.0 - target.hp, " attack_cd=", main.player.attack_cd)
	var latest: Label = main.toasts_box.get_child(main.toasts_box.get_child_count() - 1).get_child(0) as Label
	print("LATEST_TOAST ", latest.text)
	print("SHOT 23_v012_original_accessories_full_set.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var hud: String = main.stats_label.text
	var ok: bool = main.max_hp == 221 and main.max_mp == 84 and main.max_stamina == 82 and main.hp == 221 and main.mp == 84 and main.stamina == 82 and main.player_damage == 84 and main.player_defense == 75 and main.equipped["ring"]["_id"] == "688_MarakaRing" and main.equipped["hat"]["_id"] == "688_DamMask008" and main.equipped["shield"]["_id"] == "694_RabbitSlayerShield" and main.equipped["armor"]["_id"] == "117_IronArmor" and hud.contains("Nhẫn: Maraka Ring") and hud.contains("Mũ: Robo Mask") and hud.contains("Khiên: Rabbit Slayer Shield") and absf(target.hp - 416.0) < 0.001 and latest.text == "+1 Rabbit Slayer Shield" and err == OK
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
