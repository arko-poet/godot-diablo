extends Node

@export var _audio_stream_pool_size := 16

var _audio_stream_player_pool: Array[AudioStreamPlayer]
var _looping_streams: Dictionary[AudioStream, AudioStreamPlayer]


func _ready() -> void:
	for i in _audio_stream_pool_size:
		var audio_stream_player := AudioStreamPlayer.new()
		audio_stream_player.bus = "SFX"

		_audio_stream_player_pool.append(audio_stream_player)
		add_child(audio_stream_player)


func play(audio_stream: AudioStream, pitch_variation: float = 0.0) -> void:
	# TODO perhaps assert if stream is not looping
	var player = _get_free_player()
	player.stream = audio_stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


func register_looping_stream(audio_stream: AudioStream) -> void:
	var player = _get_free_player()
	player.stream = audio_stream
	_looping_streams[audio_stream] = player
	player.play()

func deregister_looping_stream(audio_stream: AudioStream) -> void:
	var player := _looping_streams[audio_stream]
	player.stop()
	_looping_streams.erase(audio_stream)


func _get_free_player() -> AudioStreamPlayer:
	for player in _audio_stream_player_pool:
		if not player.playing:
			return player
	
	push_error("No free audio stream players in SFXController")
	return null
