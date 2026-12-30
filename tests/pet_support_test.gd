extends SceneTree
## v0.9.0 native pet-start HP recovery, exact amounts, UI feedback and persistence.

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

func _spawn_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

func _toast_texts() -> String:
	var joined := ""
	for panel in main.toasts_box.get_children():
		if is_instance_valid(panel) and panel.get_child_count() > 0:
			var label: Node = panel.get_child(0)
			if label is Label:
				joined += (label as Label).text + "\n"
	return joined

func _latest_toast_text() -> String:
	var all := _toast_texts().strip_edges()
	if all == "":
		return ""
	return all.split("\n")[-1]

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	var pd: Dictionary = main.pets_data
	var hp_ids: Array = []
	var known_non_hp: Array = []
	var unknown_ids: Array = []
	for id in pd:
		if bool(pd[id]["hp_pet"]):
			hp_ids.append(id)
		elif bool(pd[id]["component_known"]):
			known_non_hp.append(id)
		elif not bool(pd[id]["component_known"]):
			unknown_ids.append(id)
	print("[v0.9 native pet-start recovery catalog]")
	check(hp_ids.size() == 18 and known_non_hp.size() == 7 and unknown_ids.size() == 47, "decoded HPPet=true18, known non-HP7, unknown flags47")
	check(known_non_hp.has("634_Lion") and known_non_hp.has("667_PetLatern") and known_non_hp.has("692_PetPenguin2Red") and known_non_hp.has("692_PetPenguinRed"), "plain attackers excluded; two penguin M+S without HP retained as known non-healers")
	var distribution := {2: 0, 3: 0, 4: 0}
	var amount_total := 0
	for id in hp_ids:
		var raw := int(round(float(pd[id]["max_hp"])))
		distribution[raw] = int(distribution.get(raw, 0)) + 1
		amount_total += raw
	check(distribution[2] == 10 and distribution[3] == 4 and distribution[4] == 4 and amount_total == 48, "18 HP pets heal their raw maxHP: ten give2, four give3, four give4")
	check(float(pd["188_PetFireball"]["max_hp"]) == 1.0 and not bool(pd["188_PetFireball"]["hp_pet"]) and not bool(pd["188_PetFireball"]["component_known"]), "Fireball description hints HP recovery but missing decoded flag stays unknown")
	var contract: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../ps2_research/clone_source/native_pet_support_contract.json")) if FileAccess.file_exists("res://../ps2_research/clone_source/native_pet_support_contract.json") else {}
	check(ResourceLoader.exists("res://scripts/pet_companion.gd") and int(GameData.read("runtime_pets_original.json").schema) == 1, "runtime catalog and companion script load before applying recovery")

	print("[v0.9 every pet class on real spawned companion]")
	main._on_start_pressed()
	await process_frame
	var hp_ok := true
	var actual_total := 0
	for id in hp_ids:
		main._add_item(str(id), 1)
		main.hp = main.max_hp - 5
		main.active_pet_id = str(id)
		var report: Dictionary = main._spawn_companion()
		var amount := int(round(float(pd[id]["max_hp"])))
		actual_total += int(report["hp_restored"])
		if not bool(report["summoned"]) or int(report["pet_hp"]) != amount or int(report["hp_requested"]) != amount or int(report["hp_restored"]) != amount or main.hp != main.max_hp - 5 + amount:
			hp_ok = false
			print("    mismatch ", id, " ", report, " hp=", main.hp)
		if bool(pd[id]["mana_pet"]) != (int(report["mp_requested"]) == amount) or bool(pd[id]["stamina_pet"]) != (int(report["stamina_requested"]) == amount):
			hp_ok = false
			print("    side-resource mismatch ", id)
	check(hp_ok and actual_total == 48, "all18 flagged pets restore exactly their own raw maxHP on spawn; total48 across18 fixtures")
	var lionb_report: Dictionary = main._spawn_companion() if main.active_pet_id == "634_LionB" else {}
	main.active_pet_id = "634_LionB"
	main.hp = main.max_hp - 5
	lionb_report = main._spawn_companion()
	check(int(lionb_report["hp_restored"]) == 2 and int(lionb_report["mp_requested"]) == 2 and int(lionb_report["stamina_requested"]) == 2, "LionB is hybrid: heals2 HP, native coroutine also requests2 MP and2 Stamina from same maxHP")
	check(main.hp_label.text == "%d / %d" % [main.max_hp - 3, main.max_hp] and int(main.hp_bar.value) == main.max_hp - 3, "HP bar/value/text refresh immediately after summon recovery")
	var nonhp_ok := true
	for id in known_non_hp:
		main._add_item(str(id), 1)
		main.hp = main.max_hp - 5
		main.active_pet_id = str(id)
		var report: Dictionary = main._spawn_companion()
		var raw := int(round(float(pd[id]["max_hp"])))
		if int(report["hp_requested"]) != 0 or int(report["hp_restored"]) != 0 or main.hp != main.max_hp - 5:
			nonhp_ok = false
		var wants_mana: bool = bool(pd[id]["mana_pet"])
		var wants_stamina: bool = bool(pd[id]["stamina_pet"])
		if int(report["mp_requested"]) != (raw if wants_mana else 0) or int(report["stamina_requested"]) != (raw if wants_stamina else 0):
			nonhp_ok = false
	check(nonhp_ok, "7 known non-HP pets change no HP; red penguins still report native4 MP+4 Stamina calls, plain attackers report none")
	var unknown_ok := true
	for id in unknown_ids:
		main._add_item(str(id), 1)
		main.hp = main.max_hp - 5
		main.active_pet_id = str(id)
		var report: Dictionary = main._spawn_companion()
		if int(report["pet_hp"]) != 0 or int(report["hp_requested"]) != 0 or int(report["hp_restored"]) != 0 or int(report["mp_requested"]) != 0 or int(report["stamina_requested"]) != 0 or main.hp != main.max_hp - 5:
			unknown_ok = false
			print("    guessed unknown ", id, " ", report)
	check(unknown_ok, "47 unknown-flag pets make no invented HP/MP/Stamina recovery")
	main.active_pet_id = "138_PetSnowBall"
	main.hp = main.max_hp - 5
	var snow_report: Dictionary = main._spawn_companion()
	check(bool(snow_report["summoned"]) and int(snow_report["hp_restored"]) == 0 and main.hp == main.max_hp - 5, "Snowball with raw maxHP1 spawns successfully but unknown flags leave HP unchanged")

	print("[v0.9 amount boundaries]")
	main.active_pet_id = "634_LionB"
	main.hp = main.max_hp - 1
	var capped: Dictionary = main._spawn_companion()
	check(int(capped["hp_requested"]) == 2 and int(capped["hp_restored"]) == 1 and main.hp == main.max_hp, "heal2 from one missing HP restores only1, clamped at maxHP")
	main.hp = main.max_hp
	var full: Dictionary = main._spawn_companion()
	check(int(full["hp_requested"]) == 2 and int(full["hp_restored"]) == 0 and main.hp == main.max_hp, "at full HP native request2 is recorded with actual delta0")
	main.hp = 114
	main.active_pet_id = "692_PetPenguin2Cyan"
	var four: Dictionary = main._spawn_companion()
	check(int(four["hp_restored"]) == 4 and main.hp == 118 and int(four["mp_requested"]) == 0 and int(four["stamina_requested"]) == 4, "Penguin2Cyan uses maxHP4: +4 HP only; one MP flag absent, native stamina request4 recorded")
	main.active_pet_id = "634_Lion"
	main.hp = 114
	var plain: Dictionary = main._spawn_companion()
	check(bool(plain["summoned"]) and int(plain["hp_restored"]) == 0 and main.hp == 114 and bool(main.companion.cfg["attack_pet"]), "plain Lion still attacks but its own hp_pet=false leaves114 HP untouched")
	main.active_pet_id = ""
	var none_report: Dictionary = main._spawn_companion()
	check(not bool(none_report["summoned"]) and main.companion == null and int(none_report["hp_restored"]) == 0 and main.hp == 114, "no active selection leaves no companion and no recovery")

	print("[v0.9 T key / toast / dismiss / resummon]")
	main._on_new_game_pressed()
	await process_frame
	main.current_overlay = ""
	main.get_tree().paused = false
	main._add_item("670_Pumpkin1", 1)
	main.hp = main.max_hp - 5
	main._cycle_pet()
	var texts := _latest_toast_text()
	check(main.active_pet_id == "670_Pumpkin1" and main.hp == main.max_hp - 3 and texts.contains("Đã gọi pet: Pumpkin1  •  Hồi +2 HP"), "real T-cycle path summons Pumpkin1 and toast reports actual +2 HP")
	main.hp = main.max_hp - 5
	main._cycle_pet()
	check(main.active_pet_id == "" and main.companion == null and main.hp == main.max_hp - 5, "cycling past last pet dismisses it without a parting heal")
	main._cycle_pet()
	check(main.active_pet_id == "670_Pumpkin1" and main.hp == main.max_hp - 3, "resummoning creates a new pet-start event and restores2 HP again")
	main.hp = main.max_hp
	main._cycle_pet()
	main._cycle_pet()
	texts = _latest_toast_text()
	check(main.active_pet_id == "670_Pumpkin1" and main.hp == main.max_hp and texts.contains("Đã gọi pet: Pumpkin1") and not texts.contains("Hồi +"), "full-HP summon keeps normal pet toast without a fake heal delta")

	print("[v0.9 saved HP / automatic startup / zone entry]")
	main._add_item("634_LionB", 1)
	main.active_pet_id = "634_LionB"
	main.hp = main.max_hp - 5
	main.save_state()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(int(saved["hp"]) == main.max_hp - 5 and saved["active_pet"] == "634_LionB", "fixture saves missing5HP with LionB active before resummon")
	main.in_game = false
	main.queue_free()
	await process_frame
	await process_frame
	await _spawn_main()
	check(main.active_pet_id == "634_LionB" and main.companion != null and main.hp == main.max_hp - 3, "reload auto-summons saved pet and its startup coroutine restores2 HP after loading saved HP")
	check(main.hp_label.text == "%d / %d" % [main.max_hp - 3, main.max_hp], "restored startup HP is present in HUD even before pressing start")
	main._on_start_pressed()
	await process_frame
	main.hp = main.max_hp - 5
	var target_zone := 1 if main.current_zone_index == 0 else 0
	main.enter_zone(target_zone, false)
	check(main.companion != null and main.companion.cfg["item_id"] == "634_LionB" and main.hp == main.max_hp - 3, "entering another zone recreates saved pet and applies its native2 HP recovery")
	main.in_game = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nPET SUPPORT RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
