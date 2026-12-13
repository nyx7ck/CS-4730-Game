extends Node

const SANCTUARY_SCENE := "res://scenes/levels/level_5/false_sanctuary.tscn"
const LEVEL_MUSIC := {
	"res://level_1.tscn": {
		"stream": preload("res://assets/audio/music/dungeon-ambience.ogg"),
		"volume_db": 9.0,
	},
	"res://level_2.tscn": {
		"stream": preload("res://assets/audio/music/laboratory-x11.ogg"),
		"volume_db": -7.0,
	},
	"res://level_3.tscn": {
		"stream": preload("res://assets/audio/music/whispers-in-the-fog.ogg"),
		"volume_db": -10.0,
	},
	"res://level_4.tscn": {
		"stream": preload("res://assets/audio/music/one-eyed-maestro.mp3"),
		"volume_db": -19.0,
	},
	SANCTUARY_SCENE: {
		"stream": preload("res://assets/audio/music/dark-shrine-loop.ogg"),
		"volume_db": -8.0,
	},
}
const WITNESS_MUSIC := preload("res://assets/audio/music/determined-pursuit.ogg")

const HURT := preload("res://assets/audio/sfx/player-hurt.wav")
const JUMP := preload("res://assets/audio/sfx/jump.wav")
const COIN := preload("res://assets/audio/sfx/coin.ogg")
const KEY := preload("res://assets/audio/sfx/key.ogg")
const PUNCH := preload("res://assets/audio/sfx/punch.ogg")
const SWORD := preload("res://assets/audio/sfx/sword-whoosh.ogg")
const ZAP := preload("res://assets/audio/sfx/lightning-zap.ogg")
const SUMMON := preload("res://assets/audio/sfx/magic-chant-charge.ogg")
const DEATH := preload("res://assets/audio/sfx/game-over.ogg")
const VICTORY := preload("res://assets/audio/sfx/victory-stinger.ogg")

var _music := AudioStreamPlayer.new()
var _effect_players: Dictionary[AudioStream, AudioStreamPlayer] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music.name = "Music"
	_music.tree_exiting.connect(_music.stop)
	add_child(_music)
	get_tree().scene_changed.connect(_update_level_music)
	_update_level_music.call_deferred()


func play_effect(stream: AudioStream, volume_db: float = -9.0) -> void:
	var player: AudioStreamPlayer = _effect_players.get(stream)
	if not player:
		player = AudioStreamPlayer.new()
		player.stream = stream
		player.max_polyphony = 2
		player.tree_exiting.connect(player.stop)
		add_child(player)
		_effect_players[stream] = player
	player.volume_db = volume_db
	player.play()


func play_witness_music() -> void:
	_play_music(WITNESS_MUSIC, -15.0)


func stop_music() -> void:
	_music.stop()
	_music.stream = null


func _update_level_music() -> void:
	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene else ""
	if not LEVEL_MUSIC.has(path) or (path == SANCTUARY_SCENE and RunMissions.has_flag("ending_complete")):
		stop_music()
		return
	var track: Dictionary = LEVEL_MUSIC[path]
	_play_music(track.stream, track.volume_db)


func _play_music(stream: AudioStream, volume_db: float) -> void:
	if _music.stream == stream and _music.playing:
		return
	_music.stop()
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_music.stream = stream
	_music.volume_db = volume_db
	_music.play()
