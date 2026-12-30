extends SceneTree
## Drives the real keyboard event path (Input.parse_input_event) against the
## running scene instead of calling movement helpers directly.

var main: Node
var passed := 0
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  PASS  ", label)
	else:
		failed += 1
		print("  FAIL  ", label)


func _send_key(key: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)


func _tap(key: int) -> void:
	_send_key(key, true)
	await process_frame
	_send_key(key, false)
	await process_frame


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._on_start_pressed()
	await process_frame

	print("[I/O] Real keyboard events through Godot Input")
	var x0: float = main.player.position.x
	_send_key(KEY_D, true)
	await create_timer(0.32).timeout
	_send_key(KEY_D, false)
	await process_frame
	check(main.player.position.x > x0 + 35.0 and main.player.facing == 1, "holding D walks right and faces right")
	var x1: float = main.player.position.x
	_send_key(KEY_A, true)
	await create_timer(0.24).timeout
	_send_key(KEY_A, false)
	await process_frame
	check(main.player.position.x < x1 - 20.0 and main.player.facing == -1, "holding A walks left and faces left")
	var floor_y: float = main.player.floor_y
	_send_key(KEY_SPACE, true)
	await create_timer(0.14).timeout
	check(main.player.position.y < floor_y - 25.0 and not main.player.on_ground, "Space launches the knight into a gravity-driven jump")
	_send_key(KEY_SPACE, false)
	await create_timer(0.95).timeout
	check(main.player.on_ground and absf(main.player.position.y - floor_y) < 0.1, "knight lands back on the ground layer")

	var x2: float = main.player.position.x
	_send_key(KEY_SHIFT, true)
	await create_timer(0.10).timeout
	check(absf(main.player.position.x - x2) > 20.0 and main.player.dash_cd > 0.0, "Shift performs a fast invulnerable dash with cooldown")
	_send_key(KEY_SHIFT, false)
	await create_timer(0.2).timeout

	_send_key(KEY_J, true)
	await create_timer(0.06).timeout
	_send_key(KEY_J, false)
	check(main.player.attack_cd > 0.0 and main.player.weapon_sprite.visible, "holding J/J-mouse attack path triggers the weapon swing")
	await create_timer(0.5).timeout

	main.hp = 20
	main._add_item("304_Apple", 1)  # original starter race has no food; grant one for quickslot
	var apples: int = main._count_item("304_Apple")
	await _tap(KEY_Q)
	check(main._count_item("304_Apple") == apples - 1 and main.hp == 25, "Q consumes original Apple and restores its raw +5 HP")

	var p0: String = main.preset_id
	await _tap(KEY_P)
	check(main.preset_id != p0 and main.preset_id == "relaxed", "P cycles difficulty in live play")
	await _tap(KEY_P)
	await _tap(KEY_P)
	check(main.preset_id == p0, "P cycles back around to the original difficulty")

	await _tap(KEY_C)
	check(main.current_overlay == "craft" and paused and main.craft_overlay.visible, "C opens crafting overlay and pauses the world")
	await _tap(KEY_C)
	check(main.current_overlay == "" and not paused, "C closes crafting overlay and resumes")
	await _tap(KEY_M)
	check(main.current_overlay == "map" and paused and main.map_overlay.visible, "M opens world map and pauses the world")
	await _tap(KEY_ESCAPE)
	check(main.current_overlay == "" and not paused, "Esc closes the active map overlay")

	print("\nINPUT RESULT: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	await process_frame
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	quit(0 if failed == 0 else 1)
