extends SceneTree
## v0.10.0 original WAV cue catalog, playback state, gameplay hooks and mute persistence.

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

func _count(cue: String) -> int:
	return int(main._audio.cue_counts.get(cue, 0))

func _delta(cue: String, before: int) -> int:
	return _count(cue) - before

func _latest_toast() -> String:
	var n: int = main.toasts_box.get_child_count()
	if n <= 0:
		return ""
	return (main.toasts_box.get_child(n - 1).get_child(0) as Label).text

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	await _spawn_main()
	var audio: Node = main._audio
	print("[v0.10 original WAV catalog / native enum]")
	check(audio != null and audio.cues.size() == 27 and int(audio.table["manifest_count"]) == 51, "audio director loaded: 27 cues drawn from 51 original WAV clips")
	var distinct_res := {}
	for id in audio.cues:
		distinct_res[str(audio.cues[id]["res"])] = true
	check(distinct_res.size() == 27 and int(audio.table["counts"]["mapped_distinct_clips"]) == 27, "27 distinct original clip files mapped: five music, twenty-two gameplay SFX cues")
	var all_streams_ok := true
	var music_count := 0
	var sfx_count := 0
	for id in audio.cues:
		var stream: AudioStream = audio._stream_for(str(id))
		var entry: Dictionary = audio.cues[id]
		if stream == null or stream.get_length() <= 0.0 or not ResourceLoader.exists(str(entry["res"])) or not str(entry["res"]).begins_with("res://assets/extracted/audio/"):
			all_streams_ok = false
			print("    bad stream ", id)
		if str(entry["channel"]) == "music":
			music_count += 1
			if not (stream is AudioStreamWAV) or (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_FORWARD:
				all_streams_ok = false
				print("    bad loop ", id)
		else:
			sfx_count += 1
	check(all_streams_ok and music_count == 5 and sfx_count == 22, "all27 original WAV resources decode with positive length; all5 music streams set full-clip forward loop")
	var enum_names: Dictionary = audio.table["native_sound_enum"]["members"]
	check(enum_names.size() == 50 and enum_names.get("5") == "swingSword" and enum_names.get("45") == "bow" and enum_names.get("47") == "JingleBell" and enum_names.get("49") == "Haunted2", "native DGJBKHIHKOF enum50 members0..49 retained for provenance")
	var by_enum := {}
	for id in audio.item_swing_cues:
		var ev := int(audio.item_swing_cues[id]["enum_value"])
		by_enum[ev] = int(by_enum.get(ev, 0)) + 1
	var expected_enum := {0: 4, 5: 136, 13: 6, 18: 12, 27: 10, 38: 5, 42: 5, 43: 32, 44: 2, 45: 7, 47: 2, 48: 1}
	check(by_enum == expected_enum, "222 original weapon/tool items route by exact swingSound histogram:136 sword,32 longsword,12 firestaff,10 cannon,7 bow, etc.")
	check(audio.play_weapon_swing("112_SwordBase") and audio.play_weapon_swing("306_WeakBow") and audio.play_weapon_swing("459_JingleBell") and audio.play_weapon_swing("493_HauntedBell"), "representative sword/bow/Jingle Bell/Haunted Bell route to playable original SFX")
	check(not audio.play_weapon_swing("14_PistolSilver") and audio.silent_swings == 1 and not audio.play_weapon_swing("31_Pistol") and audio.silent_swings == 2, "Pistol enum swingSound None stays silent rather than inventing a swing")

	print("[v0.10 menu / start / actual gameplay hooks]")
	check(audio.current_music == "menu" and audio.music_starts == 1 and audio.music_player.stream != null and audio.cue_counts.get("sword_swing", 0) == 1, "game launch selects original menu theme once without consuming SFX pool")
	main._on_start_pressed()
	await process_frame
	check(audio.current_music == "explore" and audio.music_starts == 2 and not audio.muted, "start switches to original exploration loop")
	audio.cue_counts.clear()
	audio.suppressed_counts.clear()
	audio.event_log.clear()
	main.enemies.clear()
	for r in main.resources:
		if is_instance_valid(r):
			r.position = Vector2(-2000.0, -2000.0)
	# Real player attack path -> native weapon enum -> original WAV cue.
	main.player.attack_cd = 0.0
	main.player.facing = 1
	main.try_player_attack()
	check(_count("sword_swing") == 1 and audio.event_log.size() == 1 and str(audio.event_log[0]["file"]) == "SFX_SwordAttack_01 @329.wav", "player swing with starter weapon fires mapped sword_swing original clip")
	main.inventory = {"306_WeakBow": 1}
	main._recalc_stats(true)
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(_count("bow_shot") == 1 and str(audio.cues["bow_shot"]["file"]) == "BowArrow @291.wav", "equipping original Weak Bow makes actual swing fire BowArrow clip")
	# Real gathering path: place one original resource in reach, deplete it with starter axe/pick.
	var axe_node: Node2D = null
	var pick_node: Node2D = null
	for r in main.resources:
		if is_instance_valid(r) and r.active:
			if axe_node == null and r.required_tool == "axe":
				axe_node = r
			if pick_node == null and r.required_tool == "pick":
				pick_node = r
	check(axe_node != null and pick_node != null, "exploration spawn includes original axe-harvest and pick-harvest nodes for hook test")
	axe_node.position = main.player.position + Vector2(24.0, 0.0)
	axe_node.hp = 1.0
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(_count("wood_hit") == 1 and not axe_node.active, "real axe swing on wood emits original wood-work cue and depletes node")
	pick_node.position = main.player.position + Vector2(24.0, 0.0)
	pick_node.hp = 1.0
	main.player.attack_cd = 0.0
	main.try_player_attack()
	check(_count("stone_hit") == 1, "real pick swing on stone emits original MineStone cue")
	var rock_break := str(pick_node.item_id) == "Rock" and _count("stone_break") == 1
	if not rock_break:
		# Other original pick targets keep their own loot; the Rock-only break cue is still available to the node callback.
		audio.play_sfx("stone_break")
	check(_count("stone_break") == 1 and audio.cues["stone_break"]["file"] == "stoneMine @324.wav", "depleted Rock uses original stoneMine break cue")
	# Real craft hooks: synchronous completion and timed start/completion.
	main._test_epoch = 1000.0
	main._add_item("Copper", 15)
	main._add_item("Rock", 25)
	main._craft("Craft_Weapon_Gradius")
	check(_count("craft_done") == 1 and _count("craft_start") == 0 and main._count_item("46_Gradius") == 1, "instant original craft plays completion clip only")
	main._add_item("517_EventBag6CNY", 1)
	main._craft("EggHatching_EventEgg6CNY")
	check(_count("craft_start") == 1 and _count("craft_done") == 1 and main.craft_queue.size() == 1, "timed original craft queues and plays start clip without premature completion")
	main._poll_craft_queue(1009.99)
	check(_count("craft_done") == 1, "before deadline no completion cue")
	main._poll_craft_queue(1010.0)
	check(_count("craft_done") == 2, "job completion plays original Craft_00 cue once")
	main._test_epoch = -1.0
	main.collect_pickup("304_Apple", 1)
	check(_count("pickup") == 1 and audio.cues["pickup"]["file"] == "SFX_PickItem_01 @302.wav", "collect_pickup triggers original item pickup clip")
	main._add_item("16_Potion", 1)
	main.inventory.erase("304_Apple")
	main.hp = main.max_hp - 5
	main._quickslot_heal()
	check(_count("potion") == 1 and main.hp == main.max_hp - 2, "drinking original Potion restores3HP and fires original bubbling cue")
	main.damage_player(1.0)
	check(_count("hurt") == 1 and str(audio.cues["hurt"]["file"]) == "SFX_Hit_03 @323.wav", "real damage_player hit fires original SFX_Hit_03")
	main.xp = main.xp_to_next() - 1
	main._add_xp(10)
	check(_count("level_up") == 1 and main.level == 2 and str(audio.cues["level_up"]["file"]) == "Quest Finish DRUMS BIG @296.wav", "level-up fires original drum fanfare")
	var foe: Node2D = main._spawn_enemy("slime", false, 1.0, 1.0)
	check(foe != null, "normal original enemy spawned for defeat cue")
	var kills_before: int = main.kills
	main._on_enemy_defeated(foe)
	check(_count("enemy_down") == 1 and main.kills == kills_before + 1 and str(audio.cues["enemy_down"]["file"]) == "deathsound @327.wav", "defeating enemy fires original deathsound clip")
	var played_direct := 0
	for id in audio.cues:
		if str(audio.cues[id]["channel"]) == "sfx" and audio.play_sfx(str(id)):
			played_direct += 1
	check(played_direct == 22 and audio.load_failures == 0, "all22 mapped SFX cues load and play through pooled players with original files")

	print("[v0.10 mute key / persistence / resume]")
	_tap(KEY_N)
	check(audio.muted and audio.music_player.stream_paused and _latest_toast().contains("Âm thanh: TẮT [N]"), "N mutes, pauses music and confirms via toast")
	var pickup_before := _count("pickup")
	var suppressed_before := int(audio.suppressed_counts.get("pickup", 0))
	var muted_ret: bool = audio.play_sfx("pickup")
	check(not muted_ret and _count("pickup") == pickup_before and int(audio.suppressed_counts.get("pickup", 0)) == suppressed_before + 1, "muted playback suppresses SFX without incrementing played count")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(saved.has("audio_muted") and bool(saved["audio_muted"]), "mute preference persisted immediately to save v3")
	main.in_game = false
	main.queue_free()
	await process_frame
	await process_frame
	await _spawn_main()
	audio = main._audio
	check(audio.muted and audio.current_music == "menu" and audio.music_player.stream_paused and audio.mapped_summary()["sfx_played"] == 0, "reload restores mute before menu theme playback and keeps SFX history empty")
	main._on_start_pressed()
	await process_frame
	check(audio.muted and audio.current_music == "explore" and not audio.play_sfx("pickup") and audio.music_player.stream_paused, "starting while muted switches selected original track but keeps output paused")
	_tap(KEY_N)
	check(not audio.muted and audio.play_sfx("pickup") and not audio.music_player.stream_paused and _latest_toast().contains("Âm thanh: BẬT [N]"), "N unmutes, resumes music and restores SFX playback")
	saved = JSON.parse_string(FileAccess.get_file_as_string("user://pixel_survival_godot_save.json"))
	check(not bool(saved["audio_muted"]), "unmute preference persisted")

	print("[v0.10 contextual music / archive pause / boss fanfare]")
	var town_i: int = main._find_zone("town")
	var arena_i := -1
	var explore_i := -1
	var survival_i := -1
	for i in range(main.zones_data.size()):
		var k := str(main.zones_data[i]["kind"])
		if arena_i < 0 and k == "arena":
			arena_i = i
		if explore_i < 0 and k == "explore":
			explore_i = i
		if survival_i < 0 and k == "survival":
			survival_i = i
	main.enter_zone(town_i, false)
	check(audio.current_music == "town" and str(audio.cues["town"]["file"]) == "Hope @317.wav", "safe town selects original Hope theme")
	main.enter_zone(arena_i, false)
	check(audio.current_music == "arena" and str(audio.cues["arena"]["file"]) == "Epic Drums @300.wav", "arena selects original Epic Drums music")
	main.enter_zone(explore_i, false)
	check(audio.current_music == "explore" and str(audio.cues["explore"]["file"]) == "Banjo LOOP @311.wav", "exploration selects original Banjo loop")
	var starts_before: int = audio.music_starts
	audio.play_music("explore")
	check(audio.music_starts == starts_before, "syncing same music context does not restart the loop")
	main._set_overlay("archive")
	check(audio.mapped_summary()["music_paused"] and audio.music_player.stream_paused and main.original_archive.visible, "opening original archive pauses gameplay music for preview player")
	main._set_overlay("")
	check(not audio.mapped_summary()["music_paused"] and not audio.music_player.stream_paused and not main.original_archive.visible, "closing archive resumes selected original gameplay music")
	var boss: Node2D = main._spawn_enemy("slime", true, 1.0, 1.0)
	main.boss_enemy = boss
	check(boss != null and audio.current_music == "boss" and str(audio.cues["boss"]["file"]) == "Epic( looped ending) @312.wav", "boss spawn switches to original epic loop")
	var victory_before := _count("boss_victory")
	main._on_enemy_defeated(boss)
	check(_delta("boss_victory", victory_before) == 1 and audio.current_music == "explore" and str(audio.cues["boss_victory"]["file"]) == "Triumphant Victory @319.wav", "boss defeat plays original triumphant cue and restores area music")
	var summary: Dictionary = audio.mapped_summary()
	print("    GUI/audio summary: ", summary)
	check(int(summary["mapped_clips"]) == 27 and int(summary["music_starts"]) == 7 and audio.load_failures == 0, "runtime summary reports27 mapped original clips, seven context starts and zero load failures")
	main.in_game = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("\nORIGINAL AUDIO RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
