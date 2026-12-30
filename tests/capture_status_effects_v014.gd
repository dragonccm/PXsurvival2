extends SceneTree
## GUI evidence v0.14: real engine time drives Poison and Fatigue at once.
## Original Poison Ivy pickup starts Poison; original solo dash starts Fatigue.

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
	print("INITIAL HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " antidote=", main._count_item("50_Antidot"), " fatigue_potion=", main._count_item("51_FatiguePotion"), " status='", main._status_hud_line(), "'")
	main._on_start_pressed()
	main._spawn_timer = 9999.0
	await _frames(2)
	# Original asset90_PoisonIvy is a Weapon in runtime; collecting it auto-equips
	# and follows the existing full-heal gear convention, then applies Poison6s.
	main.collect_pickup("90_PoisonIvy", 1)
	print("PICKUP weapon=", main.equipped["weapon"]["_id"], " damage=", main.player_damage, " count=", main._count_item("90_PoisonIvy"), " timers=", main.status_timers, " toast=", (main.toasts_box.get_child(main.toasts_box.get_child_count() - 1).get_child(0) as Label).text)
	# Deterministic live fixture: MP is not full and stamina is exactly one dash.
	main._spawn_timer = 9999.0
	for enemy in main.enemies:
		enemy.set_process(false)
		enemy.set_physics_process(false)
	main.mp = 10
	main.stamina = 5
	main._resource_regen_elapsed = 0.0
	main._status_effect_elapsed.clear()
	main.status_timers = {"Poison": 6.0}
	main.on_player_dash()
	main._update_hud()
	print("AT_T0 HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " timers=", main.status_timers, " toast=", (main.toasts_box.get_child(main.toasts_box.get_child_count() - 1).get_child(0) as Label).text)
	await create_timer(5.35).timeout
	print("AFTER_REAL_ENGINE_TIME HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " timers=", main.status_timers, " regen_elapsed=", main._resource_regen_elapsed, " poison_accum=", main._status_effect_elapsed.get("Poison", -1.0))
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/25_v014_poison_fatigue_engine_ticks.png"))
	print("HUD_STATS ", main.stats_label.text.replace("\n", " | "))
	print("SHOT 25_v014_poison_fatigue_engine_ticks.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var hud: String = main.stats_label.text
	var ok_ticks: bool = main.hp == 157 and main.mp == 11 and main.stamina == 0 and main.hp_label.text == "157 / 162" and main.mp_label.text == "11 / 27" and main.stamina_label.text == "0 / 54" and main.status_time(1) > 0.3 and main.status_time(1) < 1.0 and main.status_time(2) > 2.3 and main.status_time(2) < 3.0 and hud.contains("Trạng thái: ĐỘC") and hud.contains("MỆT") and not hud.contains("KHÓA MP") and hud.contains("Nhẫn: Không có") and err == OK
	# Then exercise both original remedies in this same real GUI session.
	var cured_poison: bool = main._use_antidote()
	var hud_after_antidote: String = main._status_hud_line()
	var cured_fatigue: bool = main._use_fatigue_potion()
	print("AFTER_CURES antidote=", cured_poison, " fatigue_potion=", cured_fatigue, " timers=", main.status_timers, " antidote_left=", main._count_item("50_Antidot"), " fatigue_potion_left=", main._count_item("51_FatiguePotion"), " status_line='", main._status_hud_line(), "'")
	var ok_cures: bool = cured_poison and cured_fatigue and hud_after_antidote.contains("MỆT") and not hud_after_antidote.contains("ĐỘC") and main.status_timers.is_empty() and main._count_item("50_Antidot") == 0 and main._count_item("51_FatiguePotion") == 0 and not main.stats_label.text.contains("Trạng thái:")
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok_ticks and ok_cures else 1)
