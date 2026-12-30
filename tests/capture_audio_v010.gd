extends SceneTree
## GUI-only evidence: original WAV audio clock advances, SFX fired, N mute toggled.

var main: Node

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _run() -> void:
	var save_path := ProjectSettings.globalize_path("user://pixel_survival_godot_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	var audio: Node = main._audio
	print("AUDIO MIX RATE ", AudioServer.get_mix_rate(), " output_latency_ms=", AudioServer.get_output_latency() * 1000.0)
	print("MENU MUSIC ", audio.current_music, " playing=", audio.music_player.playing, " pos=", audio.music_player.get_playback_position(), " length=", audio.music_player.stream.get_length())
	main._on_start_pressed()
	await _frames(3)
	var p1: float = audio.music_player.get_playback_position()
	await create_timer(0.42).timeout
	var p2: float = audio.music_player.get_playback_position()
	main.player.attack_cd = 0.0
	main.try_player_attack()
	main._add_item("16_Potion", 1)
	main.inventory.erase("304_Apple")
	main.hp = main.max_hp - 5
	main._quickslot_heal()
	await create_timer(0.12).timeout
	main._toggle_audio_mute()
	await create_timer(0.14).timeout
	var pm1: float = audio.music_player.get_playback_position()
	await create_timer(0.24).timeout
	var pm2: float = audio.music_player.get_playback_position()
	main._toggle_audio_mute()
	await create_timer(0.16).timeout
	var p3: float = audio.music_player.get_playback_position()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/21_v010_original_audio_gameplay.png"))
	print("SHOT 21_v010_original_audio_gameplay.png ", img.get_width(), "x", img.get_height(), " err=", err)
	print("MUSIC ", audio.current_music, " file=", audio.cues[audio.current_music]["file"], " playing=", audio.music_player.playing, " position advances ", p1, " -> ", p2, " -> after mute/unmute ", p3, " loop=", audio.music_player.stream.loop_mode)
	print("MUTED CLOCK ", pm1, " -> ", pm2, " delta=", pm2 - pm1)
	print("SFX counts=", audio.cue_counts, " event_log=", audio.event_log)
	print("SUMMARY ", audio.mapped_summary())
	print("HUD ", main.stats_label.text.replace("\n", " | "))
	var latest: Label = main.toasts_box.get_child(main.toasts_box.get_child_count() - 1).get_child(0) as Label
	print("LATEST TOAST ", latest.text)
	var ok: bool = audio.music_player.playing and audio.current_music == "explore" and p2 > p1 + 0.2 and absf(pm2 - pm1) < 0.03 and p3 > pm2 + 0.08 and int(audio.cue_counts.get("sword_swing", 0)) == 1 and int(audio.cue_counts.get("potion", 0)) == 1 and latest.text.contains("BẬT [N]")
	main.in_game = false
	main.queue_free()
	await _frames(2)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	quit(0 if ok else 1)
