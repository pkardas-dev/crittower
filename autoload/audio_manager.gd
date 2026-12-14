extends Node
## Central sound playback: pooled players, random pitch variation (±8%),
## and a cap on simultaneous instances of the same sound.

const POOL_SIZE: int = 24
const MAX_INSTANCES_PER_SOUND: int = 4
const PITCH_VARIATION: float = 0.08

var _bank: Dictionary[StringName, AudioStreamWAV] = {}
var _players: Array[AudioStreamPlayer] = []
var _player_sound: Array[StringName] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Card screens pause the tree; UI sounds must still play.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_bank = SfxSynth.build_bank()
	for i: int in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
		_player_sound.append(&"")


## pitch multiplies the randomised pitch (used e.g. for rising coin "dings").
func play(sound: StringName, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _bank.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return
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
	var player: AudioStreamPlayer = _players[free_index]
	player.stream = _bank[sound]
	player.pitch_scale = pitch * _rng.randf_range(1.0 - PITCH_VARIATION, 1.0 + PITCH_VARIATION)
	player.volume_db = volume_db + Settings.sfx_volume_db
	_player_sound[free_index] = sound
	player.play()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null
	_bank.clear()
