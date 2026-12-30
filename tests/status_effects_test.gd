extends SceneTree
## v0.14.0: original JFKMPOPGILI identities + Antidote/Fatigue Potion metadata.
## Harmful tick strengths/durations and sources are explicitly the remake bridge.

var passed := 0
var failed := 0
var main: Node

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("  PASS  ", message)
	else:
		failed += 1
		print("  FAIL  ", message)

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _spawn_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames()

func _fresh_game(in_game: bool = true) -> void:
	main._on_new_game_pressed()
	if in_game:
		main._on_start_pressed()
	main._resource_regen_elapsed = 0.0
	main._status_effect_elapsed.clear()
	main.status_timers.clear()

func _with_items(ids: Array) -> void:
	main.inventory = main._default_inventory()
	for item_id in ids:
		main.inventory[str(item_id)] = 1
	main._recalc_stats(true)
	main._update_hud()
	main._status_effect_elapsed.clear()
	main.status_timers.clear()

func _key_event(key: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)

func _latest_toast() -> String:
	var n: int = main.toasts_box.get_child_count()
	return "" if n <= 0 else (main.toasts_box.get_child(n - 1).get_child(0) as Label).text

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	var doc: Dictionary = main.statuses_data

	print("[v0.14 native enum, cure fields and original remedies]")
	var en: Dictionary = doc["native_enum"]
	check(en.size() == 4 and int(en["None"]) == 0 and int(en["Poison"]) == 1 and int(en["Fatigue"]) == 2 and int(en["ManaBreak"]) == 3, "JFKMPOPGILI has four exact native values None0/Poison1/Fatigue2/ManaBreak3")
	var summary: Dictionary = doc["summary"]
	check(int(summary["items"]) == 1003 and int(summary["give_status_true"]) == 0 and int(summary["remove_status_true"]) == 2 and int(summary["status_effect_duration_nonzero"]) == 0, "raw survey:1003 ItemAssets, giveStatus true on0, removeStatus true on exactly2 remedies; all raw statusEffectDuration values0")
	var remedies: Dictionary = doc["remedies"]
	var ant: Dictionary = remedies["50_Antidot"]
	check(remedies.size() == 2 and ant["name"] == "Antidote" and ant["removes"] == ["Poison"] and int(ant["status_effect_raw"]) == 1 and bool(ant["remove_status_raw"]) and int(ant["native_type"]) == 6 and ant["native_class"] == "Food" and int(ant["heal_raw"]) == 0 and int(ant["energy_raw"]) == 0, "original50_Antidot: type6 Food, removeStatus true, statusEffect1 Poison; heal/energy raw0")
	var fat: Dictionary = remedies["51_FatiguePotion"]
	check(fat["name"] == "Fatigue Potion" and fat["removes"] == ["Fatigue"] and int(fat["status_effect_raw"]) == 2 and bool(fat["remove_status_raw"]) and int(fat["native_type"]) == 6 and fat["native_class"] == "Food" and int(fat["heal_raw"]) == 0 and int(fat["energy_raw"]) == 0, "original51_FatiguePotion: type6 Food, removeStatus true, statusEffect2 Fatigue; heal/energy raw0")
	var st: Dictionary = doc["statuses"]
	check(int(st["1"]["immunity_code"]) == 5 and st["1"]["immunity_ring_property"] == "PoisonImmune" and st["1"]["remedies"] == ["50_Antidot"] and int(st["2"]["immunity_code"]) == 6 and st["2"]["immunity_ring_property"] == "FatigueImmue" and st["2"]["remedies"] == ["51_FatiguePotion"] and int(st["3"]["immunity_code"]) == -1 and st["3"]["remedies"].is_empty(), "status catalog links Poison→ring code5+Antidote, Fatigue→code6+Fatigue Potion, ManaBreak→no raw immunity/remedy")
	var bridge: Dictionary = doc["bridge"]
	check(bool(bridge["amounts_durations_sources_are_remake_bridge"]) and is_equal_approx(float(bridge["poison_ivy_duration"]), 6.0) and is_equal_approx(float(bridge["dash_fatigue_duration"]), 8.0) and is_equal_approx(float(st["1"]["tick_interval_seconds"]), 1.0) and int(st["1"]["tick_amount"]) == 1 and int(st["3"]["tick_amount"]) == 1, "catalog explicitly marks1 HP/s and1 MP/s drain, ivy6s, dash fatigue8s as bridge choices")
	check(main.START_INVENTORY == {"83_Plunger": 1, "WoodAxe": 1, "WoodPick": 1} and main._count_item("50_Antidot") == 1 and main._count_item("51_FatiguePotion") == 1 and main._count_item("90_PoisonIvy") == 0, "native starter loadout constant unchanged; solo kit adds one of each original remedy, no ivy initially")
	check(main.status_timers.is_empty() and not main.is_status_active(1) and main._status_hud_line() == "" and not main.stats_label.text.contains("Trạng thái:"), "fresh game starts with no active statuses and no status HUD line")

	print("[v0.14 validation and Poison periodic drain]")
	_fresh_game(true)
	check(not main.apply_status(0, 5.0) and not main.apply_status(99, 5.0) and not main.apply_status(1, 0.0) and not main.apply_status(1, -2.0) and not main.apply_status(1, NAN) and not main.apply_status(1, INF) and main.status_timers.is_empty(), "apply_status rejects None, unknown99, zero/negative/nonfinite durations")
	check(main.apply_status(1, 6.0) and main.is_status_active(1) and is_equal_approx(main.status_time(1), 6.0) and main._status_hud_line() == "Trạng thái: ĐỘC 6.0s" and main.stats_label.text.contains("Trạng thái: ĐỘC 6.0s"), "original Poison identity starts6s countdown and appears in HUD")
	main.hp = 100
	main.mp = main.max_mp
	main.stamina = main.max_stamina
	main._tick_status_effects(0.99)
	check(main.hp == 100 and absf(main.status_time(1) - 5.01) < 0.0001 and main._status_hud_line() == "Trạng thái: ĐỘC 5.0s", "Poison first0.99s deals no damage; timer5.01 and HUD one-decimal5.0s")
	main._tick_status_effects(0.02)
	check(main.hp == 99 and main.hp_label.text == "99 / 162" and absf(main.status_time(1) - 4.99) < 0.0001 and main.stats_label.text.contains("Trạng thái: ĐỘC 5.0s"), "crossing1 accumulated second drains exactly1 HP100→99 and refreshes HP label")
	for i in range(5):
		main._tick_status_effects(1.0)
	check(main.hp == 94 and not main.is_status_active(1) and main.status_timers.is_empty() and main._status_effect_elapsed.is_empty() and main._status_hud_line() == "" and main.stats_label.text.contains("Trạng thái:") == false, "five further1s ticks: total6 HP drained100→94, timer/accumulator expire and HUD line disappears")
	main._tick_status_effects(3.0)
	check(main.hp == 94, "damage-over-time stops after Poison expiry")
	_fresh_game(true)
	main.apply_status(1, 6.0)
	main.hp = 1
	main._tick_status_effects(1.0)
	check(main.hp == 1 and main.is_status_active(1) and is_equal_approx(main.status_time(1), 5.0), "nonlethal solo bridge: Poison at1 HP drains to floor1 and stays active")
	main._tick_status_effects(0.1)
	main.hp = 20
	main._tick_status_effects(1.0)
	check(main.hp == 19 and is_equal_approx(main.status_time(1), 3.9), "periodic accumulator survives the no-damage floor tick; restoring HP makes the already accumulated next tick deal1")

	print("[v0.14 antidote matching/consumption and V input]")
	_fresh_game(true)
	main.hp = 100
	main.apply_status(1, 6.0)
	main._tick_status_effects(1.0)
	var ok_ant: bool = main._use_antidote()
	check(ok_ant and not main.is_status_active(1) and main.status_timers.is_empty() and main.hp == 99 and main._count_item("50_Antidot") == 0 and main._count_item("51_FatiguePotion") == 1, "original Antidote cures active Poison, consumes exactly one Antidote, restores no HP, leaves Fatigue Potion untouched")
	check(_latest_toast() == "Đã giải độc • Antidote" and main._status_hud_line() == "", "Antidote cure reports original item name and removes status HUD")
	check(main.apply_status(1, 6.0) and is_equal_approx(main.status_time(1), 6.0), "Poison can be reapplied after Antidote")
	main._tick_status_effects(0.9)
	check(main.hp == 99, "cure cleared old periodic accumulator;0.9s of new Poison deals no instant damage")
	check(not main._use_antidote() and main._count_item("50_Antidot") == 0 and main.is_status_active(1) and _latest_toast() == "Không còn Antidote.", "empty Antidote inventory refuses cure without clearing Poison")
	_fresh_game(true)
	main.apply_status(1, 6.0)
	check(not main._use_fatigue_potion() and main._count_item("51_FatiguePotion") == 1 and main.is_status_active(1) and main._status_hud_line().contains("ĐỘC"), "Fatigue Potion does not treat Poison and is not consumed")
	_fresh_game(true)
	main.hp = main.max_hp
	check(not main._use_antidote() and main._count_item("50_Antidot") == 1 and main.status_timers.is_empty(), "Antidote with no matching active status is not consumed")
	_fresh_game(true)
	main.hp = 100
	main.apply_status(1, 6.0)
	_key_event(KEY_V, true)
	await _frames(2)
	_key_event(KEY_V, false)
	await _frames(2)
	check(not main.is_status_active(1) and main._count_item("50_Antidot") == 0 and main.hp <= 100 and main.hp >= 99, "real InputEventKey V invokes Antidote through _unhandled_input")

	print("[v0.14 Fatigue from original solo dash and periodic stamina block]")
	_fresh_game(true)
	main.stamina = 10
	main.on_player_dash()
	check(main.stamina == 5 and not main.is_status_active(2) and main._status_hud_line() == "", "dash spending ST10→5 does not cause depletion fatigue")
	main.stamina = 5
	main.on_player_dash()
	check(main.stamina == 0 and main.last_dash_stamina_spent == 5 and main.is_status_active(2) and is_equal_approx(main.status_time(2), 8.0) and main._status_hud_line() == "Trạng thái: MỆT 8.0s", "dash spending last5 ST triggers modeled fatigue8s and HUD countdown")
	check(_latest_toast().contains("Kiệt sức! Mệt 8 giây") and main.stats_label.text.contains("Trạng thái: MỆT 8.0s"), "exhaustion toast and stats label both show active fatigue")
	main.hp = 100
	main.mp = 10
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.stamina == 0 and main.mp == 11 and main.hp == 100, "fatigue blocks only generic stamina+1 at5s; generic MP10→11 and baseline HP unchanged")
	check(main.restore_stamina(3) == 3 and main.stamina == 3, "direct restore_stamina API still restores3 while fatigue active")
	main.stamina = 0
	main._tick_resource_regen(5.0)
	check(main.stamina == 0 and main.mp == 12, "second5s pulse still blocks stamina, generic MP increments again")
	main._tick_status_effects(7.95)
	check(absf(main.status_time(2) - 0.05) < 0.001 and main.stamina == 0, "fatigue countdown reaches0.05s without early stamina restoration")
	main._tick_status_effects(0.06)
	check(not main.is_status_active(2) and main._status_hud_line() == "", "fatigue naturally expires after8s")
	main._tick_resource_regen(5.0)
	check(main.stamina == 1 and main.mp == 13, "first pulse after recovery restores generic ST0→1 again")
	_fresh_game(true)
	main.stamina = 5
	main.on_player_dash()
	check(main._use_fatigue_potion() and not main.is_status_active(2) and main._count_item("51_FatiguePotion") == 0 and main._count_item("50_Antidot") == 1 and _latest_toast() == "Đã hết mệt • Fatigue Potion", "original Fatigue Potion clears only active Fatigue, consumes one, leaves Antidote untouched")
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.stamina == 1, "after potion cure ordinary next pulse restores ST0→1")
	_fresh_game(true)
	main.stamina = 5
	main.on_player_dash()
	_key_event(KEY_B, true)
	await _frames(2)
	_key_event(KEY_B, false)
	await _frames(2)
	check(not main.is_status_active(2) and main._count_item("51_FatiguePotion") == 0, "real InputEventKey B invokes Fatigue Potion through _unhandled_input")

	print("[v0.14 original ivy pickup, reapplication and ring immunity]")
	_fresh_game(true)
	await process_frame
	main.hp = 100
	main._add_item("90_PoisonIvy", 1)
	main.collect_pickup("90_PoisonIvy", 1)
	check(main._count_item("90_PoisonIvy") == 2 and main.is_status_active(1) and is_equal_approx(main.status_time(1), 6.0) and _latest_toast() == "+1 Poison Ivy • Nhiễm độc 6 giây", "collecting original Poison Ivy weapon-item grants it and applies modeled Poison6s with clear toast")
	main.hp = 100  # Observation fixture after collect_pickup auto-equipped this original weapon and full-healed.
	main._tick_status_effects(1.0)
	check(main.hp == 99 and absf(main.status_time(1) - 5.0) < 0.0001, "ivy-acquired Poison drains1 HP after first second")
	main._tick_status_effects(0.1)
	main.collect_pickup("90_PoisonIvy", 1)
	check(absf(main.status_time(1) - 6.0) < 0.001 and main._count_item("90_PoisonIvy") == 3, "re-pickup refreshes duration by max to6s rather than stacking timers; periodic accumulator retained")
	main.hp = 100  # Same auto-equip full-heal convention; accumulate0.1s from before stays intact.
	main._tick_status_effects(0.92)
	check(main.hp == 99 and absf(main.status_time(1) - 5.08) < 0.001, "reapplication did not reset periodic accumulator: next second boundary still drains1 HP")
	_with_items(["525_JadeRing2"])
	main.collect_pickup("90_PoisonIvy", 1)
	check(main.is_poison_immune() and main.has_ring_property(5) and not main.is_status_active(1) and _latest_toast() == "+1 Poison Ivy • Nhẫn miễn độc" and main._status_hud_line() == "", "v0.13 Jade Ring PoisonImmune flag now actively rejects ivy poison; item still collected and toast explains immunity")
	main.hp = 100  # Collect auto-equipped the weapon and fully healed before this damage observation.
	main._tick_status_effects(2.0)
	check(main.hp == 100 and not main.is_status_active(1), "poison-immune wearer takes no poison damage")
	check(main.apply_status(2, 3.0) and main.is_status_active(2), "PoisonImmune ring does not reject Fatigue")
	_with_items(["241_MuscleFireRing"])
	main.hp = 100
	main.collect_pickup("90_PoisonIvy", 1)
	check(main.is_fatigue_immune() and not main.is_poison_immune() and main.is_status_active(1) and main._status_hud_line() == "Trạng thái: ĐỘC 6.0s", "FatigueImmue ring does not reject Poison; original ivy pickup still poisons")
	check(not main.apply_status(2, 8.0) and not main.is_status_active(2), "FatigueImmue ring rejects direct Fatigue application")
	main.stamina = 5
	main.on_player_dash()
	check(main.stamina == 0 and not main.is_status_active(2) and _latest_toast() == "Nhẫn miễn mệt: không kiệt sức", "same dash exhaustion with Muscle Fire Ring spends stamina normally but causes no fatigue and reports immunity")
	main._resource_regen_elapsed = 0.0
	main.hp = 100
	main._tick_status_effects(1.0)
	check(main.hp == 99 and main.is_status_active(1), "Muscle Fire Ring does not block the Poison tick it is not immune to")
	main._tick_resource_regen(5.0)
	check(main.stamina == 1, "without fatigue, first5s pulse restores stamina normally")

	print("[v0.14 ManaBreak enum member and combined HUD]")
	_fresh_game(true)
	main.hp = 100
	main.mp = 10
	main.stamina = 20
	check(main.apply_status(3, 3.0) and main.is_status_active(3) and main._status_hud_line() == "Trạng thái: KHÓA MP 3.0s" and not main.is_status_immune(3), "original ManaBreak3 uses generic bridge countdown, no invented ring immunity/remedy")
	main._tick_status_effects(1.0)
	main._tick_status_effects(1.0)
	main._tick_status_effects(0.5)
	check(main.mp == 8 and main.mp_label.text == "8 / 27" and main.hp == 100 and main.stamina == 20 and absf(main.status_time(3) - 0.5) < 0.001, "ManaBreak drains1 MP at each completed second10→9→8, leaves HP/ST alone, countdown0.5")
	main._tick_status_effects(0.6)
	check(main.mp == 7 and not main.is_status_active(3) and main.status_timers.is_empty(), "third tick drains8→7 then ManaBreak expires at3s")
	_fresh_game(true)
	main.apply_status(3, 3.0)
	check(not main._use_antidote() and main._count_item("50_Antidot") == 1 and main.is_status_active(3), "Antidote does not consume for ManaBreak; no original remedy raw exists")
	main.mp = 1
	main._tick_status_effects(3.0)
	check(main.mp == 0 and main.mp_label.text == "0 / 27" and not main.is_status_active(3), "ManaBreak clamps at0 MP without underflow")
	_fresh_game(true)
	main.apply_status(1, 6.0)
	main.apply_status(2, 8.0)
	main.apply_status(3, 4.0)
	check(main._status_hud_line() == "Trạng thái: ĐỘC 6.0s  •  MỆT 8.0s  •  KHÓA MP 4.0s" and main.status_timers.size() == 3, "combined HUD lists all three native status identities with independent countdowns")
	check(main.clear_status("Fatigue") and not main.is_status_active(2) and main.is_status_active(1) and main.is_status_active(3) and not main.clear_status("Fatigue"), "clear_status removes only requested status and reports whether it was active")

	print("[v0.14 save/load restores timers; accumulator restarts at zero]")
	_fresh_game(true)
	await process_frame
	main.hp = 100
	main.mp = 10
	main.stamina = 20
	main.apply_status(1, 6.0)
	main.apply_status(2, 8.0)
	main.apply_status(3, 5.0)
	main.save_state()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(int(saved["version"]) == 3 and saved.has("status_timers") and is_equal_approx(float(saved["status_timers"]["Poison"]), 6.0) and is_equal_approx(float(saved["status_timers"]["Fatigue"]), 8.0) and is_equal_approx(float(saved["status_timers"]["ManaBreak"]), 5.0) and int(saved["hp"]) == 100 and int(saved["mp"]) == 10, "save v3 stores active Poison6/Fatigue8/ManaBreak5 timers alongside current100HP/10MP")
	main.in_game = false
	main.queue_free()
	await _frames()
	await _spawn_main()
	check(main.is_status_active(1) and main.is_status_active(2) and main.is_status_active(3) and absf(main.status_time(1) - 6.0) < 0.001 and absf(main.status_time(2) - 8.0) < 0.001 and absf(main.status_time(3) - 5.0) < 0.001 and main._status_effect_elapsed.is_empty(), "reload restores all three durations and resets periodic accumulators")
	check(main.hp == 100 and main.mp == 10 and main._status_hud_line() == "Trạng thái: ĐỘC 6.0s  •  MỆT 8.0s  •  KHÓA MP 5.0s" and main._count_item("50_Antidot") == 1 and main._count_item("51_FatiguePotion") == 1, "reload keeps saved current resources, rebuilt status HUD, and restored original remedies")
	main._tick_status_effects(1.0)
	check(main.hp == 99 and main.mp == 9 and absf(main.status_time(1) - 5.0) < 0.001 and absf(main.status_time(2) - 7.0) < 0.001 and absf(main.status_time(3) - 4.0) < 0.001, "first second after reload applies poison HP100→99 and mana-break MP10→9 while all timers count down")
	main._tick_resource_regen(5.0)
	check(main.stamina == 20 and absf(main.status_time(2) - 7.0) < 0.001, "restored fatigue also blocks the remake stamina pulse after reload")
	main.in_game = false
	main.queue_free()
	await _frames()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nSTATUS EFFECTS RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
