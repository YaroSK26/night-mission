extends AudioStreamPlayer

const DARK_TRACK: AudioStream = preload("res://audio/music/dark_drone_loop.ogg")

func _ready() -> void:
	get_node("/root/GameSettings").call("prepare_audio")
	stream = DARK_TRACK
	bus = "Music"
	volume_db = -18.0
	var loop_track := stream as AudioStreamOggVorbis
	if loop_track:
		loop_track.loop = true
	play()
