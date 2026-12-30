extends SceneTree
## GUI-only visual evidence for the active v0.4 original-item runtime.

var main: Node
var out_dir := ""

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(out_dir.path_join(filename))
	print("SHOT ", filename, " ", img.get_width(), "x", img.get_height(), " err=", err)

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/screenshots")
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	main._on_start_pressed()
	await _frames(6)
	await _snap("13_v04_active_original_starter.png")
	main._add_item("Wood", 38)
	main._craft("Craft_Armor_WoodenArmor")
	main._add_item("Copper", 12)
	main._add_item("Rock", 19)
	main._craft("Craft_Weapon_Gradius")
	await _frames(5)
	await _snap("14_v04_active_original_equipment.png")
	main._toggle_craft()
	await _frames(6)
	await _snap("15_v04_original_craft_218.png")
	main._on_close_overlay()
	await _frames(2)
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0)
