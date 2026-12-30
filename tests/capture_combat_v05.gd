extends SceneTree
## GUI-only visual evidence for v0.5 native weapon timing / original damage bounds.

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
	await _frames(4)
	main._set_preset("normal", false)
	main._add_item("663_LavamoonBlade2", 1)
	main._recalc_stats(true)
	main._update_hud()
	await create_timer(3.2).timeout
	main.player.attack_cd = 0.0
	main.try_player_attack()
	var cd: float = main.player.attack_cd
	await _frames(2)
	await _snap("16_v05_lavamoon_native_swing.png")
	print("LIVE CADENCE ", cd, " DAMAGE DISPLAY ", main.player_damage, " weapon ", main.equipped["weapon"]["_id"])
	await _frames(3)
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0)
