extends SceneTree
## GUI evidence v0.13: actual timed _process pulse with original Manastone Ring.
## HP deficit is a deterministic fixture; MP/ST regenerate through engine time.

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
	print("INITIAL HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " passive='", main._ring_passive_hud_line(), "'")
	main._on_start_pressed()
	main._spawn_timer = 9999.0
	await _frames(2)
	main.collect_pickup("242_ManaStoneRing", 1)
	await _frames(2)
	print("EQUIPPED ring=", main.equipped["ring"]["_id"], " name=", main.equipped["ring"]["name"], " codes=", main.worn_ring_properties, " names=", main.worn_ring_passive_names, " caps HP/MP/ST=", main.max_hp, "/", main.max_mp, "/", main.max_stamina)
	print("BRIDGE hp_regen=", main.worn_ring_hp_regen, " mp_regen=", main.worn_ring_mp_regen, " poison_flag=", main.is_poison_immune(), " fatigue_flag=", main.is_fatigue_immune())
	print("PASSIVE_HUD ", main.stats_label.text.replace("\n", " | "))
	# Observation fixture: missing HP12, MP17 and ST4. No enemy can interfere.
	main._spawn_timer = 9999.0
	for enemy in main.enemies:
		enemy.set_process(false)
		enemy.set_physics_process(false)
	main.hp = 150
	main.mp = 30
	main.stamina = 50
	main._resource_regen_elapsed = 0.0
	main._update_hud()
	print("DEFICIT_AT_T0 HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " elapsed=", main._resource_regen_elapsed)
	await create_timer(5.35).timeout
	print("AFTER_REAL_ENGINE_TIME HP=", main.hp_label.text, " MP=", main.mp_label.text, " ST=", main.stamina_label.text, " elapsed=", main._resource_regen_elapsed)
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/24_v013_ring_passive_engine_pulse.png"))
	print("SHOT 24_v013_ring_passive_engine_pulse.png ", img.get_width(), "x", img.get_height(), " err=", err)
	var hud: String = main.stats_label.text
	var ok: bool = main.equipped["ring"]["_id"] == "242_ManaStoneRing" and main.worn_ring_properties == [4] and main.worn_ring_passive_names == ["MPRegen"] and main.worn_ring_mp_regen == 1 and main.worn_ring_hp_regen == 0 and main.max_hp == 162 and main.max_mp == 47 and main.max_stamina == 54 and main.hp == 150 and main.mp == 32 and main.stamina == 51 and main.hp_label.text == "150 / 162" and main.mp_label.text == "32 / 47" and main.stamina_label.text == "51 / 54" and hud.contains("Nhẫn: Hồi MP +1/nhịp") and hud.contains("Nhẫn: Manastone Ring") and err == OK
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
