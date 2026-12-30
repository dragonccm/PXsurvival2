extends SceneTree
## Contract test for the APK 1.99969 data packaged in v0.3.
## Run: godot --headless --path PixelSurvivalGodot --script res://tests/original_catalog_test.gd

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

func by_asset(rows: Array, asset: String) -> Dictionary:
	for r in rows:
		if str(r.get("asset", "")) == asset:
			return r
	return {}

func near(actual: float, expected: float, epsilon: float = 0.0001) -> bool:
	return absf(actual - expected) <= epsilon

func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var d: Dictionary = main.original_archive.data
	var items: Array = d["items_full"]
	var units: Array = d["units_full"]
	print("[1] Authentic APK catalogs")
	check(items.size() == 1003, "1.003 original ItemAsset definitions")
	check(units.size() == 208, "208 original UnitAsset definitions")
	check(d["crafting_original"].size() == 218, "218 ReceipesAsset definitions")
	check(d["plant_recipes"].size() == 3, "3 separate PlantRecipeAsset definitions")
	check(d["combine_recipes"].size() == 141, "141 secret combine recipes")
	check(d["quests_original"].size() == 79, "79 original quest definitions")
	check(d["races_original"].size() == 18, "18 original starting races")
	check(d["spawn_lists"].size() == 60, "60 original spawn lists")
	check(d["drop_lists"].size() == 48, "48 original drop lists")
	check(d["zones_original"].size() == 24, "24 original zone assets")
	check(d["iap_original"].size() == 131, "131 original IAP offers")
	check(d["audio_manifest"].size() == 51, "51 original AudioClip exports indexed")
	check(main.original_archive.localization.size() == 1009, "1.009 English localization terms loaded")

	print("[2] Obscured value decoding / independent known values")
	var crown := by_asset(items, "100_Crown")
	check(int(crown.get("_id", 0)) == 969275 and int(crown.get("_extraHP", 0)) == 18, "Crown: decoded ID 969275 and +18 HP")
	check(int(crown.get("_buyPrice", 0)) == 450 and int(crown.get("_sellPrice", 0)) == 45, "Crown: buy 450 / sell 45")
	var laser := by_asset(items, "101_LaserGun")
	check(int(laser.get("_minDamage", 0)) == 2 and near(float(laser.get("_weaponSpeed", 0)), 0.6), "Laser Gun: damage 2 and weapon speed 0.6")
	var sword := by_asset(items, "WoodSword")
	check(int(sword.get("_minDamage", 0)) == 3 and int(sword.get("_maxDamage", 0)) == 3 and near(float(sword.get("_weaponSpeed", 0)), 0.45), "WoodSword: damage 3, speed 0.45")
	var beetle := by_asset(units, "Arena1_Beatle")
	check(int(beetle.get("_maxHp", 0)) == 50 and int(beetle.get("_damage", 0)) == 2 and int(beetle.get("_moveSpeed", 0)) == 45, "Arena1_Beatle: HP 50 / damage 2 / move speed 45")
	check(not bool(beetle.get("_boss", true)) and not bool(beetle.get("_air", true)) and near(float(beetle.get("_sightRange", 0)), 25.0), "Arena1_Beatle: normal ground unit, sight 25")
	var dino := by_asset(units, "Arena1_Boss_Dino")
	check(int(dino.get("_maxHp", 0)) == 1004 and bool(dino.get("_boss", false)) and bool(dino.get("_canJump", false)), "Arena1_Boss_Dino: HP 1004, boss, can jump")
	var boss_count := 0
	var flying_count := 0
	for u in units:
		if bool(u.get("_boss", false)):
			boss_count += 1
		if bool(u.get("_air", false)):
			flying_count += 1
	check(boss_count == 35 and flying_count == 39, "Unit flags: 35 bosses and 39 airborne units")

	print("[3] Joined PPtr references")
	var errors := 0
	for r in d["crafting_original"]:
		if r.get("productAsset") == null or str(r["productAsset"].get("name", "")) == "":
			errors += 1
		for ing in r.get("receipes", []):
			if ing.get("itemAsset") == null or str(ing["itemAsset"].get("name", "")) == "":
				errors += 1
	for r in d["combine_recipes"]:
		for key in ["item1", "item2", "product"]:
			if r.get(key) == null or str(r[key].get("name", "")) == "":
				errors += 1
	check(errors == 0, "Bench ingredients/products and combine components resolve to original asset names")
	var plant_times: Array = []
	for r in d["plant_recipes"]:
		plant_times.append(int(r.get("_duration", 0)))
	plant_times.sort()
	check(plant_times == [360, 3600, 10800], "Plant timers: 6 min, 60 min, 180 min")

	print("[4] Full art/audio payload")
	var icons_ok := 0
	var missing_icon := 0
	for r in items:
		if str(r.get("_icon_res", "")) == "":
			missing_icon += 1
		elif ResourceLoader.exists(str(r["_icon_res"])):
			icons_ok += 1
	check(icons_ok == 1002 and missing_icon == 1, "1.002 item icons resolve to imported original sprites; 20_None has no sprite")
	var icon: Texture2D = load(str(crown["_icon_res"])) as Texture2D
	check(icon != null and icon.get_width() == 15 and icon.get_height() == 17, "Crown icon loads original 15x17 pixel texture")
	var audio_ok := 0
	for a in d["audio_manifest"]:
		if ResourceLoader.exists(str(a["res"])) and (load(str(a["res"])) as AudioStream) != null:
			audio_ok += 1
	check(audio_ok == 51, "all 51 original WAV clips load as Godot AudioStream")

	print("[5] In-game archive overlay")
	var ar = main.original_archive
	check(not ar.visible and main.current_overlay == "start", "archive hidden on title screen")
	main._on_start_pressed()
	await process_frame
	check(main.btn_archive != null and main.btn_archive.visible, "original archive button exists in gameplay HUD")
	main._toggle_archive()
	await process_frame
	check(main.current_overlay == "archive" and ar.visible and paused, "G opens archive and pauses game")
	check(ar.rows_box.get_child_count() == 24 and ar.filtered.size() == 1003 and ar.total_pages() == 42, "Items tab pages 1.003 records at 24 rows/page")
	ar.search_field.text = "Crown"
	ar._apply_filter()
	check(ar.filtered.size() >= 1 and str(ar.filtered[0]["asset"]) == "100_Crown", "search finds 100_Crown by original asset name")
	ar._set_tab("units")
	check(ar.filtered.size() == 208 and ar.rows_box.get_child_count() == 24, "Units tab exposes 208 authentic unit records")
	ar.search_field.text = "Arena1_Beatle"
	ar._apply_filter()
	check(ar.filtered.size() == 1 and str(ar.filtered[0]["asset"]) == "Arena1_Beatle", "exact unit search finds Arena1_Beatle without its two cousins")
	ar._set_tab("craft")
	check(ar.filtered.size() == 218 and ar.rows_box.get_child_count() == 24, "Craft tab exposes 218 original bench recipes")
	ar._set_tab("combine")
	check(ar.filtered.size() == 141 and ar.rows_box.get_child_count() == 24, "Combine tab exposes 141 original secret recipes")
	ar._set_tab("audio")
	check(ar.filtered.size() == 51 and ar.rows_box.get_child_count() == 24, "Audio tab lists 51 original clips")
	await process_frame
	ar._play_audio(0)
	await process_frame
	check(ar.audio_player.stream != null and ar.audio_player.stream.get_length() > 0.01, "Audio preview loads and starts an original WAV stream")
	ar.next_button.pressed.emit()
	await process_frame
	check(ar.page == 1 and ar.rows_box.get_child_count() == 24, "next-page button advances audio page")
	ar.next_button.pressed.emit()
	await process_frame
	check(ar.page == 2 and ar.rows_box.get_child_count() == 3, "final page contains remaining 3 audio clips")
	ar.stop_audio()
	main._on_close_overlay()
	await process_frame
	check(not ar.visible and main.current_overlay == "" and not paused, "closing archive resumes gameplay and stops audio")

	print("\nRESULT: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
