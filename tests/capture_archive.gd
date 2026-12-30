extends SceneTree
## GUI-only visual check of v0.3 original-data archive. Run without --headless.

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
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	main._on_start_pressed()
	await _frames(4)
	await _snap("08_v03_hud_archive_button.png")
	main._toggle_archive()
	await _frames(5)
	await _snap("09_v03_original_items.png")
	main.original_archive.search_field.text = "Crown"
	main.original_archive._apply_filter()
	await _frames(4)
	await _snap("10_v03_original_search.png")
	main.original_archive._set_tab("units")
	await _frames(4)
	await _snap("11_v03_original_units.png")
	main.original_archive._set_tab("audio")
	await _frames(4)
	await _snap("12_v03_original_audio.png")
	main.original_archive.stop_audio()
	main._on_close_overlay()
	await _frames(2)
	main.queue_free()
	await _frames(2)
	quit(0)
