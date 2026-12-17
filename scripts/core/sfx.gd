class_name Sfx
extends Node
## Procedurally generated audio player (engine, squeal, UI, music).

var _music: AudioStreamPlayer
var _music_name := ""
var _engine: AudioStreamPlayer
var _squeal: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _streams: Dictionary = {}
var _settings: Dictionary = {"sound": true, "music": true}
var _engine_on := false
var _squeal_on := false
var _engine_vol := 0.0
var _squeal_vol := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _mk_player(-14.0, "Music")
	_engine = _mk_player(-40.0, "Engine")
	_squeal = _mk_player(-40.0, "Squeal")
	for i in 6:
		_pool.append(_mk_player(-6.0, "Sfx%d" % i))
	for n in ["engine_loop", "squeal_loop", "click", "shift", "beep", "go", "finish", "win", "lose", "music_garage", "music_race"]:
		var path := "res://assets/generated/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			var s: AudioStream = load(path)
			if s != null and (n.ends_with("_loop") or n.begins_with("music_")):
				s = s.duplicate()
				if s is AudioStreamWAV:
					var w: AudioStreamWAV = s
					w.loop_mode = AudioStreamWAV.LOOP_FORWARD
					w.loop_begin = 0
					w.loop_end = int(w.get_length() * w.mix_rate)
			_streams[n] = s


func _mk_player(db: float, pname: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = pname
	p.volume_db = db
	add_child(p)
	return p


func apply_settings(settings: Dictionary) -> void:
	_settings["sound"] = bool(settings.get("sound", true))
	_settings["music"] = bool(settings.get("music", true))
	if not _settings["sound"]:
		_engine.stop(); _squeal.stop()
		_engine_on = false; _squeal_on = false
		for p in _pool:
			p.stop()
	if not _settings["music"] and _music.playing:
		_music.stop()
		_music_name = ""
	elif _settings["music"] and _music_name != "" and not _music.playing:
		play_music(_music_name)


func play_music(which: String) -> void:
	if which == _music_name and _music.playing:
		return
	_music.stop()
	_music_name = which
	if which == "" or not bool(_settings.get("music", true)):
		return
	var key := "music_garage" if which == "garage" else "music_race"
	var s = _streams.get(key, null)
	if s == null:
		return
	_music.stream = s
	_music.volume_db = -17.0 if which == "garage" else -20.0
	_music.play()


func play(sfx: String, pitch: float = 1.0, vol: float = 0.0) -> void:
	if not bool(_settings.get("sound", true)):
		return
	var s = _streams.get(sfx, null)
	if s == null:
		return
	var p := _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = -6.0 + vol
	p.play()


func click() -> void:
	play("click", 1.0, -2.0)


func engine_start() -> void:
	if not bool(_settings.get("sound", true)):
		return
	_engine_on = true
	_engine.stream = _streams.get("engine_loop", null)
	if _engine.stream != null and not _engine.playing:
		_engine.volume_db = -40.0
		_engine.play()


func engine_stop() -> void:
	_engine_on = false
	_engine.stop()


func engine_update(rpm: float, throttle: float, airborne: bool = false) -> void:
	if not _engine_on or not bool(_settings.get("sound", true)):
		return
	var pitch := clampf(rpm / 2400.0, 0.55, 3.1)
	_engine.pitch_scale = pitch
	var target := -26.0 + clampf(throttle, 0.0, 1.0) * 15.0 + clampf((rpm - 900.0) / 6500.0, 0.0, 1.0) * 3.0
	if airborne:
		target -= 4.0
	_engine_vol = target
	_engine.volume_db = lerpf(_engine.volume_db, target, 0.25)


func squeal_set(active: bool, amount: float = 1.0) -> void:
	if not bool(_settings.get("sound", true)):
		active = false
	_squeal_on = active
	if active and not _squeal.playing:
		_squeal.stream = _streams.get("squeal_loop", null)
		if _squeal.stream != null:
			_squeal.volume_db = -34.0
			_squeal.play()
	elif not active and _squeal.playing:
		_squeal.stop()
	if active and _squeal.playing:
		_squeal_vol = -20.0 + clampf(amount, 0.0, 1.0) * 12.0
		_squeal.volume_db = lerpf(_squeal.volume_db, _squeal_vol, 0.3)


func stop_all_race() -> void:
	engine_stop()
	squeal_set(false)
