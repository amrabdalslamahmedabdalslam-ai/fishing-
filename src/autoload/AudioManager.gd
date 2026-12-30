extends Node

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var sample_rate := 22050.0
var phase := 0.0
var freq := 440.0
var end_freq := 440.0
var duration := 0.0
var time_left := 0.0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = sample_rate
	gen.buffer_length = 0.1
	player.stream = gen
	add_child(player)
	player.play()
	playback = player.get_stream_playback()
	EventBus.fish_eaten.connect(func(_t, _p, _pos): play_tone(320.0 + GameManager.combo * 45.0, 620.0 + GameManager.combo * 55.0, 0.11))
	EventBus.player_grew.connect(func(_s, g): if g == 0.0: play_tone(260.0, 780.0, 0.35))
	EventBus.player_damaged.connect(func(_l): play_tone(220.0, 85.0, 0.28))

func play_tone(f_start: float, f_end: float, dur: float) -> void:
	if not bool(SaveManager.data.get("sound_enabled", true)):
		return
	freq = f_start
	end_freq = f_end
	duration = dur
	time_left = dur

func _process(_delta: float) -> void:
	if not playback:
		return
	var frames := playback.get_frames_available()
	for i in frames:
		if time_left > 0.0:
			var t := 1.0 - (time_left / duration)
			var cur_f := lerpf(freq, end_freq, t)
			var env := sin(t * PI) * 0.25
			var val := sin(phase * TAU) * env
			phase = fmod(phase + cur_f / sample_rate, 1.0)
			playback.push_frame(Vector2(val, val))
			time_left -= 1.0 / sample_rate
		else:
			playback.push_frame(Vector2.ZERO)
