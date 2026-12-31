extends Node
## Pooled AudioManager with separate Music and SFX buses and smooth crossfades.

const SFX_VOICES := 12

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _current_track: String = ""
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _stream_cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	_music_a.bus = &"Music"
	_music_b.bus = &"SFX" # corrected below
	_music_b.bus = &"Music"
	add_child(_music_a)
	add_child(_music_b)
	_active_music = _music_a

	for i in range(SFX_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

	apply_volumes()
	EventBus.settings_changed.connect(apply_volumes)

func apply_volumes() -> void:
	var m_vol := float(SaveManager.get_setting("music_volume", 0.72))
	var s_vol := float(SaveManager.get_setting("sfx_volume", 0.85))
	var m_idx := AudioServer.get_bus_index("Music")
	var s_idx := AudioServer.get_bus_index("SFX")
	if m_idx >= 0:
		AudioServer.set_bus_volume_db(m_idx, linear_to_db(maxf(m_vol, 0.0001)))
		AudioServer.set_bus_mute(m_idx, m_vol <= 0.005)
	if s_idx >= 0:
		AudioServer.set_bus_volume_db(s_idx, linear_to_db(maxf(s_vol, 0.0001)))
		AudioServer.set_bus_mute(s_idx, s_vol <= 0.005)

func play_music(track_name: String, loop: bool = true, fade_sec: float = 0.65) -> void:
	if _current_track == track_name and _active_music.playing:
		return
	var path := "res://assets/audio/music/%s.ogg" % track_name
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = _get_stream(path)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = loop
	_current_track = track_name
	var next_p := _music_b if _active_music == _music_a else _music_a
	var prev_p := _active_music
	next_p.stream = stream
	next_p.volume_db = -30.0 if fade_sec > 0.05 else 0.0
	next_p.play()
	_active_music = next_p
	if fade_sec > 0.05:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(next_p, "volume_db", 0.0, fade_sec)
		if prev_p.playing:
			tw.tween_property(prev_p, "volume_db", -40.0, fade_sec)
			tw.chain().tween_callback(prev_p.stop)
	elif prev_p.playing:
		prev_p.stop()

func play_sfx(sfx_name: String, pitch_jitter: float = 0.06, vol_db: float = 0.0) -> void:
	var path := "res://assets/audio/sfx/%s.ogg" % sfx_name
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = _get_stream(path)
	if stream == null:
		return
	var p := _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + (randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	p.play()

func _get_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	var s := load(path) as AudioStream
	if s != null:
		_stream_cache[path] = s
	return s
