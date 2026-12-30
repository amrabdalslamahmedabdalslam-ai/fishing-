extends Node

const SFX_PATHS := {
	"btn": "res://assets/audio/audios_btn.wav",
	"eat1": "res://assets/audio/audios_eatfish1.mp3",
	"eat2": "res://assets/audio/audios_eatfish2.mp3",
	"gold": "res://assets/audio/audios_eatgold.mp3",
	"growth": "res://assets/audio/audios_growth.mp3",
	"jelly": "res://assets/audio/audios_jellyfish.mp3",
	"hurt": "res://assets/audio/audios_playbyeat.mp3",
	"start": "res://assets/audio/audios_fishstart.mp3",
	"complete": "res://assets/audio/audios_complete.mp3"
}

var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_idx := 0
var sfx_map := {}
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var sample_rate := 22050.0
var phase := 0.0
var freq := 440.0
var end_freq := 440.0
var duration := 0.0
var time_left := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -10.0
	add_child(music_player)
	if ResourceLoader.exists("res://assets/audio/audios_bg.mp3"):
		var bg = load("res://assets/audio/audios_bg.mp3")
		if bg is AudioStreamMP3:
			bg.loop = true
		music_player.stream = bg
	for k in SFX_PATHS.keys():
		var path: String = SFX_PATHS[k]
		if ResourceLoader.exists(path):
			sfx_map[k] = load(path)
	for i in 4:
		var sp := AudioStreamPlayer.new()
		sp.volume_db = -2.0
		add_child(sp)
		sfx_players.append(sp)
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = sample_rate
	gen.buffer_length = 0.1
	player.stream = gen
	add_child(player)
	player.play()
	playback = player.get_stream_playback()
	apply_sound_setting()
	EventBus.fish_eaten.connect(func(t, _p, _pos): play_sfx("eat2" if t >= 2 else "eat1", 1.0 + minf(GameManager.combo, 8) * 0.05))
	EventBus.item_collected.connect(func(_t, _pos): play_sfx("gold"))
	EventBus.oyster_pearl_collected.connect(func(_pos): play_sfx("gold"))
	EventBus.mission_completed.connect(func(_id, _t, _r): play_sfx("gold", 1.15))
	EventBus.player_grew.connect(func(_s, g): if g == 0.0: play_sfx("growth"))
	EventBus.player_shocked.connect(func(): play_sfx("jelly"))
	EventBus.player_damaged.connect(func(_l): play_sfx("hurt"))
	EventBus.stage_completed.connect(func(_st, _sc): play_sfx("complete"))

func apply_sound_setting() -> void:
	var on := bool(SaveManager.data.get("sound_enabled", true))
	if on and music_player.stream and not music_player.playing:
		music_player.play()
	elif not on and music_player.playing:
		music_player.stop()

func play_sfx(key: String, pitch: float = 1.0) -> void:
	if not bool(SaveManager.data.get("sound_enabled", true)) or not sfx_map.has(key) or sfx_players.is_empty():
		return
	var sp: AudioStreamPlayer = sfx_players[sfx_idx]
	sfx_idx = (sfx_idx + 1) % sfx_players.size()
	sp.stream = sfx_map[key]
	sp.pitch_scale = pitch
	sp.play()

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
