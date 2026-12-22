extends Node
## Offline procedural audio manager with SFX and looping ambience.

var _effects: AudioStreamPlayer
var _alerts: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _sounds: Dictionary = {}
var _ambience_fade: Tween
var _requested_ambience: String


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_effects = _add_player(&"SFX")
	_alerts = _add_player(&"SFX")
	_ui = _add_player(&"UI")

	_ambience_player = _add_player(&"Ambience")
	_ambience_player.volume_db = -18.0
	_music_player = _add_player(&"Music")
	_music_player.volume_db = -6.0
	update_volume()

	_load_sound("school_bell", "res://assets/audio/school_bell.wav")
	_load_sound("assembly_chime", "res://assets/audio/assembly_chime.wav")
	_load_sound("quest_complete", "res://assets/audio/quest_complete.wav")
	_load_sound("quest_missed", "res://assets/audio/quest_missed.wav")
	_load_sound("ui_click", "res://assets/audio/ui_click.wav")
	_load_sound("footstep_concrete", "res://assets/audio/footstep_concrete.wav")
	_load_sound("footstep_grass", "res://assets/audio/footstep_grass.wav")
	_load_sound("morning_birds", "res://assets/audio/morning_birds.wav")
	_load_sound("school_ambience", "res://assets/audio/school_ambience.wav")
	_load_sound("mars_smk", "res://Lirik Mars SMK Bisa SMK Hebat.mp3")


func _add_player(bus_name: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	add_child(player)
	return player


func _load_sound(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var stream := load(path) as AudioStream
		if stream:
			_sounds[key] = stream


func play_sfx(key: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if not _sounds.has(key):
		return
	var p := _effects
	if key == "ui_click":
		p = _ui
	elif key == "school_bell" or key == "assembly_chime":
		p = _alerts
	p.stream = _sounds[key]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_ambience(key: String) -> void:
	if not _sounds.has(key) or key == _requested_ambience:
		return
	_requested_ambience = key
	if _ambience_fade:
		_ambience_fade.kill()
	var stream := _sounds[key] as AudioStream
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	_ambience_fade = create_tween()
	if _ambience_player.playing:
		_ambience_fade.tween_property(_ambience_player, "volume_db", -60.0, 0.24)
	else:
		_ambience_player.volume_db = -60.0
	_ambience_fade.tween_callback(func():
		_ambience_player.stream = stream
		_ambience_player.play()
	)
	_ambience_fade.tween_property(_ambience_player, "volume_db", -18.0, 0.38)


func stop_ambience() -> void:
	if _ambience_fade:
		_ambience_fade.kill()
		_ambience_fade = null
	_requested_ambience = ""
	_ambience_player.stop()


func play_assembly_music() -> void:
	if not _sounds.has("mars_smk"):
		return
	if _music_player.playing:
		return
	var stream := _sounds["mars_smk"] as AudioStream
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_music_player.stream = stream
	_music_player.play()


func stop_assembly_music() -> void:
	_music_player.stop()


func is_assembly_music_playing() -> bool:
	return _music_player.playing


func update_volume() -> void:
	AudioServer.set_bus_volume_linear(0, GameState.master_volume)


func stop_day_sounds() -> void:
	_effects.stop()
	_alerts.stop()
	_music_player.stop()


func _exit_tree() -> void:
	stop_ambience()
	stop_day_sounds()
	_effects.stream = null
	_alerts.stream = null
	_ui.stream = null
	_ambience_player.stream = null
	_music_player.stream = null
	_sounds.clear()
