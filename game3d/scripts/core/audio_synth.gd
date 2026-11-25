class_name AudioSynth
extends Node

## Minimal procedural audio cues via AudioStreamGenerator.
## Safely skips playback in headless test environments.

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _muted: bool = false
var _headless: bool = false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		return
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = 22050.0
	_generator.buffer_length = 0.25
	_player = AudioStreamPlayer.new()
	_player.stream = _generator
	_player.volume_db = -8.0
	add_child(_player)
	_player.play()


func set_muted(muted: bool) -> void:
	_muted = muted


func play_splash(entering_water: bool) -> void:
	var start_f := 240.0 if entering_water else 180.0
	var end_f := 110.0 if entering_water else 320.0
	_push_tone(start_f, end_f, 0.14, 0.22, true)


func play_pickup() -> void:
	_push_tone(520.0, 780.0, 0.11, 0.24, false)


func play_warning_beep(critical: bool) -> void:
	var f := 760.0 if critical else 560.0
	_push_tone(f, f * 0.85, 0.09, 0.18, false)


func play_ui_click() -> void:
	_push_tone(420.0, 520.0, 0.04, 0.12, false)


func _push_tone(freq_a: float, freq_b: float, duration_s: float, amplitude: float, noisy: bool) -> void:
	if _muted or _headless or _player == null:
		return
	if not _player.playing:
		_player.play()
	var playback := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var rate := _generator.mix_rate
	var frames := mini(int(duration_s * rate), playback.get_frames_available())
	if frames <= 0:
		return
	var phase := 0.0
	for i in frames:
		var t := float(i) / float(maxi(frames, 1))
		var env := sin(t * PI)
		var freq := lerpf(freq_a, freq_b, t)
		phase += (freq * TAU) / rate
		var sample := sin(phase)
		if noisy:
			sample = sample * 0.45 + randf_range(-0.55, 0.55)
		var v := sample * amplitude * env
		playback.push_frame(Vector2(v, v))
