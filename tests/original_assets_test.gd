extends SceneTree
## Verifies v0.2's central claim with the real runtime: every zone renders an
## original Unity Tilemap PNG, collision uses its extracted occupancy, spawns
## stand on real floors, and the full original sprite extraction is shipped.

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


func _count_png(dir_path: String) -> int:
	var d := DirAccess.open(dir_path)
	if d == null:
		return 0
	var n := 0
	for f in d.get_files():
		if f.to_lower().ends_with(".png"):
			n += 1
	return n


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	print("[A] Extraction inventory shipped in the project")
	check(main.terrain_data["maps"].size() == 24, "24 WorldTile maps extracted from level1")
	check(main.terrain_data["by_zone"].size() == 24, "all 24 source ZoneAssets map to an original Tilemap")
	check(_count_png("res://assets/extracted/maps") == 24, "24 original terrain PNGs present")
	check(_count_png("res://assets/extracted/previews") == 24, "24 original ZoneAsset preview sprites present")
	check(_count_png("res://assets/extracted/sprites") == 2879, "2879 original Sprite PNGs exported from the APK are present")
	var title := load("res://assets/extracted/ui/Title.png") as Texture2D
	var key_art := load("res://assets/extracted/ui/NewBG.png") as Texture2D
	check(title != null and title.get_size() == Vector2(421, 200), "original Title logo is 421x200")
	check(key_art != null and key_art.get_size() == Vector2(774, 435), "original NewBG key art is 774x435")
	var start_bg := main.start_overlay.find_child("OriginalNewBG", true, false) as TextureRect
	var start_logo := main.start_overlay.find_child("OriginalTitleLogo", true, false) as TextureRect
	check(start_bg != null and start_bg.texture == key_art, "start screen displays original NewBG key art")
	check(start_logo != null and start_logo.texture == title, "start screen displays original Title logo")
	var all_previews := true
	for z in main.zones_data:
		if not ResourceLoader.exists("res://assets/extracted/previews/%s.png" % str(z["id"])):
			all_previews = false
	check(all_previews, "world map has an original zoneImage preview for every zone")

	print("[B] All 24 zones: exact map, dimensions, spawn and physics")
	main._on_start_pressed()
	await process_frame
	var zones_ok := 0
	var spawns_ok := 0
	var resources_ok := 0
	var resource_total := 0
	var enemies_ok := 0
	var resource_log: Array[String] = []
	var spawn_log: Array[String] = []
	for i in range(main.zones_data.size()):
		var z: Dictionary = main.zones_data[i]
		var zid := str(z["id"])
		main.enter_zone(i, false)
		await process_frame
		var g: Dictionary = main.terrain_grid
		var expected_name := str(main.terrain_data["by_zone"][zid])
		var size_ok: bool = main.terrain_sprite.texture.get_size() == Vector2(float(int(g["width"])) * 16.0, float(int(g["height"])) * 16.0)
		var dims_ok := is_equal_approx(main.world_width, float(int(g["width"])) * 51.2) and is_equal_approx(main.world_height, float(int(g["height"])) * 51.2)
		if main.current_map_name == expected_name and size_ok and dims_ok and is_equal_approx(main.tile_size, 51.2):
			zones_ok += 1
		else:
			resource_log.append("map mismatch " + zid + " -> " + main.current_map_name)
		var p: Node2D = main.player
		var clear: bool = not p._touches_solid_at(p.position.x, p.position.y)
		var stable: bool = p.on_ground and absf(p.position.y - main.spawn_point.y) < 0.2
		var above_floor := absf(main.floor_surface_below(p.position.x, main.ground_y - 2.0) - main.ground_y) < 0.2
		if clear and stable and above_floor:
			spawns_ok += 1
		else:
			spawn_log.append("%s clear=%s ground=%s dy=%.3f" % [zid, str(clear), str(p.on_ground), p.position.y - main.spawn_point.y])
		for r in main.resources:
			if not is_instance_valid(r) or not r.active:
				continue
			resource_total += 1
			var h := float(r.sprite.texture.get_height()) * float(r.config["scale"])
			var bottom: float = r.position.y + h * 0.5
			var under: float = main.floor_surface_below(r.position.x, bottom - 2.0)
			var inside: bool = main.is_tile_solid(int(floor(r.position.x / main.tile_size)), int(floor((r.position.y + h * 0.5 - 2.0) / main.tile_size)))
			if absf(under - bottom) < 0.2 and not inside:
				resources_ok += 1
			else:
				resource_log.append("%s %s bottom=%.2f floor=%.2f inside=%s" % [zid, r.item_id, bottom, under, str(inside)])
		var enemy: Node2D = main._spawn_enemy("slime")
		if enemy != null:
			var feet: float = enemy.position.y + float(enemy._half_h)
			var surface: float = main.floor_surface_below(enemy.position.x, feet - 2.0)
			if absf(feet - surface) < 0.2:
				enemies_ok += 1
			else:
				spawn_log.append("%s enemy feet=%.2f floor=%.2f" % [zid, feet, surface])
	check(zones_ok == 24, "24/24 zones render their mapped original Tilemap at exact native dimensions x3.2")
	check(spawns_ok == 24, "24/24 original-map spawns have horizontal clearance and rest on real floor")
	check(resource_total > 0 and resources_ok == resource_total, "all %d initial resource nodes stand on walkable Tilemap floors" % resource_total)
	check(enemies_ok == 24, "an original-art enemy spawns at the real floor surface in each of the 24 maps")
	for msg in resource_log:
		print("  INFO  ", msg)
	for msg in spawn_log:
		print("  INFO  ", msg)

	print("\nORIGINAL ASSET RESULT: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	await process_frame
	if FileAccess.file_exists("user://pixel_survival_godot_save.json"):
		DirAccess.remove_absolute(abs_save)
	quit(0 if failed == 0 else 1)
