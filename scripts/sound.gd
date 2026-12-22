extends Node
## Plays short sound effects by name: Sound.play("munch").

const NAMES: Array[String] = ["munch", "chime", "hop", "throw", "crack", "land", "hatch", "bright", "dark", "coin", "click", "poof"]

var _sounds: Dictionary = {}


func _ready() -> void:
	for sound in NAMES:
		_sounds[sound] = load("res://assets/sounds/%s.wav" % sound)


func play(sound: String, volume_db := -8.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _sounds[sound]
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
