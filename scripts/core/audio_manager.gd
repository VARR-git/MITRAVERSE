extends Node
## Offline procedural audio manager with SFX and looping ambience.

var _sfx_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sounds: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.volume_db = -18.0
	add_child(_ambience_player)

	_load_sound("school_bell", "res://assets/audio/school_bell.wav")
	_load_sound("assembly_chime", "res://assets/audio/assembly_chime.wav")
	_load_sound("quest_complete", "res://assets/audio/quest_complete.wav")
	_load_sound("quest_missed", "res://assets/audio/quest_missed.wav")
	_load_sound("ui_click", "res://assets/audio/ui_click.wav")
	_load_sound("footstep_concrete", "res://assets/audio/footstep_concrete.wav")
	_load_sound("footstep_grass", "res://assets/audio/footstep_grass.wav")
	_load_sound("morning_birds", "res://assets/audio/morning_birds.wav")
	_load_sound("school_ambience", "res://assets/audio/school_ambience.wav")


func _load_sound(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var stream := load(path) as AudioStream
		if stream:
			_sounds[key] = stream


func play_sfx(key: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if not _sounds.has(key):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _sounds[key]
	p.volume_db = volume_db + linear_to_db(maxf(GameState.master_volume, 0.001))
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_ambience(key: String) -> void:
	if not _sounds.has(key):
		return
	var stream := _sounds[key] as AudioStream
	if _ambience_player.stream == stream and _ambience_player.playing:
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	_ambience_player.stream = stream
	_ambience_player.volume_db = -18.0 + linear_to_db(maxf(GameState.master_volume, 0.001))
	_ambience_player.play()


func stop_ambience() -> void:
	_ambience_player.stop()


func update_volume() -> void:
	_ambience_player.volume_db = -18.0 + linear_to_db(maxf(GameState.master_volume, 0.001))
