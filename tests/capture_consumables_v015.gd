extends SceneTree
## GUI evidence v0.15: actual Q/R InputEventKeys consume original Apple,
## blue Mana Potion and magenta Rejuvenate Potion with raw components.

var main: Node

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _tap(key: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)

func _toast() -> String:
	var n: int = main.toasts_box.get_child_count()
	return "" if n <= 0 else (main.toasts_box.get_child(n - 1).get_child(0) as Label).text

func _snapshot(tag: String) -> void:
	print(tag, " HP=", main.hp, "/", main.max_hp, " MP=", main.mp, "/", main.max_mp, " ST=", main.stamina, "/", main.max_stamina, " Apple=", main._count_item("304_Apple"), " Mana=", main._count_item("21_ManaPotion"), " Rejuv=", main._count_item("69_RejPotion"), " antidote=", main._count_item("50_Antidot"), " fatigue=", main._count_item("51_FatiguePotion"), " toast=", _toast())

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	_snapshot("INITIAL")
	main._on_start_pressed()
	main._spawn_timer = 9999.0
	await _frames(2)
	main._spawn_timer = 9999.0
	for enemy in main.enemies:
		enemy.set_process(false)
		enemy.set_physics_process(false)
	main._add_item("304_Apple", 2)
	main.hp = 80
	main.mp = 0
	main._resource_regen_elapsed = 0.0
	main._update_hud()
	_snapshot("FIXTURE_DEFICIT")
	await _tap(KEY_Q)
	_snapshot("AFTER_REAL_Q")
	if main.hp != 85 or main.mp != 5 or main._count_item("304_Apple") != 1:
		quit(1); return
	await _tap(KEY_R)
	_snapshot("AFTER_REAL_R_BLUE")
	if main.hp != 85 or main.mp != 8 or main._count_item("21_ManaPotion") != 0:
		quit(1); return
	await _tap(KEY_R)
	await _frames(2)
	_snapshot("AFTER_REAL_R_REJUV")
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/26_v015_original_restoratives.png"))
	print("SHOT 26_v015_original_restoratives.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var ok: bool = main.hp == 89 and main.mp == 12 and main.stamina == 54 and main.hp_label.text == "89 / 162" and main.mp_label.text == "12 / 27" and main._count_item("304_Apple") == 1 and main._count_item("21_ManaPotion") == 0 and main._count_item("69_RejPotion") == 0 and main._count_item("50_Antidot") == 1 and main._count_item("51_FatiguePotion") == 1 and _toast() == "+4 HP • +4 MP • Rejuvenate Potion" and main.stats_label.text.contains("Vũ khí: Plunger") and err == OK
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
