extends SceneTree
## GUI-only evidence: missing HP restored on real summon, HUD and toast visible.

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
	main._on_start_pressed()
	await _frames(3)
	main._add_item("670_Pumpkin1", 1)
	main.hp = main.max_hp - 5
	main._update_hp_ui()
	var before_hp: int = main.hp
	main._cycle_pet()
	var after_hp: int = main.hp
	await create_timer(0.24).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/20_v09_pumpkin_summon_heals_hp.png"))
	print("SHOT 20_v09_pumpkin_summon_heals_hp.png ", img.get_width(), "x", img.get_height(), " err=", err)
	print("HP before=", before_hp, " after=", after_hp, " max=", main.max_hp, " label=", main.hp_label.text, " bar=", main.hp_bar.value)
	var toast_count: int = main.toasts_box.get_child_count()
	var latest: Label = main.toasts_box.get_child(toast_count - 1).get_child(0) as Label
	print("TOAST ", latest.text)
	if main.companion != null and is_instance_valid(main.companion):
		print("PET ", main.companion.name, " pos=", main.companion.position, " player=", main.player.position, " texture=", main.companion.get_node("OriginalPetIconFrame").texture.resource_path)
	print("HUD ", main.stats_label.text.replace("\n", " | "))
	var ok: bool = main.companion != null and main.active_pet_id == "670_Pumpkin1" and after_hp == before_hp + 2 and main.hp_label.text == "%d / %d" % [after_hp, main.max_hp] and latest.text.contains("Hồi +2 HP")
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
