extends SceneTree
## v0.6.0: original ReceipesAsset._duration now gates the 15 timed recipes.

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

func _hatched_count(recipe_id: String) -> int:
	var total := 0
	for drop in main.egg_hatches_data[recipe_id]["drops"]:
		total += main._count_item(str(drop["item_id"]))
	return total

func _hatched_item_present(recipe_id: String) -> String:
	for drop in main.egg_hatches_data[recipe_id]["drops"]:
		if main._count_item(str(drop["item_id"])) > 0:
			return str(drop["item_id"])
	return ""

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	print("[v0.6 original crafting durations]")
	var timed := 0
	var durations := {}
	for r in main.recipes_data:
		if float(r.get("duration", 0.0)) > 0.0:
			timed += 1
			durations[int(r["duration"])] = true
	check(timed == 15 and main.recipes_data.size() - timed == 203, "218 original recipes split into 15 timed + 203 instant")
	check(durations.has(10) and durations.has(60) and durations.has(600) and durations.has(1200) and durations.has(1500) and durations.has(1800) and durations.has(3600), "all original duration values retained: 10/60/600/1200/1500/1800/3600s")
	check(main.craft_queue.is_empty() and main.craft_queue_box != null and not main.craft_queue_box.visible, "new game starts with an empty hidden queue")
	main._on_start_pressed()
	await process_frame
	main._test_epoch = 1000.0
	# v0.7: the egg is consumed now and a drop from its original hatchList arrives at completion.
	var egg_id := "517_EventBag6CNY"
	var cny_recipe := "EggHatching_EventEgg6CNY"
	var autumn_recipe := "EggHatching_EventEggAutumn"
	main._add_item(egg_id, 3)
	main._craft(cny_recipe)
	check(main._count_item(egg_id) == 2 and _hatched_count(cny_recipe) == 0 and main.craft_queue.size() == 1, "timed craft consumes one egg immediately; only two of three remain and no pet hatches early")
	check(str(main.craft_queue[0]["recipe_id"]) == "EggHatching_EventEgg6CNY" and float(main.craft_queue[0]["ready_at"]) == 1010.0 and int(main.craft_queue[0]["uid"]) == 1, "10s CNY original duration becomes epoch deadline 1010; job uid 1")
	var autumn_id := "668_AutumnEgg"
	main._add_item(autumn_id, 1)
	main._craft(autumn_recipe)
	check(main._count_item(egg_id) == 2 and main._count_item(autumn_id) == 0 and _hatched_count(cny_recipe) == 0 and _hatched_count(autumn_recipe) == 0 and main.craft_queue.size() == 2, "second timed craft consumes original autumn egg and queues independently; no immediate output")
	check(int(main.craft_queue[1]["uid"]) == 2 and float(main.craft_queue[1]["ready_at"]) == 1060.0, "60s autumn job retains FIFO identity and its own 1060 deadline")
	main._test_epoch = 1005.0
	main._toggle_craft()
	await process_frame
	await process_frame
	check(main.current_overlay == "craft" and paused and main.craft_queue_box.visible, "queue panel visible inside paused crafting overlay")
	var queue_text := ""
	for child in main.craft_queue_box.get_children():
		if child is Label:
			queue_text += child.text + "\n"
	var autumn_name := str(main.items_data[autumn_id]["name"])
	check(queue_text.contains("00:00:05") and queue_text.contains("00:00:55") and queue_text.contains(autumn_name), "live countdown shows 5s and 55s remaining while tree is paused")
	check(main._poll_craft_queue() == 0 and _hatched_count(cny_recipe) == 0 and main._count_item(egg_id) == 2 and main.craft_queue.size() == 2, "early poll at t=1005 completes nothing; two eggs remain in bag")
	main._test_epoch = 1009.999
	check(main._poll_craft_queue() == 0 and _hatched_count(cny_recipe) == 0, "deadline is exclusive: t=1009.999 still waits")
	main._test_epoch = 1010.0
	await process_frame
	await process_frame
	check(_hatched_count(cny_recipe) == 1 and main._count_item(egg_id) == 2 and main.craft_queue.size() == 1, "ALWAYS-processing root hatches one CNY reward while crafting overlay keeps world paused; consumed egg is not returned")
	check(str(main.craft_queue[0]["recipe_id"]) == "EggHatching_EventEggAutumn" and int(main.craft_queue[0]["uid"]) == 2, "completion removes only finished CNY job, preserving pending autumn job")
	var first_reward := _hatched_item_present(cny_recipe)
	check(first_reward != "" and main.craft_feedback_label.text.contains("Hoàn tất ấp trứng") and main.craft_feedback_label.text.contains(str(main.items_data[first_reward]["name"])), "completion feedback names the actual hatched original reward")
	check(main._poll_craft_queue() == 0 and _hatched_count(cny_recipe) == 1, "polling completed job again never duplicates reward")
	main._on_close_overlay()
	await process_frame
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(int(saved.get("version", 0)) == 3 and typeof(saved.get("craft_queue")) == TYPE_ARRAY and saved["craft_queue"].size() == 1, "version-3 save persists the remaining pending job")
	check(int(saved["craft_queue"][0]["ready_at"]) == 1060 and str(saved["craft_queue"][0]["recipe_id"]) == "EggHatching_EventEggAutumn", "saved queue keeps original deadline and recipe ID")
	check(int(saved["inventory"].get(egg_id, 0)) == 2 and int(saved["inventory"].get(autumn_id, 0)) == 0 and int(saved["inventory"].get(first_reward, 0)) == 1, "save holds two unconsumed CNY eggs and one hatched reward; autumn is still in progress")
	print("[v0.6 reload / offline progress / new game]")
	var saved_raw := FileAccess.get_file_as_string("user://pixel_survival_godot_save.json")
	main._on_new_game_pressed()
	check(main.craft_queue.is_empty() and main._next_craft_uid == 1 and _hatched_count(cny_recipe) == 0 and _hatched_count(autumn_recipe) == 0 and main._count_item(egg_id) == 0 and main._count_item(autumn_id) == 0, "CHƠI MỚI clears pending queue, UID counter and hatched inventory")
	# Keep the earlier on-disk snapshot for the reload part of this same test.
	var snapshot := FileAccess.open("user://pixel_survival_godot_save.json", FileAccess.WRITE)
	snapshot.store_string(saved_raw)
	snapshot.close()
	main.in_game = false
	main.queue_free()
	await process_frame
	await process_frame
	await _spawn_main()
	await process_frame
	await process_frame
	check(main.craft_queue.is_empty(), "reload collects jobs whose original deadline elapsed when game was closed")
	check(_hatched_count(cny_recipe) == 1 and _hatched_count(autumn_recipe) == 1 and main._count_item(egg_id) == 2 and main._count_item(autumn_id) == 0, "offline elapsed time hatches pending autumn egg exactly once while persisted first CNY reward and two unconsumed eggs remain")
	check(main._next_craft_uid == 3, "reloaded queue restores next UID above persisted entries")
	# Instant recipes still complete in the same call and do not enter the queue.
	main._test_epoch = 2000.0
	main._add_item("Copper", 12)
	main._add_item("Rock", 19)
	main._craft("Craft_Weapon_Gradius")
	check(main._count_item("46_Gradius") == 1 and main.craft_queue.is_empty(), "203 zero-duration recipes stay synchronous and bypass queue")
	main._test_epoch = -1.0
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nCRAFT QUEUE RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
