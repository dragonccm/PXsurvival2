extends SceneTree
## v0.8.0 original pet catalog, selection/persistence and companion behavior.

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

func _tap(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	main._unhandled_input(ev)

func _dummy_enemy(hp_value: int = 500) -> Node2D:
	var cfg: Dictionary = main.enemies_data["slime"].duplicate(true)
	cfg["hp"] = hp_value
	cfg["speed"] = 0
	cfg["damage"] = 0
	var e: Node2D = load("res://scripts/enemy.gd").new()
	e.setup("dummy", cfg, 1, main._preset(), {"hp": 1.0, "damage": 1.0}, main.player, main, false)
	main.actors.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	main.enemies.append(e)
	return e

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	var pd: Dictionary = main.pets_data
	print("[v0.8 original pet catalog]")
	check(pd.size() == 72 and int(GameData.read("runtime_pets_original.json").schema) == 1, "72 original type16 pet items joined into runtime catalog")
	var unique_assets := {}
	var unique_units := {}
	var icons_ok := true
	for id in pd:
		var p: Dictionary = pd[id]
		unique_assets[p["pet_asset"]] = true
		unique_units[p["unit_id"]] = true
		if not ResourceLoader.exists(str(p["icon"])) or main.items_data[str(id)]["icon"] != p["icon"]:
			icons_ok = false
	check(unique_assets.size() == 72 and unique_units.size() == 72, "all petAsset pointers and native UnitAsset IDs are distinct")
	check(icons_ok, "every catalog entry points to its existing original extracted icon texture")
	check(int(GameData.read("runtime_pets_original.json").pets.size()) == 72, "runtime pets root table matches decoded source count")
	var known := 0
	var attack: Array = []
	var has_unknown_true := false
	for id in pd:
		if bool(pd[id]["component_known"]):
			known += 1
			if bool(pd[id]["attack_pet"]):
				attack.append(id)
		elif bool(pd[id]["attack_pet"]) or bool(pd[id]["hp_pet"]):
			has_unknown_true = true
	check(known == 25 and pd.size() - known == 47 and not has_unknown_true, "behavior flags explicitly known for25 components;47 unresolved stay marked unknown rather than guessed")
	check(attack.size() == 11 and attack.has("634_Lion") and attack.has("634_LionB") and attack.has("637_LionB4") and attack.has("692_PetPenguin2Yellow") and attack.has("667_PetLatern") and attack.has("692_PetPenguinYellow"), "exactly11 decoded _AttackPet=true: eight lions, lantern, two yellow penguins")
	var lion: Dictionary = pd["634_Lion"]
	check(lion["pet_asset"] == "Pet_Lion" and lion["damage"] == 30.0 and lion["max_hp"] == 1.0 and lion["attack_speed"] == 1.0 and lion["move_speed"] == 55.0, "Lion uses UnitAsset stats: dmg30/maxHP1/speed55/attackRate1 with Pet_Lion pointer")
	var lionb: Dictionary = pd["634_LionB"]
	check(lionb["damage"] == 40.0 and lionb["max_hp"] == 2.0 and lionb["attack_pet"] and lionb["mana_pet"] and lionb["stamina_pet"] and lionb["hp_pet"], "LionB keeps dmg40/maxHP2 and all decoded attack/mana/stamina/HP flags")
	var cyan: Dictionary = pd["692_PetPenguin2Cyan"]
	check(cyan["damage"] == 50.0 and cyan["max_hp"] == 4.0 and cyan["component_known"] and not cyan["attack_pet"] and cyan["stamina_pet"] and cyan["hp_pet"], "Penguin2Cyan known support flags stamina+HP; decoded AttackPet=false")
	var snow: Dictionary = pd["138_PetSnowBall"]
	check(not snow["component_known"] and not snow["attack_pet"] and snow["damage"] == 6.0 and snow["icon"].ends_with("Slime_0 @449.png"), "Snowball stats/icon present while unavailable Pet flags are honestly marked unknown")
	check(pd["298_PetWitch"]["native_range_asset"] == "103_Fireball" and pd["301_PetSphere"]["native_range_asset"] == "209_IceBall", "native ranged projectile pointers retained on Mini Wizard and Mini Sphere")
	check(pd.has("667_PetLatern") and pd["667_PetLatern"]["pet_asset"] == "Pet_Latern" and pd["667_PetLatern"]["attack_pet"], "Pet Latern joined by forward petAsset pointer, not stale reverse component item ID")

	print("[v0.8 summon cycle / HUD / saved active pet]")
	check(main.active_pet_id == "" and main.companion == null and main._owned_pet_ids().is_empty(), "new game has no owned or summoned pet")
	main._cycle_pet()
	check(main.active_pet_id == "" and main.companion == null, "T with empty pet inventory keeps no companion")
	main._on_start_pressed()
	await process_frame
	main._add_item("634_Lion", 1)
	main._add_item("692_PetPenguin2Cyan", 1)
	check(main._owned_pet_ids() == ["634_Lion", "692_PetPenguin2Cyan"], "owned pets follow original catalog order, only inventory pet items")
	_tap(KEY_T)
	await process_frame
	var first_pet: Node2D = main.companion
	check(main.active_pet_id == "634_Lion" and first_pet != null and first_pet.cfg["item_id"] == "634_Lion", "T summons first owned pet through actual unhandled-key path")
	check(first_pet.get_parent() == main.actors and first_pet.get_node("OriginalPetIconFrame").texture.resource_path == lion["icon"] and first_pet.get_node("OriginalPetIconFrame").scale == Vector2(3.2, 3.2), "companion enters world actors with original Lion frame at pixel scale3.2")
	check(main.stats_label.text.contains("Pet: Lion (chiến đấu)"), "HUD states summoned Lion has combat role")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(int(saved["version"]) == 3 and saved["active_pet"] == "634_Lion", "save v3 persists active pet ID alongside inventory")
	main._cycle_pet()
	await process_frame
	var second_pet: Node2D = main.companion
	check(main.active_pet_id == "692_PetPenguin2Cyan" and second_pet != null and second_pet != first_pet and second_pet.cfg["item_id"] == "692_PetPenguin2Cyan", "next cycle switches to second owned pet and replaces actor")
	check(not is_instance_valid(first_pet) and second_pet.get_parent() == main.actors, "old companion is removed when new one is summoned")
	check(main.stats_label.text.contains("Pet: Pet Penguin2Cyan (hỗ trợ)") and main.companion != null, "HUD refreshes pet name/role; support pet is present in world")
	saved = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(saved["active_pet"] == "692_PetPenguin2Cyan", "changing active pet immediately updates saved ID")

	print("[v0.8 reload / movement / support passivity]")
	main.in_game = false
	main.queue_free()
	await process_frame
	await process_frame
	await _spawn_main()
	check(main.active_pet_id == "692_PetPenguin2Cyan" and main.companion != null and main.companion.cfg["item_id"] == "692_PetPenguin2Cyan", "reload restores saved active companion from owned inventory")
	main._on_start_pressed()
	await process_frame
	var support_pet: Node2D = main.companion
	support_pet.set_process(false)
	main.player.facing = -1
	support_pet.position = main.player.position + Vector2(-124.0, 0.0)
	support_pet._process(1.0)
	var desired: Vector2 = main.player.position + Vector2(62.0, -4.0)
	check(support_pet.position.distance_to(desired) < 0.01 and support_pet.get_node("OriginalPetIconFrame").flip_h, "companion moves toward behind-flipped-player offset at raw55x3.2 pixels/s and flips original frame")
	var support_enemy := _dummy_enemy()
	support_enemy.position = support_pet.position + Vector2(42.0, 0.0)
	var support_hp: float = support_enemy.hp
	support_pet._attack_cd = 0.0
	support_pet._process(0.016)
	check(support_pet.attack_count == 0 and support_enemy.hp == support_hp and support_pet.total_damage_dealt == 0.0, "decoded AttackPet=false cyan penguin passes by enemy without inventing an attack")
	main._cycle_pet()
	await process_frame
	check(main.active_pet_id == "" and main.companion == null and main.stats_label.text.contains("Pet: chưa gọi [T]"), "cycling past last owned pet dismisses companion and updates HUD")
	saved = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(saved["active_pet"] == "", "dismissal is persisted as empty active_pet")
	main._cycle_pet()
	await process_frame
	check(main.active_pet_id == "634_Lion" and main.companion != null, "cycling after dismissal resummons first original pet without consuming inventory")

	print("[v0.8 original combat stats / cadence]")
	var fighter: Node2D = main.companion
	fighter.set_process(false)
	# Isolate the manual combat fixture from any wandering world enemies that
	# processed during the preceding frame.
	main.enemies.clear()
	fighter.attack_count = 0
	fighter.total_damage_dealt = 0.0
	fighter._attack_cd = 0.0
	fighter._lunge = 0.0
	main.player.facing = 1
	fighter.position = main.player.position + Vector2(-62.0, -4.0)
	var dummy := _dummy_enemy()
	dummy.position = fighter.position + Vector2(50.0, 0.0)
	var hp0: float = dummy.hp
	fighter._process(0.016)
	check(fighter.attack_count == 1 and is_equal_approx(fighter.total_damage_dealt, 30.0) and is_equal_approx(hp0 - dummy.hp, 30.0), "Lion inside sight-derived reach deals its original UnitAsset damage30 once")
	check(is_equal_approx(fighter._attack_cd, 1.0) and fighter._lunge > 0.0, "original attackSpeed1.0 yields one-second cooldown; lunge visual triggered")
	fighter._process(0.5)
	check(fighter.attack_count == 1 and is_equal_approx(dummy.hp, hp0 - 30.0), "after0.5s still in cooldown, no extra damage")
	fighter._process(0.5001)
	check(fighter.attack_count == 2 and is_equal_approx(fighter.total_damage_dealt, 60.0) and is_equal_approx(dummy.hp, hp0 - 60.0), "second attack lands after full1s, cumulative raw damage60")
	dummy.position = fighter.position + Vector2(300.0, -180.0)
	fighter._attack_cd = 0.0
	fighter._process(0.016)
	check(fighter.attack_count == 2 and is_equal_approx(dummy.hp, hp0 - 60.0), "enemy beyond Lion sight radius2*tileSize is not hit")

	print("[v0.8 reset / invalid saved selection]")
	saved = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	main._on_new_game_pressed()
	await process_frame
	check(main.active_pet_id == "" and main.companion == null and main._owned_pet_ids().is_empty() and main._count_item("634_Lion") == 0, "CHƠI MỚI clears owned/hatched pet inventory, active ID and companion actor")
	check(main.stats_label.text.contains("Pet: chưa gọi [T]"), "new game HUD resets pet status")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main.in_game = false
	main.queue_free()
	await process_frame
	# Invalid saved selection safely degrades to no companion.
	var f := FileAccess.open("user://pixel_survival_godot_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 3, "inventory": {"634_Lion": 1}, "active_pet": "233_PetChick"}))
	f.close()
	await _spawn_main()
	check(main.active_pet_id == "" and main.companion == null and main._count_item("634_Lion") == 1, "saved active pet absent from inventory is cleared without deleting other owned pets")
	main.in_game = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nPET COMPANION RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
