extends SceneTree
## v0.4.0: original ItemAsset values are the active gameplay base data.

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

func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var items: Dictionary = main.items_data
	var recipes: Array = main.recipes_data
	print("[v0.4 native runtime inventory]")
	check(items.size() == 1003 and recipes.size() == 218, "1003 ItemAssets and 218 ReceipesAssets loaded into active tables")
	var kinds := {}
	var classes := {}
	for id in items:
		var r: Dictionary = items[id]
		kinds[r["kind"]] = int(kinds.get(r["kind"], 0)) + 1
		classes[r["native_class"]] = int(classes.get(r["native_class"], 0)) + 1
	check(kinds.get("weapon", 0) == 202 and kinds.get("armor", 0) == 89, "native get_Weapon gives 202 weapons and get_Body gives 89 armors")
	check(kinds.get("tool_axe", 0) == 11 and kinds.get("tool_pick", 0) == 9, "tool enum split: 11 axes and 9 picks")
	check(kinds.get("consumable", 0) == 21 and kinds.get("material", 0) == 671, "21 Food consumables and 671 non-combat/non-equipped assets")
	check(classes.get("Hat", 0) == 116 and classes.get("Shield", 0) == 110 and classes.get("Ring", 0) == 67, "get_Hat=116, get_Shield=110 and ring accessors retained in native_class")
	check(classes.get("Egg", 0) == 15 and classes.get("Trap", 0) == 24 and classes.get("TreasureChest", 0) == 3, "native special classes: 15 Eggs, 24 Traps, 3 TreasureChests")
	var common := true
	for id in items:
		var r: Dictionary = items[id]
		if str(r["icon"]) != "" and not str(r["icon"]).begins_with("res://assets/extracted/sprites/"):
			common = false
		if str(r["kind"]) == "weapon" and (int(r["damage"]) < 0 or int(r["damage"]) > int(r["max_damage"])):
			common = false
	check(common, "every icon references an extracted original sprite; weapon minimum never exceeds maximum")
	var plunger: Dictionary = items["83_Plunger"]
	check(plunger["native_class"] == "Weapon" and int(plunger["damage"]) == 4 and int(plunger["damage"]) == int(plunger["max_damage"]), "Plunger: native weapon minimum damage 4")
	check(is_equal_approx(float(plunger["weapon_speed"]), 0.4000000059604645), "Plunger: preserved float32 weapon speed from ItemAsset+0x2FC")
	var axe: Dictionary = items["WoodAxe"]
	check(axe["native_class"] == "Tool" and int(axe["gather"]) == 5 and int(axe["tool_level"]) == 0, "WoodAxe: Tool, toolDamage 5, toolLevel 0")
	var iron: Dictionary = items["117_IronArmor"]
	check(iron["native_class"] == "Body" and int(iron["extra_hp"]) == 8 and int(iron["defense"]) == 4, "IronArmor: Body with native +HP 8 and +DEF 4")
	var crown: Dictionary = items["100_Crown"]
	check(crown["native_class"] == "Hat" and int(crown["extra_hp"]) == 18 and int(crown["sell_price"]) == 45, "Crown: native Hat classification, +HP 18, sell price 45")
	check(crown["name"] == "Crown" and int(crown["original_id"]) == 969275, "Crown: localized title plus decrypted original instance id")
	check(int(items["304_Apple"]["heal"]) == 5 and int(items["304_Apple"]["energy"]) == 5, "Apple: original Food raw values HP 5, energy 5")
	check(int(items["16_Potion"]["heal"]) == 3 and int(items["18_PotionBig"]["heal"]) == 25, "Potions: raw food HP values 3 and 25; not legacy curated +30/+90")
	check(items["Wood"]["kind"] == "material" and int(items["Wood"]["stack_size"]) == 99, "Wood: original material key and stack size 99")
	print("[v0.4 original recipes and referential integrity]")
	var bad_refs := 0
	var timed := 0
	var durations := []
	for r in recipes:
		if not items.has(str(r["result"])):
			bad_refs += 1
		for id in r["cost"]:
			if not items.has(str(id)) or int(r["cost"][id]) <= 0:
				bad_refs += 1
		if int(r["duration"]) > 0:
			timed += 1
			durations.append(int(r["duration"]))
	check(bad_refs == 0, "all 218 products and every ingredient resolve to active original ItemAssets with positive cost")
	check(timed == 15 and durations.has(600) and durations.has(3600), "15 timed recipes retain original durations including 600s and 3600s")
	var wood: Dictionary = {}
	var grad: Dictionary = {}
	for r in recipes:
		if r["id"] == "Craft_Armor_WoodenArmor": wood = r
		if r["id"] == "Craft_Weapon_Gradius": grad = r
	check(int(wood["cost"].get("Wood", 0)) == 50 and wood["result"] == "WoodArmor", "WoodArmor product: 50 Wood")
	check(int(grad["cost"].get("Copper", 0)) == 15 and int(grad["cost"].get("Rock", 0)) == 25, "Gradius product: 15 Copper + 25 Rock")
	var ids_ok := true
	var resource_defs: Dictionary = main._resource_defs()
	for rid in resource_defs:
		if not items.has(str(resource_defs[rid]["item"])):
			ids_ok = false
	for e in main.enemies_data.values():
		if str(e.get("drop", "")) != "" and not items.has(str(e["drop"])):
			ids_ok = false
	check(ids_ok, "all resource-node yields and enemy drops resolve to original item IDs")
	check(main.START_INVENTORY == {"83_Plunger": 1, "WoodAxe": 1, "WoodPick": 1}, "active starter inventory matches 0_ManInSuit race loadout")
	check(main.equipped["weapon"]["native_class"] == "Weapon" and main.equipped["armor"].is_empty(), "starter weapon resolves; no fabricated armor")
	check(int(main.player_damage) == 5 and int(main.max_hp) == 162, "solo easy modifier layers over original base stats: damage 4 -> 5, legacy HP 120 -> 162")
	print("\nORIGINAL RUNTIME RESULT: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
