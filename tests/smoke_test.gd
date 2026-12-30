extends SceneTree
## Headless gameplay contract test. Run with:
##   godot --headless --path PixelSurvivalGodot --script res://tests/smoke_test.gd

var passed := 0
var failed := 0
var main: Node


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  PASS  ", label)
	else:
		failed += 1
		print("  FAIL  ", label)


func _run() -> void:
	# Start from a clean user save in the isolated GODOT user home.
	var abs_save := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	print("[1] Data & startup")
	check(main.items_data.size() == 1003, "1.003 original ItemAsset definitions drive the active inventory")
	check(main.recipes_data.size() == 218, "218 original crafting/hatching recipes are active")
	check(main.zones_data.size() == 24, "all 24 source zone records available")
	var kind_count := {}
	for z in main.zones_data:
		kind_count[z["kind"]] = int(kind_count.get(z["kind"], 0)) + 1
	check(kind_count.get("town", 0) == 1 and kind_count.get("explore", 0) == 14 and kind_count.get("arena", 0) == 8 and kind_count.get("survival", 0) == 1, "zone flags: 1 town + 14 explore + 8 arena + 1 survival")
	check(main.current_overlay == "start" and not main.in_game and paused, "start overlay shown and game pauses")
	check(main.preset_id == "easy", "new game defaults to solo-friendly preset")
	check(main.max_hp == 162 and main.player_damage == 5, "easy mod: legacy 120 base HP, original Plunger damage 4 * 1.25")
	check(main.start_preset_buttons.size() == 3, "three selectable difficulty buttons")

	print("[2] Start and presets")
	main._on_start_pressed()
	await process_frame
	check(main.in_game and main.can_control() and not paused, "start button enters live single-player game")
	main._set_preset("normal", false)
	check(main.max_hp == 120 and main.player_damage == 4, "normal preset uses original Plunger damage 4 on legacy 120 HP base")
	main._set_preset("relaxed", false)
	check(main.max_hp == 210 and main.player_damage == 6, "relaxed mod: 175% HP and original damage 4 * 1.60")
	main._set_preset("easy", false)
	check(main.hp == main.max_hp and main.hp == 162, "switching preset refills and updates HP")

	print("[3] Gathering, crafting and equipment")
	check(main._count_item("83_Plunger") == 1 and main._count_item("WoodAxe") == 1 and main._count_item("WoodPick") == 1, "ManInSuit starts with original Plunger, WoodAxe and WoodPick")
	main._add_item("Wood", 38)
	main._craft("Craft_Armor_WoodenArmor")
	check(main._count_item("Wood") == 0 and main._count_item("WoodArmor") == 1, "original WoodArmor recipe: 50 Wood, discounted to 38 by easy mod")
	check(int(main.equipped["armor"].get("extra_hp", 0)) == 2 and int(main.equipped["armor"].get("defense", 0)) == 2, "WoodArmor uses native +HP 2, +DEF 2")
	check(main.max_hp == 165, "armor feeds legacy HP formula: round((120 + 2) * 1.35)")
	main._add_item("Copper", 12)
	main._add_item("Rock", 19)
	main._craft("Craft_Weapon_Gradius")
	check(main._count_item("46_Gradius") == 1 and main._count_item("Copper") == 0 and main._count_item("Rock") == 0, "original Gradius recipe: 15 Copper + 25 Rock, easy discounted to 12 + 19")
	check(str(main.equipped["weapon"]["_id"]) == "46_Gradius", "higher native base damage auto-equips original Gradius")
	check(main.player_damage == 6, "Gradius min damage 5 replaces Plunger 4; easy mod rounds 6.25 to 6")
	main._set_preset("relaxed", false)
	var cost: Dictionary = main._adjusted_cost({"cost": {"Iron": 4, "39_Leather": 2, "130_Coal": 2}})
	check(int(cost["Iron"]) == 2 and int(cost["39_Leather"]) == 1 and int(cost["130_Coal"]) == 1, "relaxed mod halves original costs with ceiling")
	main._set_preset("easy", false)
	main._add_item("130_Coal", 1)
	main._add_item("Copper", 2)
	main._craft("Craft_Trap_BellBomb")
	check(main._count_item("67_BellBomb") == 1 and main._count_item("130_Coal") == 0 and main._count_item("Copper") == 0, "original BellBomb recipe consumes Coal 1 + Copper 2")

	print("[4] Resource nodes and loot")
	var tree_node = null
	for r in main.resources:
		if is_instance_valid(r) and r.item_id == "Wood":
			tree_node = r
			break
	check(tree_node != null, "exploration zone spawns Wood trees")
	check(main._gather_damage(tree_node) == 5.0, "native WoodAxe toolDamage is 5")
	var pickups_before: int = main.pickups.size()
	tree_node.hit(tree_node.max_hp)
	check(not tree_node.active and not tree_node.visible, "depleted tree becomes inactive and hidden")
	check(main.pickups.size() > pickups_before, "depleted resource spawns a loot pickup")
	var wood_before: int = main._count_item("Wood")
	main.collect_pickup("Wood", 2)
	check(main._count_item("Wood") == wood_before + 2, "collect_pickup adds to shared inventory")
	# Auto-magnet is exercised with a pickup spawned directly at the hero.
	# Clear the resource drop first so a second, randomly spawned apple (from the
	# tree's bonus roll) cannot make the inventory assertion flaky.
	for p in main.pickups:
		if is_instance_valid(p):
			p.queue_free()
	main.pickups.clear()
	await process_frame
	var apple_before_magnet: int = main._count_item("304_Apple")
	main._spawn_pickup("304_Apple", 1, main.player.position)
	await create_timer(0.9).timeout
	check(main._count_item("304_Apple") == apple_before_magnet + 1, "nearby loot flies to the solo hero and is collected")

	print("[5] Combat, rewards and XP")
	var slime = main._spawn_enemy("slime")
	check(slime != null and slime.hp == slime.max_hp, "enemy spawned with scaled full HP")
	var expected_slime_hp := int(round(36.0 * 0.65))
	check(int(slime.max_hp) == expected_slime_hp, "easy Slime HP = round(36 * 0.65)")
	slime.position.x = main.player.position.x + 62.0
	slime._physics_process(0.016)  # establish valid y/position state via normal tick
	slime.position.x = main.player.position.x + 62.0
	main.player.facing = 1
	main.player.attack_cd = 0.0
	var coins_before: int = main.coins
	var xp_before: int = main.xp
	var hp_before: float = slime.hp
	main.try_player_attack()
	check(slime.hp < hp_before, "melee arc in facing direction damages nearby enemy")
	check(main.player.attack_cd > 0.0, "attack cooldown prevents infinite same-frame hits")
	if is_instance_valid(slime) and not slime.dead:
		slime.hp = 1.0
		main.player.attack_cd = 0.0
		main.try_player_attack()
	await process_frame
	check(not main.enemies.has(slime), "lethal swing removes enemy from active list")
	check(main.coins > coins_before and (main.xp > xp_before or main.level > 1), "kill awards coins and XP")

	print("[6] Damage, armor and death safety")
	main._add_item("117_IronArmor", 1)
	main._recalc_stats(true)
	check(str(main.equipped["armor"].get("_id", "")) == "117_IronArmor", "original Iron Armor auto-equips over WoodArmor")
	var hp_after_armor_before_hit: int = main.hp
	check(main.player_defense == 4 and main.max_hp == 173 and hp_after_armor_before_hit == main.max_hp, "native IronArmor +HP 8 / DEF 4; easy HP = round((120+8)*1.35)=173")
	main.damage_player(50.0)
	check(main.hp < hp_after_armor_before_hit, "enemy-scale damage reduces HP after defense mitigation")
	main.coins = 100
	main.hp = 1
	main.player.dash_time = 0.0
	var easy_coins: int = main.coins
	main.damage_player(9999.0)
	check(str(main.zone["kind"]) == "town" and main.hp == main.max_hp and main.coins == easy_coins, "easy death respawns in town without coin loss")
	check(main._count_item("WoodAxe") == 1 and main._count_item("117_IronArmor") == 1, "death keeps equipment and inventory")

	print("[7] All three modes and boss victory")
	var arena_idx: int = main._zone_index_by_source(3)
	main._travel_to(arena_idx)
	check(str(main.zone["kind"]) == "arena", "travel enters Grassland Arena")
	main._spawn_boss()
	await process_frame
	check(main.boss_enemy != null and bool(main.boss_enemy.is_boss), "arena boss spawns as a boss actor")
	var gems_before: int = main._count_item("122_Gem")
	main.coins = 100
	# Make the hit large enough to kill through any possible scaling.
	main.boss_enemy.take_damage(999999.0, 1)
	await process_frame
	check(main.current_overlay == "result" and main.result_overlay.visible, "killing arena boss opens victory result and pauses")
	check(main._count_item("122_Gem") > gems_before and main.coins > 100, "arena win grants coins + original Gem item")
	main._on_result_continue()
	await process_frame
	check(not paused and main.current_overlay == "", "result Continue resumes play")
	var explore_idx: int = main._zone_index_by_source(0)
	main._travel_to(explore_idx)
	main._spawn_boss()
	await process_frame
	main.boss_enemy.take_damage(999999.0, 1)
	await process_frame
	check(main.cleared.has(str(main.zone["id"])), "exploration boss first clear is saved in completion flags")
	main._on_result_continue()
	var surv_idx: int = main._zone_index_by_source(4)
	main._travel_to(surv_idx)
	check(str(main.zone["kind"]) == "survival" and main.day == 1, "Survival Grasslands starts at day 1")
	main.day = 39
	main.day_timer = 0.005
	main._process_survival(0.01)
	await process_frame
	check(main.cleared.has("survival39") and main.current_overlay == "result", "completing day 39 unlocks survival victory")
	main._on_result_continue()

	print("[8] Persistence and menu controls")
	var expected_wood: int = main._count_item("Wood") + 7
	main._add_item("Wood", 7)
	main.save_state()
	check(FileAccess.file_exists("user://pixel_survival_godot_save.json"), "save writes to user://")
	var f := FileAccess.open("user://pixel_survival_godot_save.json", FileAccess.READ)
	var saved: Dictionary = JSON.parse_string(f.get_as_text())
	check(int(saved["inventory"].get("Wood", 0)) == expected_wood and str(saved["preset"]) == "easy", "save contains original IDs and selected difficulty")
	main._toggle_map()
	await process_frame
	check(main.current_overlay == "map" and paused and main.map_rows_box.get_child_count() >= 24, "map lists all 24 zones plus section headers")
	main._on_close_overlay()
	await process_frame
	if paused:
		print("  DEBUG after close: overlay=", main.current_overlay, " tree.paused=", main.get_tree().paused, " in_game=", main.in_game, " map_visible=", main.map_overlay.visible)
	check(not paused, "closing map resumes")
	main._toggle_craft()
	await process_frame
	if main.current_overlay != "craft" or main.recipe_box.get_child_count() != 218:
		print("  DEBUG craft: overlay=", main.current_overlay, " paused=", paused, " recipes=", main.recipe_box.get_child_count())
	check(main.current_overlay == "craft" and paused and main.recipe_box.get_child_count() == 218, "crafting overlay shows all 218 original recipes")
	main._on_close_overlay()
	await process_frame

	print("\nRESULT: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	await process_frame
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://pixel_survival_godot_save.json"))
	quit(0 if failed == 0 else 1)
