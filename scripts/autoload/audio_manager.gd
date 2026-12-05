extends Node
## Central audio manager.
##
## - Five buses: Master, Music, Ambience, SFX, UI
## - Hard limiter on Master so stacked sounds never clip
## - Fade / crossfade for music and ambience (two ambience players)
## - Pooled SFX with pitch variation, de-duplication and polyphony limits

const BUSES := ["Master", "Narration", "Character Voices", "Ambience", "Music", "Environmental SFX", "Paranormal SFX", "UI"]
const SFX_POOL_SIZE := 10
const UI_POOL_SIZE := 4
const DEDUPE_MS := 45

var _music: AudioStreamPlayer
var _ambient: Array[AudioStreamPlayer] = []
var _ambient_active: int = 0
var _ambient_path: String = ""
var _sfx: Array[AudioStreamPlayer] = []
var _ui: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _loop_cache: Dictionary = {}
var _tweens: Dictionary = {}
var _last_played: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_build_players()
	apply_settings()


# ---------------------------------------------------------------------------
# Bus setup
# ---------------------------------------------------------------------------

func _ensure_buses() -> void:
	for bus_name: String in BUSES:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
		if bus_name == "Master":
			AudioServer.set_bus_send(idx, "")
	_add_master_limiter()


func _add_master_limiter() -> void:
	var master := AudioServer.get_bus_index("Master")
	if master == -1:
		return
	for i in AudioServer.get_bus_effect_count(master):
		var fx := AudioServer.get_bus_effect(master, i)
		if fx is AudioEffectHardLimiter or fx is AudioEffectLimiter:
			return
	var limiter: Object
	if ClassDB.class_exists("AudioEffectHardLimiter"):
		limiter = ClassDB.instantiate("AudioEffectHardLimiter")
	else:
		limiter = AudioEffectLimiter.new()
	if limiter is AudioEffect:
		AudioServer.add_bus_effect(master, limiter as AudioEffect)


func _build_players() -> void:
	_music = _make_player("Music", "MusicPlayer")
	for i in 2:
		_ambient.append(_make_player("Ambience", "AmbiencePlayer%d" % i))
	for i in SFX_POOL_SIZE:
		_sfx.append(_make_player("Environmental SFX", "SfxPlayer%d" % i))
	for i in UI_POOL_SIZE:
		_ui.append(_make_player("UI", "UiPlayer%d" % i))


func _make_player(bus: String, node_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


func apply_settings() -> void:
	if not is_inside_tree():
		return
	set_bus_linear("Master", float(Settings.get_value("master_volume")))
	set_bus_linear("Narration", float(Settings.get_value("narration_volume")))
	set_bus_linear("Character Voices", float(Settings.get_value("character_volume")))
	set_bus_linear("Ambience", float(Settings.get_value("ambience_volume")))
	set_bus_linear("Music", float(Settings.get_value("music_volume")))
	set_bus_linear("Environmental SFX", float(Settings.get_value("sfx_volume")))
	set_bus_linear("Paranormal SFX", float(Settings.get_value("paranormal_volume")))
	set_bus_linear("UI", float(Settings.get_value("ui_volume")))


func set_bus_linear(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	if linear <= 0.001:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, -60.0)
		return
	AudioServer.set_bus_mute(idx, false)
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))


func get_bus_linear(bus: String) -> float:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


# ---------------------------------------------------------------------------
# Stream loading
# ---------------------------------------------------------------------------

func _stream(path: String, loop: bool = false) -> AudioStream:
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		push_warning("Audio: missing stream '%s'" % path)
		return null
	if loop:
		if _loop_cache.has(path):
			return _loop_cache[path]
		var base: AudioStream = load(path)
		var looped := _make_looped(base)
		_loop_cache[path] = looped
		return looped
	if _cache.has(path):
		return _cache[path]
	var stream: AudioStream = load(path)
	_cache[path] = stream
	return stream


func _make_looped(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
		return wav
	if stream is AudioStreamOggVorbis:
		var ogg := (stream as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		return ogg
	return stream


# ---------------------------------------------------------------------------
# Music and ambience
# ---------------------------------------------------------------------------

func play_music(path: String, fade: float = 2.5) -> void:
	if path == "":
		return
	if _music.playing and _music.stream != null and path in [_music.get_meta("path", "")]:
		return
	var stream := _stream(path, true)
	if stream == null:
		return
	_fade_player(_music, -60.0, minf(fade, 0.8))
	await get_tree().create_timer(minf(fade, 0.8) * 0.9).timeout
	_music.stream = stream
	_music.volume_db = -60.0
	_music.set_meta("path", path)
	_music.play()
	_fade_player(_music, 0.0, fade)


func stop_music(fade: float = 2.0) -> void:
	if not _music.playing:
		return
	_fade_player(_music, -60.0, fade, true)


func play_ambience(path: String, fade: float = 3.0) -> void:
	if path == "" or path == _ambient_path:
		return
	var stream := _stream(path, true)
	if stream == null:
		return
	var old := _ambient[_ambient_active]
	_ambient_active = 1 - _ambient_active
	var next := _ambient[_ambient_active]
	_ambient_path = path
	next.stream = stream
	next.volume_db = -60.0
	next.play()
	_fade_player(next, 0.0, fade)
	if old.playing:
		_fade_player(old, -60.0, fade, true)


func stop_ambience(fade: float = 2.0) -> void:
	_ambient_path = ""
	for player in _ambient:
		if player.playing:
			_fade_player(player, -60.0, fade, true)


func current_ambience() -> String:
	return _ambient_path


# ---------------------------------------------------------------------------
# One-shots
# ---------------------------------------------------------------------------

func play_sfx(path: String, volume_db: float = -6.0, pitch_variation: float = 0.05,
		dedupe: bool = true) -> void:
	if path.is_empty():
		return
	if dedupe and not _allow_play(path):
		return
	var stream := _stream(path, false)
	if stream == null:
		return
	var player := _free_player(_sfx)
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = clampf(1.0 + randf_range(-pitch_variation, pitch_variation), 0.5, 2.0)
	player.play()


func play_ui(path: String, volume_db: float = -8.0) -> void:
	if path.is_empty():
		return
	if not _allow_play(path, 30):
		return
	var stream := _stream(path, false)
	if stream == null:
		return
	var player := _free_player(_ui)
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0
	player.play()


func play_ui_preset(kind: String) -> void:
	match kind:
		"hover":
			play_ui("res://assets/audio/ui/hover.wav", -14.0)
		"click":
			play_ui("res://assets/audio/ui/click.wav", -8.0)
		"back":
			play_ui("res://assets/audio/ui/back.wav", -9.0)
		"error":
			play_ui("res://assets/audio/ui/error.wav", -10.0)
		"page":
			play_ui("res://assets/audio/ui/page.wav", -10.0)


func stop_all(fade: float = 0.6) -> void:
	stop_music(fade)
	stop_ambience(fade)
	for player in _sfx + _ui:
		if player.playing:
			_fade_player(player, -60.0, fade, true)


## Release every stream, fade tween and playback before the process exits.
## AudioServer keeps a playback alive until its player is stopped and its
## stream released; without this the engine reports leaked ObjectDB instances
## (AudioStreamPlaybackWAV) and resources still in use at shutdown.
func shutdown() -> void:
	for player: AudioStreamPlayer in _all_players():
		if player == null or not is_instance_valid(player):
			continue
		player.stop()
		player.stream = null
	for tween_value: Variant in _tweens.values():
		var tween: Tween = tween_value
		if tween and tween.is_valid():
			tween.kill()
	_tweens.clear()
	_cache.clear()
	_loop_cache.clear()
	_last_played.clear()


func _all_players() -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	if _music:
		out.append(_music)
	out.append_array(_ambient)
	out.append_array(_sfx)
	out.append_array(_ui)
	return out


func _notification(what: int) -> void:
	# Closing the window must not leave playbacks in the audio server.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()


# ---------------------------------------------------------------------------
# Internals
# ---------------------------------------------------------------------------

func _free_player(pool: Array[AudioStreamPlayer]) -> AudioStreamPlayer:
	for player in pool:
		if not player.playing:
			return player
	# All busy: reuse the quietest to avoid stacking.
	var quietest := pool[0]
	for player in pool:
		if player.volume_db < quietest.volume_db:
			quietest = player
	return quietest


func _allow_play(path: String, min_gap_ms: int = DEDUPE_MS) -> bool:
	var now := Time.get_ticks_msec()
	var last := int(_last_played.get(path, -10000))
	if now - last < min_gap_ms:
		return false
	_last_played[path] = now
	return true


func _fade_player(player: AudioStreamPlayer, target_db: float, duration: float,
		stop_after: bool = false) -> void:
	if duration <= 0.01:
		player.volume_db = target_db
		if stop_after:
			player.stop()
		return
	var existing: Tween = _tweens.get(player)
	if existing and existing.is_valid():
		existing.kill()
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(player, "volume_db", target_db, duration)
	if stop_after:
		tween.tween_callback(player.stop)
	_tweens[player] = tween
	tween.finished.connect(func() -> void:
		if _tweens.get(player) == tween:
			_tweens.erase(player)
	, CONNECT_ONE_SHOT)
