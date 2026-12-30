extends SceneTree
## GUI-only: real 10s wall-clock wait, seeded RNG for a reproducible pet screenshot.

var main: Node
var out_dir := ""

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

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
	var rid := "EggHatching_EventEgg6CNY"
	main._craft_rng.seed = 7007
	main._add_item("517_EventBag6CNY", 1)
	main._craft(rid)
	main._toggle_craft()
	await create_timer(0.6).timeout
	print("BEFORE ", main.craft_queue)
	await create_timer(10.4).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(out_dir.path_join("18_v07_original_hatched_pet.png"))
	print("SHOT 18_v07_original_hatched_pet.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var actual := ""
	for drop in main.egg_hatches_data[rid]["drops"]:
		if main._count_item(str(drop["item_id"])) > 0:
			actual = str(drop["item_id"])
	print("AFTER queue=", main.craft_queue, " observed_reward=", actual, " egg_count=", main._count_item("517_EventBag6CNY"), " feedback=", main.craft_feedback_label.text)
	var ok: bool = main.craft_queue.is_empty() and actual != "" and main._count_item(actual) == 1 and main._count_item("517_EventBag6CNY") == 0
	main._on_close_overlay()
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
