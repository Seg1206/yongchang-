extends AudioStreamPlayer


func start_track(track: AudioStream) -> void:
	stream = track
	volume_db = -8
	finished.connect(func(): play())
	play()
