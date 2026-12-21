extends Node
class_name ProxpAudio

var music: AudioStreamPlayer
var sfx: Dictionary = {}

func _ready() -> void:
	music = AudioStreamPlayer.new()
	music.bus = "Master"
	add_child(music)
	for n in ["pulse", "rocket", "emp", "cal50", "explode", "hit", "hurt", "jump", "dash", "ui", "reload", "alarm", "roar", "overheat", "pickup"]:
		var p := "res://assets/audio/sfx_%s.wav" % n
		if ResourceLoader.exists(p):
			sfx[n] = load(p)

func play_music(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if stream is AudioStreamMP3:
		stream.loop = true
	music.stream = stream
	music.volume_db = -8.0
	music.play()

func play(name: String, pitch: float = 1.0) -> void:
	if not sfx.has(name):
		return
	var p := AudioStreamPlayer.new()
	p.stream = sfx[name]
	p.pitch_scale = pitch
	p.volume_db = -4.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
