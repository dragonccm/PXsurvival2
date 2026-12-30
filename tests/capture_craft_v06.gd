extends SceneTree
## GUI-only visual evidence for original-duration hatching jobs in the live game.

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
	await _frames(3)
	main._add_item("517_EventBag6CNY", 1)
	main._add_item("668_AutumnEgg", 1)
	main._craft("EggHatching_EventEgg6CNY")
	main._craft("EggHatching_EventEggAutumn")
	main._toggle_craft()
	await create_timer(0.55).timeout
	await _snap("17_v06_original_craft_queue.png")
	print("QUEUE LIVE ", main.craft_queue)
	main._on_close_overlay()
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0)
