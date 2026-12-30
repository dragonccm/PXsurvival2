extends SceneTree
## v0.11.0: original MP/Stamina input fields + explicit remake bridge,
## actual pet Mana/Stamina recovery, mpUse, dash cost, regen and persistence.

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

func _latest_toast() -> String:
	var n: int = main.toasts_box.get_child_count()
	if n <= 0:
		return ""
	return (main.toasts_box.get_child(n - 1).get_child(0) as Label).text

func _send_key(key: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)

func _clear_targets() -> void:
	main.enemies.clear()
	for r in main.resources:
		if is_instance_valid(r):
			r.position = Vector2(-2000.0, -2000.0)

func _summon(pet_id: String, hp_loss: int = 0, mp_loss: int = 9, st_loss: int = 9) -> Dictionary:
	main._add_item(pet_id, 1)
	main.active_pet_id = pet_id
	main.hp = main.max_hp - hp_loss
	main.mp = maxi(0, main.max_mp - mp_loss)
	main.stamina = maxi(0, main.max_stamina - st_loss)
	return main._spawn_companion()

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	print("[v0.11 original resource inputs / catalog]")
	var cfg: Dictionary = main.resources_data
	var man: Dictionary = cfg.get("races", {}).get("0_ManInSuit", {})
	check(cfg.get("races", {}).size() == 18 and int(man.get("base_hp_raw", 0)) == 5 and int(man.get("base_mp_raw", 0)) == 2 and int(man.get("base_stamina_raw", 0)) == 4, "all18 original races retained; starter ManInSuit raw bases HP5/MP2/Stamina4")
	var base_counts: Dictionary = cfg.get("counts", {})
	check(int(base_counts.get("armor_with_mp_or_stamina_bonus", 0)) == 72 and int(base_counts.get("armor_with_mp_bonus", 0)) == 67 and int(base_counts.get("armor_with_stamina_bonus", 0)) == 25, "89 worn armors:72 carry resource bonuses,67 MP and25 Stamina with20 overlaps")
	var hist: Dictionary = base_counts.get("mp_use_histogram", {})
	var hist_ok := true
	for pair in [[1, 6], [2, 4], [3, 5], [4, 2], [5, 2], [6, 1]]:
		if int(hist.get(str(pair[0]), -1)) != int(pair[1]):
			hist_ok = false
	check(int(base_counts.get("weapons_with_mp_use", 0)) == 20 and int(base_counts.get("mp_use_total", 0)) == 53 and hist.size() == 6 and hist_ok, "20 original weapons have nonzero raw _mpUse; costs1..6 total53 with exact histogram")
	var uses: Dictionary = cfg.get("weapon_mp_use", {})
	check(int(uses.get("102_FireStaff", {}).get("mp_use_raw", 0)) == 1 and int(uses.get("404_RubyStaff2", {}).get("mp_use_raw", 0)) == 6 and int(uses.get("444_IronFist", {}).get("mp_use_raw", 0)) == 1, "FireStaff cost1, RubyStaff2 cost6, IronFist cost1 recovered from raw assets")
	check(not uses.has("83_Plunger") and not uses.has("306_WeakBow") or int(uses.get("306_WeakBow", {}).get("mp_use_raw", 0)) == 0, "starter Plunger and ordinary zero-mpUse weapons stay free")
	var bridge: Dictionary = cfg.get("bridge", {})
	check(int(bridge.get("mp_per_race_point", 0)) == 10 and int(bridge.get("stamina_per_race_point", 0)) == 10 and int(bridge.get("dash_stamina_cost", 0)) == 5 and float(bridge.get("regen_interval_seconds", 0.0)) == 5.0, "explicit bridge tuning: x10 race points, preset scalar, dash5, regen interval5s")

	print("[v0.11 caps, presets, armor, neutral HUD]")
	check(main.max_mp == 27 and main.mp == 27 and main.max_stamina == 54 and main.stamina == 54, "new solo Easy profile: MP27/27 and Stamina54/54 from raw bases x10 x1.35")
	check(main.mp_bar != null and main.stamina_bar != null and main.mp_label.text == "27 / 27" and main.stamina_label.text == "54 / 54" and main.mp_bar.value == 27.0 and main.stamina_bar.max_value == 54.0, "HUD exposes MP/ST bars and exact numeric labels before start")
	main._set_preset("normal", false)
	check(main.max_mp == 20 and main.mp == 20 and main.max_stamina == 40 and main.stamina == 40 and main.mp_label.text == "20 / 20", "Normal preset caps MP20 and Stamina40, refills on full preset recalc")
	main._set_preset("relaxed", false)
	check(main.max_mp == 35 and main.max_stamina == 70 and main.mp == 35 and main.stamina == 70, "Relaxed preset scales both caps by raw-based x1.75 to MP35/ST70")
	main._set_preset("normal", false)
	main.inventory = {"119_SilverArmor": 1}
	main._recalc_stats(true)
	check(main.max_mp == 28 and main.max_stamina == 40 and main.mp == 28 and main.stamina == 40, "original SilverArmor raw _extraMP8 raises Normal cap20→28; zero _extraStam keeps40")
	main.inventory = {"662_SummerTurtle": 1}
	main._recalc_stats(true)
	check(main.max_mp == 20 and main.max_stamina == 53 and main.stamina == 53, "original SummerTurtle raw _extraStam13 raises Normal cap40→53, zero _extraMP keeps20")
	main.inventory = {"688_CNYArmorYellow5": 1}
	main._recalc_stats(true)
	check(main.max_mp == 70 and main.max_stamina == 52 and main.mp == 70 and main.stamina == 52, "highest-resource armor CNYArmorYellow5 adds raw MP50+Stam12: caps70 and52")
	main._set_preset("easy", false)
	check(main.max_mp == 95 and main.max_stamina == 70 and main.mp == 95 and main.stamina == 70, "same armor + Easy scalar rounds(20+50)*1.35→95 and(40+12)*1.35→70")

	print("[v0.11 restore contract / clamping]")
	main._set_preset("normal", false)
	main.inventory = main._default_inventory()
	main._recalc_stats(true)
	main.mp = 15
	check(main.restore_mp(3) == 3 and main.mp == 18 and main.mp_label.text == "18 / 20" and main.mp_bar.value == 18.0, "restore_mp(3) changes15→18 and updates HUD")
	check(main.restore_mp(99) == 2 and main.mp == 20 and main.mp_label.text == "20 / 20", "restore_mp clamps at max and reports actual delta2 from requested99")
	var mp_full: int = main.restore_mp(4)
	check(mp_full == 0 and main.restore_mp(0) == 0 and main.restore_mp(-5) == 0 and main.mp == 20, "full or nonpositive MP restore reports delta0 without changing state")
	main.stamina = 38
	check(main.restore_stamina(1) == 1 and main.stamina == 39 and main.stamina_label.text == "39 / 40", "restore_stamina(1) changes38→39 and updates HUD")
	check(main.restore_stamina(99) == 1 and main.stamina == 40 and main.restore_stamina(2) == 0 and main.restore_stamina(-1) == 0, "Stamina restore saturates at40 and reports only actual gain")

	print("[v0.11 original mpUse on real swings]")
	main._on_start_pressed()
	await process_frame
	_clear_targets()
	main.inventory = {"102_FireStaff": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	var mp_before: int = main.mp
	main.try_player_attack()
	check(main.last_attack_mp_spent == 1 and main.mp == mp_before - 1 and main.player.attack_cd > 0.0 and main.mp_label.text == "19 / 20", "successful FireStaff swing spends exact raw mpUse1, starts cooldown and updates HUD19/20")
	main.inventory = {"83_Plunger": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.last_attack_mp_spent == 0 and main.mp == 20, "starter Plunger zero mpUse swings with no MP cost")
	var mapped_ok := true
	var total_cost := 0
	for item_id in uses:
		main.inventory = {str(item_id): 1}
		main._recalc_stats(true)
		main.player.attack_cd = 0.0
		main.try_player_attack()
		var expected := int(uses[item_id]["mp_use_raw"])
		total_cost += expected
		if int(main.last_attack_mp_spent) != expected or main.mp != main.max_mp - expected or main.player.attack_cd <= 0.0:
			mapped_ok = false
			print("    mpUse mismatch ", item_id, " report=", main.last_attack_mp_spent, " mp=", main.mp, "/", main.max_mp)
	check(mapped_ok and total_cost == 53, "all20 native _mpUse weapon IDs equip, swing and deduct their raw cost; observed deductions sum53")
	main.inventory = {"404_RubyStaff2": 1}
	main._recalc_stats(true)
	main.mp = 5
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.last_attack_mp_spent == 0 and main.mp == 5 and main.player.attack_cd > 0.0, "RubyStaff2 cost6 with only5MP still swings, spends0 and never goes negative; native exhaustion behavior remains open")
	main.mp = 6
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(main.last_attack_mp_spent == 6 and main.mp == 0 and main.mp_label.text == "0 / 20", "RubyStaff2 exact-threshold6MP is spent to0; later repair comes from regen/pets")

	print("[v0.11 native-guided regeneration bridge]")
	main.inventory = main._default_inventory()
	main._recalc_stats(true)
	main.mp = 10
	main.stamina = 10
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(4.99)
	check(main.mp == 10 and main.stamina == 10 and main._resource_regen_elapsed > 4.98, "before5 seconds neither resource changes")
	main._tick_resource_regen(0.02)
	check(main.mp == 11 and main.stamina == 11 and main.mp_label.text == "11 / 20" and main.stamina_label.text == "11 / 40", "+1 MP and+1 Stamina at the first five-second tick, HUD reflects both")
	main._tick_resource_regen(12.0)
	check(main.mp == 13 and main.stamina == 13 and main._resource_regen_elapsed > 1.99 and main._resource_regen_elapsed < 2.03, "12 more seconds process two missing-resource ticks and retain remainder")
	main.mp = 20
	main.stamina = 39
	main._resource_regen_elapsed = 0.0
	main._tick_resource_regen(5.0)
	check(main.mp == 20 and main.stamina == 40, "tick does not exceed cap; full MP remains20 while missing ST gains1")
	main._tick_resource_regen(5.0)
	check(main.mp == 20 and main.stamina == 40 and main._resource_regen_elapsed < 0.001, "tick at both caps is a no-op and consumes its interval")

	print("[v0.11 dash Stamina cost / real Shift gate]")
	main.mp = 20
	main.stamina = 40
	main._resource_regen_elapsed = 0.0
	main.player.dash_cd = 0.0
	main.player.dash_time = 0.0
	main.stamina = 4
	var blocked_x: float = main.player.position.x
	_send_key(KEY_SHIFT, true)
	await create_timer(0.10).timeout
	_send_key(KEY_SHIFT, false)
	await process_frame
	await create_timer(0.08).timeout
	check(main.player.dash_cd <= 0.0 and main.player.dash_time <= 0.0 and absf(main.player.position.x - blocked_x) < 0.2 and main.stamina == 4, "real Shift with4ST does not start dash, preserves stamina and cooldown")
	main.stamina = 5
	main.player.dash_cd = 0.0
	main.player.dash_time = 0.0
	main.player.facing = -1
	main.player.sprite.flip_h = true
	var start_x: float = main.player.position.x
	_send_key(KEY_SHIFT, true)
	await create_timer(0.10).timeout
	_send_key(KEY_SHIFT, false)
	print("    dash diagnostic cd=", main.player.dash_cd, " time=", main.player.dash_time, " pos=", main.player.position.x, " start=", start_x, " stamina=", main.stamina, " spent=", main.last_dash_stamina_spent, " label=", main.stamina_label.text)
	check(main.player.dash_cd > 0.0 and main.player.position.x < start_x - 20.0 and main.stamina == 0 and main.last_dash_stamina_spent == 5 and main.stamina_label.text == "0 / 40", "real Shift with5ST starts fast dash, spends5 to0 and updates HUD0/40")
	await create_timer(0.22).timeout
	main.on_player_dash()
	check(main.stamina == 0 and main.last_dash_stamina_spent == 0, "direct spend at0ST clamps and reports actual0")

	print("[v0.11 all decoded ManaPet / StaminaPet actual recovery]")
	main._on_new_game_pressed()
	await process_frame
	main.current_overlay = ""
	main.in_game = true
	var pd: Dictionary = main.pets_data
	var checked_mana := 0
	var checked_st := 0
	var total_mana := 0
	var total_st := 0
	var resource_pets_ok := true
	for id in pd:
		var pet: Dictionary = pd[id]
		if not bool(pet.get("component_known", false)):
			continue
		var wants_mana: bool = bool(pet.get("mana_pet", false))
		var wants_st: bool = bool(pet.get("stamina_pet", false))
		if not wants_mana and not wants_st:
			continue
		checked_mana += int(wants_mana)
		checked_st += int(wants_st)
		var amount := int(round(float(pet["max_hp"])))
		var rep: Dictionary = _summon(str(id), 0, 9, 9)
		var em := amount if wants_mana else 0
		var es := amount if wants_st else 0
		total_mana += em
		total_st += es
		if not bool(rep["summoned"]) or int(rep["mp_requested"]) != em or int(rep["mp_restored"]) != em or int(rep["stamina_requested"]) != es or int(rep["stamina_restored"]) != es or main.mp != main.max_mp - 9 + em or main.stamina != main.max_stamina - 9 + es:
			resource_pets_ok = false
			print("    mismatch ", id, " ", rep, " mp=", main.mp, " st=", main.stamina)
		if main.mp_label.text != "%d / %d" % [main.mp, main.max_mp] or main.stamina_label.text != "%d / %d" % [main.stamina, main.max_stamina]:
			resource_pets_ok = false
			print("    HUD mismatch ", id)
	check(resource_pets_ok and checked_mana == 16 and checked_st == 16, "16 ManaPet and16 StaminaPet decoded known components: every pet restores exactly its raw maxHP amount only on its own true flags and updates HUD")
	check(total_mana == 42 and total_st == 42 and checked_mana + checked_st == 32, "both recovery sets total42 points:10 pets×2,+2×3,+4×4;32 flag-calls across distinct sets")
	check(bool(pd["692_PetPenguin2Green"]["mana_pet"]) and not bool(pd["692_PetPenguin2Green"]["stamina_pet"]) and bool(pd["692_PetPenguin2Cyan"]["stamina_pet"]) and not bool(pd["692_PetPenguin2Cyan"]["mana_pet"]), "green/yellow-family variants stay distinct: Penguin2Green only Mana, Penguin2Cyan only Stamina per decoded flags")
	# Red penguins were the v0.9 mystery: now their Mana+Stamina requests visibly restore both.
	var red: Dictionary = _summon("692_PetPenguinRed", 0, 9, 9)
	check(int(red["mp_requested"]) == 4 and int(red["mp_restored"]) == 4 and int(red["stamina_requested"]) == 4 and int(red["stamina_restored"]) == 4, "red penguin raw maxHP4 Mana+Stamina flags now restore+4 MP and+4 ST, HP remains full")
	# Known non-support attacker and all unknown flags stay untouched.
	main.hp = main.max_hp
	main.mp = main.max_mp - 5
	main.stamina = main.max_stamina - 5
	main._add_item("634_Lion", 1)
	main.active_pet_id = "634_Lion"
	var plain: Dictionary = main._spawn_companion()
	check(int(plain["mp_requested"]) == 0 and int(plain["mp_restored"]) == 0 and int(plain["stamina_requested"]) == 0 and int(plain["stamina_restored"]) == 0 and main.mp == main.max_mp - 5 and main.stamina == main.max_stamina - 5, "known plain Lion attacker has no resource flags: no guessed MP/ST restore")
	var unknown_ok := true
	var unknown_count := 0
	for id in pd:
		var pet: Dictionary = pd[id]
		if bool(pet.get("component_known", false)):
			continue
		unknown_count += 1
		var rep2: Dictionary = _summon(str(id), 0, 5, 5)
		if int(rep2["mp_requested"]) != 0 or int(rep2["mp_restored"]) != 0 or int(rep2["stamina_requested"]) != 0 or int(rep2["stamina_restored"]) != 0 or main.mp != main.max_mp - 5 or main.stamina != main.max_stamina - 5:
			unknown_ok = false
			print("    guessed unknown resource ", id, " ", rep2)
	check(unknown_ok and unknown_count == 47, "all47 unknown-flag pets spawn but leave both MP and Stamina unchanged; no guesses from descriptions")
	main.mp = main.max_mp - 1
	main.stamina = main.max_stamina - 1
	main.hp = main.max_hp - 1
	main._add_item("634_LionB", 1)
	main.active_pet_id = "634_LionB"
	var capped: Dictionary = main._spawn_companion()
	check(int(capped["mp_requested"]) == 2 and int(capped["mp_restored"]) == 1 and int(capped["stamina_requested"]) == 2 and int(capped["stamina_restored"]) == 1 and main.mp == main.max_mp and main.stamina == main.max_stamina and main.hp == main.max_hp and int(capped["hp_restored"]) == 1, "LionB native request2 on each missing1 restores actual+1 HP/+1 MP/+1 ST and clamps all three at cap")
	var full: Dictionary = main._spawn_companion()
	check(int(full["mp_restored"]) == 0 and int(full["stamina_restored"]) == 0 and int(full["hp_restored"]) == 0, "full resources keep requested2 recorded but all actual deltas0")

	print("[v0.11 T-cycle toast / restart / dismiss]")
	main._on_new_game_pressed()
	await process_frame
	main.current_overlay = ""
	main.in_game = true
	main._add_item("634_LionB", 1)
	main.hp = main.max_hp - 5
	main.mp = main.max_mp - 5
	main.stamina = main.max_stamina - 5
	main._cycle_pet()
	var toast1 := _latest_toast()
	check(main.active_pet_id == "634_LionB" and main.hp == main.max_hp - 3 and main.mp == main.max_mp - 3 and main.stamina == main.max_stamina - 3 and toast1 == "Đã gọi pet: Lion B  •  Hồi +2 HP  •  Hồi +2 MP  •  Hồi +2 ST", "real T-cycle summon shows actual +2 HP/+2 MP/+2 ST in one Vietnamese toast")
	main._cycle_pet()
	check(main.active_pet_id == "" and main.mp == main.max_mp - 3 and main.stamina == main.max_stamina - 3, "dismissing last pet restores neither resource")
	# Restore stamina only by spending again after summon; missing mana stays.
	main._cycle_pet()
	check(main.active_pet_id == "634_LionB" and main.hp == main.max_hp - 1 and main.mp == main.max_mp - 1 and main.stamina == main.max_stamina - 1, "resummon creates new pet-start recovery round: +2 clamped to actual+1 each")
	main._cycle_pet()
	main.hp = main.max_hp
	main.mp = main.max_mp
	main.stamina = main.max_stamina
	main._cycle_pet()
	var toast_full := _latest_toast()
	check(main.active_pet_id == "634_LionB" and not toast_full.contains("Hồi +"), "summon at full HP/MP/ST reports no fake recovery suffix")
	# Player defeat is an explicit remake reset, like the existing HP reset.
	main.mp = 0
	main.stamina = 0
	main.hp = 1
	main._on_player_death()
	check(main.hp == main.max_hp and main.mp == main.max_mp and main.stamina == main.max_stamina and main.mp_label.text == "%d / %d" % [main.max_mp, main.max_mp], "player defeat returning to town refills HP and both resources; HUD synchronized")

	print("[v0.11 save v3 / startup pet recovery / legacy tolerance]")
	main._on_new_game_pressed()
	await process_frame
	main.current_overlay = ""
	main.in_game = true
	main._add_item("634_LionB", 1)
	main.active_pet_id = "634_LionB"
	main.hp = main.max_hp - 5
	main.mp = main.max_mp - 5
	main.stamina = main.max_stamina - 5
	main.save_state()
	main.in_game = false
	main.save_state()  # no-op after flag is cleared; state below comes from explicit save above
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(int(saved.get("version", 0)) == 3 and int(saved.get("mp", -1)) == main.max_mp - 5 and int(saved.get("stamina", -1)) == main.max_stamina - 5 and int(saved.get("hp", -1)) == main.max_hp - 5, "save v3 persists current mp/stamina/hp alongside active LionB")
	main.queue_free()
	await process_frame
	await process_frame
	await _spawn_main()
	check(main.active_pet_id == "634_LionB" and main.hp == main.max_hp - 3 and main.mp == main.max_mp - 3 and main.stamina == main.max_stamina - 3, "reload loads deficits then auto-summon LionB restores2 HP,2 MP and2 ST")
	check(main.mp_label.text == "%d / %d" % [main.max_mp - 3, main.max_mp] and main.stamina_label.text == "%d / %d" % [main.max_stamina - 3, main.max_stamina], "restored MP/ST are rendered in HUD before pressing start")
	# Remove the new fields to emulate a pre-v0.11 save; HP/pet behavior still loads.
	var legacy: Dictionary = saved.duplicate(true)
	legacy.erase("mp")
	legacy.erase("stamina")
	main.in_game = false
	main.queue_free()
	await process_frame
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	await _spawn_main()
	check(main.mp == main.max_mp and main.stamina == main.max_stamina and main.hp == main.max_hp - 3, "save from v0.9/v0.10 missing resource keys defaults both to full; legacy HP recovery still applies")
	main.in_game = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nRESOURCE SUPPORT RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
