extends SceneTree
## Non-headless QA helper: boots the real renderer and saves screenshots of key UI
## states. Run without --headless:
##   godot --path PixelSurvivalGodot --script res://tests/capture.gd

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
	var abs_save := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	out_dir = ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	await _snap("01_start.png")

	main._on_preset_picked("easy")
	main._on_start_pressed()
	await _frames(4)
	# A little staging so the gameplay screenshot shows the intended layered HUD,
	# nearby drops/enemies and the original knight/tool sprites in action.
	main._add_item("wood", 3)
	main._craft("wood_axe")
	main._add_item("flower", 2)
	main._add_item("304_Apple", 2)
	main._craft("16_Potion")
	var slime = main._spawn_enemy("slime")
	slime.position.x = main.player.position.x + 205.0
	var slime2 = main._spawn_enemy("crab")
	slime2.position.x = main.player.position.x + 315.0
	await create_timer(0.45).timeout
	await _snap("02_gameplay.png")

	main.player.attack_cd = 0.0
	main.try_player_attack()
	await _frames(4)
	await _snap("03_combat.png")

	main._add_item("copper", 4)
	main._add_item("wood", 2)
	main._add_item("iron", 5)
	main._add_item("coal", 2)
	main._add_item("leather", 2)
	main._add_item("gold", 3)
	main._toggle_craft()
	await _frames(4)
	await _snap("04_craft.png")
	main._on_close_overlay()
	await _frames(2)
	main._toggle_map()
	await _frames(4)
	await _snap("05_map.png")
	main._on_close_overlay()
	await _frames(2)

	# An arena victory panel with a staged boss defeat.
	main._travel_to(main._zone_index_by_source(3))
	main._spawn_boss()
	await _frames(6)
	await _snap("06_boss.png")
	main.boss_enemy.take_damage(999999.0, 1)
	await _frames(5)
	await _snap("07_victory.png")

	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	quit(0)
