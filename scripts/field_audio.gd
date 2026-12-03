extends Node

const PAVEMENT_STEPS := ["step", "step_pavement_b", "step_pavement_c"]
const YARD_STEPS := ["step_yard_a", "step_yard_b", "step_yard_c"]

var _ambience := AudioStreamPlayer.new()
var _cues: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last_step := -1


func _ready() -> void:
	for cue in ["street", "save", "key", "gate", "knock", "dog", "paper", "print"] + PAVEMENT_STEPS + YARD_STEPS:
		var path := "res://assets/audio/%s.ogg" % cue
		if ResourceLoader.exists(path):
			_cues[cue] = load(path)
	add_child(_ambience)
	if _cues.has("street"):
		_ambience.stream = _cues.street
	for index in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func outdoors(on: bool, inside_meter: bool = false) -> void:
	if on and _ambience.stream:
		_ambience.volume_db = -14.0 if inside_meter else -8.0
		if not _ambience.playing:
			_ambience.play()
	else:
		_ambience.stop()


func play(cue: String) -> void:
	if cue == "hilo":
		_chirp()
		get_tree().create_timer(0.15).timeout.connect(_chirp)
		get_tree().create_timer(0.30).timeout.connect(_chirp)
		return
	if cue == "step":
		play_footstep("pavement")
	elif cue == "knock":
		_one(cue, 0.0, 1.0)
	else:
		_one(cue, -12.0 if cue == "key" else -6.0, 1.0)


func play_footstep(surface: String) -> void:
	var in_yard := surface == "yard"
	var takes := YARD_STEPS if in_yard else PAVEMENT_STEPS
	_last_step = (_last_step + randi_range(1, takes.size() - 1)) % takes.size()
	_one(takes[_last_step], -12.5 if in_yard else -11.0, randf_range(0.98, 1.02))


func _chirp() -> void:
	_one("save", -9.0, 1.23)


func _one(cue: String, gain: float, pitch: float) -> void:
	if not _cues.has(cue):
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _cues[cue]
	player.volume_db = gain
	player.pitch_scale = pitch
	player.play()
