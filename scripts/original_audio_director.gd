class_name OriginalAudioDirector
extends Node
## v0.10.0: plays original extracted WAV streams during gameplay.
## Clip bytes/files are from the APK. Event assignment is a curated remake
## layer; weapon swings use original ItemAsset.swingSound enum values.

const SFX_PLAYERS := 10
const MUSIC_VOLUME_DB := -11.0
const SFX_VOLUME_DB := -5.5

var table: Dictionary = {}
var cues: Dictionary = {}
var item_swing_cues: Dictionary = {}
var music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _next_sfx := 0
var current_music := ""
var muted := false
var _music_paused := false
var cue_counts: Dictionary = {}
var suppressed_counts: Dictionary = {}
var event_log: Array = []
var music_starts := 0
var load_failures := 0
var silent_swings := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	table = GameData.read("runtime_audio_cues_original.json")
	cues = table.get("cues", {})
	item_swing_cues = table.get("item_swing_cues", {})
	music_player = AudioStreamPlayer.new()
	music_player.name = "OriginalMusic"
	music_player.volume_db = MUSIC_VOLUME_DB
	add_child(music_player)
	for i in range(SFX_PLAYERS):
		var p := AudioStreamPlayer.new()
		p.name = "OriginalSfx%02d" % (i + 1)
		p.volume_db = SFX_VOLUME_DB
		add_child(p)
		_sfx_players.append(p)

func _stream_for(cue: String) -> AudioStream:
	if _streams.has(cue):
		return _streams[cue] as AudioStream
	if not cues.has(cue):
		return null
	var res := str((cues[cue] as Dictionary).get("res", ""))
	var stream := load(res) as AudioStream
	if stream == null:
		load_failures += 1
		return null
	if bool((cues[cue] as Dictionary).get("loop", false)) and stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(1, int(wav.get_length() * float(wav.mix_rate)))
	_streams[cue] = stream
	return stream

func _log_event(cue: String, channel: String) -> void:
	var entry: Dictionary = cues.get(cue, {})
	event_log.append({"cue": cue, "channel": channel, "file": str(entry.get("file", "")), "at_msec": Time.get_ticks_msec()})
	while event_log.size() > 80:
		event_log.pop_front()

func play_music(cue: String) -> bool:
	if not cues.has(cue) or str((cues[cue] as Dictionary).get("channel", "")) != "music":
		return false
	if current_music == cue and music_player.stream != null:
		return true
	var stream := _stream_for(cue)
	if stream == null:
		return false
	music_player.stop()
	music_player.stream = stream
	music_player.volume_db = MUSIC_VOLUME_DB
	current_music = cue
	music_starts += 1
	_log_event(cue, "music")
	music_player.play()
	music_player.stream_paused = muted or _music_paused
	return true

func pause_music(paused: bool) -> void:
	_music_paused = paused
	if music_player != null:
		music_player.stream_paused = paused or muted

func set_muted(value: bool) -> void:
	muted = value
	if music_player != null:
		music_player.stream_paused = muted or _music_paused
	if muted:
		for p in _sfx_players:
			p.stop()

func play_sfx(cue: String) -> bool:
	if not cues.has(cue) or str((cues[cue] as Dictionary).get("channel", "")) != "sfx":
		return false
	if muted:
		suppressed_counts[cue] = int(suppressed_counts.get(cue, 0)) + 1
		return false
	var stream := _stream_for(cue)
	if stream == null:
		return false
	var p := _sfx_players[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx_players.size()
	p.stop()
	p.stream = stream
	p.volume_db = SFX_VOLUME_DB
	p.play()
	cue_counts[cue] = int(cue_counts.get(cue, 0)) + 1
	_log_event(cue, "sfx")
	return true

func play_weapon_swing(item_id: String) -> bool:
	if not item_swing_cues.has(item_id):
		return false
	var cue: Variant = item_swing_cues[item_id].get("cue")
	if cue == null or str(cue) == "":
		silent_swings += 1
		return false
	return play_sfx(str(cue))

func stop_all() -> void:
	if music_player != null:
		music_player.stop()
	for p in _sfx_players:
		p.stop()

func mapped_summary() -> Dictionary:
	return {
		"manifest_clips": int(table.get("manifest_count", 0)),
		"mapped_clips": int((table.get("counts", {}) as Dictionary).get("mapped_distinct_clips", 0)),
		"cues": cues.size(), "current_music": current_music, "muted": muted,
		"music_paused": _music_paused, "music_starts": music_starts,
		"music_playing": music_player != null and music_player.playing,
		"sfx_played": _sum_counts(cue_counts), "load_failures": load_failures,
	}

func _sum_counts(d: Dictionary) -> int:
	var total := 0
	for k in d:
		total += int(d[k])
	return total
