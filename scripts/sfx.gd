extends Node
## Autoload "Sfx": odtwarza efekty dźwiękowe z folderu res://audio/ i muzykę tła.
## Użycie: Sfx.play("hit")   Sfx.play_music()

const NAMES := ["swing", "whoosh", "hit", "hurt", "slam", "roll", "heal", "roar", "growl", "death", "boss_death", "victory"]
const POOL_SIZE := 12

var streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var music: AudioStreamPlayer
var muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path := "res://audio/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	music = AudioStreamPlayer.new()
	add_child(music)
	if ResourceLoader.exists("res://audio/music.wav"):
		music.stream = load("res://audio/music.wav")
	music.volume_db = -9.0
	music.finished.connect(func(): music.play())


func play(sound: String, volume_db: float = 0.0, pitch_variation: float = 0.06) -> void:
	if muted or not streams.has(sound):
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()


func play_music() -> void:
	if music.stream and not music.playing and not muted:
		music.play()


func fade_music(to_db: float, time: float = 1.5) -> void:
	var tw := create_tween()
	tw.tween_property(music, "volume_db", to_db, time)
