extends Node
## Central sound playback: pooled players, random variant and pitch (±8%),
## layered sounds (e.g. a crit = impact + metal ring + bell), a cap on
## simultaneous instances of the same sound, and looping music with a
## crossfade. Recorded sounds come from data/audio/sound_bank.tres; ids not
## listed there fall back to the generated sounds in SfxSynth.

const POOL_SIZE: int = 32
const MAX_INSTANCES_PER_SOUND: int = 4
const PITCH_VARIATION: float = 0.08
const BANK_PATH: String = "res://data/audio/sound_bank.tres"
const MUSIC_FADE: float = 1.2

## id -> variants
var _bank: Dictionary[StringName, Array] = {}
var _volume: Dictionary[StringName, float] = {}
var _layers: Dictionary[StringName, PackedStringArray] = {}
var _music_bank: Dictionary[StringName, Dictionary] = {}
var _players: Array[AudioStreamPlayer] = []
var _player_sound: Array[StringName] = []
var _music: Array[AudioStreamPlayer] = []
var _music_active: int = 0
var _music_id: StringName = &""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Card screens pause the tree; UI sounds must still play.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	var synth: Dictionary[StringName, AudioStreamWAV] = SfxSynth.build_bank()
	for id: StringName in synth:
		_bank[id] = [synth[id]]
		_volume[id] = 0.0
	_load_bank()
	for i: int in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
		_player_sound.append(&"")
	for i: int in range(2):
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)


func _load_bank() -> void:
	var bank: SoundBank = load(BANK_PATH) as SoundBank
	if bank == null:
		return
	for key: Variant in bank.sounds:
		var id := StringName(str(key))
		var def: Dictionary = bank.sounds[key]
		var variants: Array = []
		for path: Variant in def.get("files", []):
			var stream: AudioStream = load(str(path)) as AudioStream
			if stream:
				variants.append(stream)
		if variants.is_empty():
			continue
		_bank[id] = variants
		_volume[id] = float(def.get("volume_db", 0.0))
		var layers := PackedStringArray()
		for l: Variant in def.get("layers", []):
			layers.append(str(l))
		_layers[id] = layers
	for key: Variant in bank.music:
		_music_bank[StringName(str(key))] = bank.music[key]


## Every playable id (recorded first, then generated), for the sound test.
func sound_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _bank:
		out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


func is_recorded(sound: StringName) -> bool:
	return _layers.has(sound)


func music_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _music_bank:
		out.append(id)
	return out


func has_sound(sound: StringName) -> bool:
	return _bank.has(sound)


## pitch multiplies the randomised pitch (used e.g. for rising coin "dings").
func play(sound: StringName, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _bank.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return
	_play_one(sound, pitch, volume_db)
	for layer: String in _layers.get(sound, PackedStringArray()):
		if _bank.has(StringName(layer)):
			_play_one(StringName(layer), pitch, volume_db)


func _play_one(sound: StringName, pitch: float, volume_db: float) -> void:
	var same_playing: int = 0
	var free_index: int = -1
	for i: int in range(POOL_SIZE):
		if _players[i].playing:
			if _player_sound[i] == sound:
				same_playing += 1
		elif free_index < 0:
			free_index = i
	if same_playing >= MAX_INSTANCES_PER_SOUND or free_index < 0:
		return
	var variants: Array = _bank[sound]
	var player: AudioStreamPlayer = _players[free_index]
	player.stream = variants[_rng.randi_range(0, variants.size() - 1)] as AudioStream
	player.pitch_scale = pitch * _rng.randf_range(1.0 - PITCH_VARIATION, 1.0 + PITCH_VARIATION)
	player.volume_db = volume_db + _volume.get(sound, 0.0) + Settings.sfx_volume_db
	_player_sound[free_index] = sound
	player.play()


## Starts a looping track (crossfade). Unknown ids stop the music.
func play_music(id: StringName) -> void:
	if id == _music_id:
		return
	_music_id = id
	var old: AudioStreamPlayer = _music[_music_active]
	_fade(old, -80.0, true)
	if not _music_bank.has(id):
		return
	var def: Dictionary = _music_bank[id]
	var stream: AudioStream = load(str(def["file"])) as AudioStream
	if stream == null:
		return
	_set_loop(stream)
	_music_active = 1 - _music_active
	var player: AudioStreamPlayer = _music[_music_active]
	player.stream = stream
	player.volume_db = -60.0
	player.play()
	_fade(player, float(def.get("volume_db", 0.0)) + Settings.music_volume_db, false)


func stop_music() -> void:
	play_music(&"")


func current_music() -> StringName:
	return _music_id


func _fade(player: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	if not player.playing:
		return
	var tween: Tween = create_tween()
	tween.tween_property(player, ^"volume_db", to_db, MUSIC_FADE)
	if stop_after:
		tween.tween_callback(player.stop)


static func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null
	for m: AudioStreamPlayer in _music:
		m.stop()
		m.stream = null
	_bank.clear()
