extends SceneTree
## GUI-only visual evidence: real summoned Lion following the player in world.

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
	main._add_item("634_Lion", 1)
	main._add_item("692_PetPenguin2Cyan", 1)
	main._cycle_pet()
	await create_timer(1.15).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/19_v08_lion_companion_world.png"))
	print("SHOT 19_v08_lion_companion_world.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var pet: Node2D = main.companion
	print("LIVE PET active=", main.active_pet_id, " node=", pet.name if pet != null else "none", " player=", main.player.position, " pet=", pet.position if pet != null else Vector2.ZERO, " texture=", pet.get_node("OriginalPetIconFrame").texture.resource_path if pet != null else "none", " damage=", pet.cfg["damage"] if pet != null else 0.0, " attacks=", pet.attack_count if pet != null else 0)
	print("HUD ", main.stats_label.text)
	var ok: bool = pet != null and is_instance_valid(pet) and main.active_pet_id == "634_Lion" and pet.position.distance_to(main.player.position) < 150.0 and main.stats_label.text.contains("Lion (chiến đấu)")
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
