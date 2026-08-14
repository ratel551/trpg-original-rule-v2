class_name ProceduralAudioPlayer
extends Node

var _se_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _tone_cache: Dictionary = {}
var _current_ambience := ""
var _bgm_transition: Tween


func setup() -> void:
	_ensure_bus("BGM")
	_ensure_bus("SE")
	_ensure_bus("VOICE")
	# Headless runs have no audible output and may tear down before the audio
	# mixer releases a looping playback. Keep the buses testable without
	# allocating playback resources in validators and exported smoke tests.
	if DisplayServer.get_name() == "headless":
		return
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "BGM"
	add_child(_bgm_player)
	_se_player = AudioStreamPlayer.new()
	_se_player.bus = "SE"
	add_child(_se_player)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "VOICE"
	add_child(_voice_player)
	set_ambience("nox_office")


func _exit_tree() -> void:
	if is_instance_valid(_se_player):
		_se_player.stop()
		_se_player.stream = null
	if is_instance_valid(_bgm_player):
		_bgm_player.stop()
		_bgm_player.stream = null
	if is_instance_valid(_voice_player):
		_voice_player.stop()
		_voice_player.stream = null
	_tone_cache.clear()


func apply_volume(bgm: float, se: float, voice: float = 0.8) -> void:
	_set_bus_volume("BGM", bgm)
	_set_bus_volume("SE", se)
	_set_bus_volume("VOICE", voice)


func set_ambience(ambience_id: String) -> void:
	if ambience_id.is_empty() or ambience_id == _current_ambience:
		return
	_current_ambience = ambience_id
	if not is_instance_valid(_bgm_player):
		return
	var path := "res://assets/audio/ambience/%s.wav" % ambience_id
	var next_stream: AudioStream
	if not ResourceLoader.exists(path):
		next_stream = _ambient_stream()
	else:
		var source: AudioStream = load(path)
		if source is AudioStreamWAV:
			var looped := source.duplicate() as AudioStreamWAV
			looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
			looped.loop_begin = 0
			looped.loop_end = int(looped.get_length() * looped.mix_rate)
			next_stream = looped
		else:
			next_stream = source
	if not _bgm_player.playing:
		_bgm_player.stream = next_stream
		_bgm_player.volume_db = 0.0
		_bgm_player.play()
		return
	if is_instance_valid(_bgm_transition):
		_bgm_transition.kill()
	_bgm_transition = create_tween()
	_bgm_transition.tween_property(_bgm_player, "volume_db", -32.0, 0.32)
	_bgm_transition.tween_callback(func() -> void:
		_bgm_player.stream = next_stream
		_bgm_player.play()
	)
	_bgm_transition.tween_property(_bgm_player, "volume_db", 0.0, 0.68)


func play_voice_cue(cue_id: String) -> void:
	if cue_id.is_empty() or not is_instance_valid(_voice_player):
		return
	var path := "res://assets/audio/voices/%s.wav" % cue_id
	if not ResourceLoader.exists(path):
		return
	_voice_player.stream = load(path)
	_voice_player.play()


func play_event(event_name: String) -> void:
	if not is_instance_valid(_se_player):
		return
	var definition: Array = {
		UISoundHooks.CONFIRM: [520.0, 0.08, 0.13],
		UISoundHooks.CANCEL: [260.0, 0.09, 0.11],
		UISoundHooks.CHOICE_HOVER: [410.0, 0.045, 0.055],
		UISoundHooks.DICE_START: [145.0, 0.12, 0.1],
		UISoundHooks.DICE_SETTLE: [92.0, 0.16, 0.13],
		UISoundHooks.SUCCESS: [620.0, 0.16, 0.1],
		UISoundHooks.FAILURE: [185.0, 0.2, 0.12],
		UISoundHooks.SAN_LOSS: [118.0, 0.28, 0.1],
		UISoundHooks.CLUE_GAINED: [710.0, 0.12, 0.08],
		UISoundHooks.ITEM_GAINED: [560.0, 0.12, 0.08],
		UISoundHooks.DANGER_WARNING: [150.0, 0.22, 0.11],
		UISoundHooks.ENDING: [440.0, 0.34, 0.09],
		UISoundHooks.LOST: [82.0, 0.42, 0.12],
		UISoundHooks.NOX_APPEAR: [330.0, 0.18, 0.08]
		,UISoundHooks.BOUNDARY_RESONANCE: [740.0, 0.32, 0.08]
		,UISoundHooks.BOUNDARY_EROSION: [74.0, 0.36, 0.13]
		,UISoundHooks.PAGE_RESTORED: [560.0, 0.42, 0.09]
		,UISoundHooks.REWARD_GROWTH: [480.0, 0.14, 0.08]
		,UISoundHooks.REWARD_FRAGMENT: [630.0, 0.16, 0.07]
		,UISoundHooks.REWARD_RELIC: [390.0, 0.26, 0.09]
		,UISoundHooks.SCENARIO_REVEAL: [720.0, 0.34, 0.08]
	}.get(event_name, [])
	if definition.is_empty():
		return
	if not _tone_cache.has(event_name):
		_tone_cache[event_name] = _tone_stream(
			float(definition[0]),
			float(definition[1]),
			float(definition[2])
		)
	_se_player.stream = _tone_cache[event_name]
	_se_player.play()


static func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


static func _set_bus_volume(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(index, value <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001)))


static func _tone_stream(
	frequency: float,
	duration: float,
	amplitude: float
	) -> AudioStreamWAV:
	var sample_rate := 22050
	var frame_count := maxi(1, int(duration * sample_rate))
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for frame in frame_count:
		var progress := float(frame) / float(frame_count)
		var envelope := sin(PI * progress)
		var sample := sin(TAU * frequency * float(frame) / sample_rate)
		data.encode_s16(frame * 2, int(sample * envelope * amplitude * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream


static func _ambient_stream() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 6.0
	var frame_count := int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for frame in frame_count:
		var time := float(frame) / sample_rate
		var edge := minf(1.0, minf(time, duration - time) / 0.4)
		var sample := (
			sin(TAU * 54.0 * time) * 0.018
			+ sin(TAU * 81.0 * time) * 0.009
			+ sin(TAU * 0.17 * time) * sin(TAU * 108.0 * time) * 0.004
		) * edge
		data.encode_s16(frame * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frame_count
	stream.data = data
	return stream
