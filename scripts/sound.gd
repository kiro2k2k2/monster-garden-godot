extends Node
## Music, short sound effects by name (Sound.play("munch")) and monster sounds.

const NAMES: Array[String] = ["munch", "chime", "throw", "crack", "land", "hatch", "bright", "dark", "coin", "click", "poof", "swish", "slap",
	"race_climb", "race_swim", "race_fly", "race_nitro", "race_dash", "race_peep", "race_go", "race_zap", "portal"]
const STEPS := 3
## Seconds, see tools/make_intro_music.py.
const INTRO_LOOP := 11.25
## The volume slider positions at which the files sound as they are.
const FULL_MUSIC := 1.45
const FULL_SOUNDS := 0.8

## The song that plays now, see data/songs.json.
var song := ""

var _sounds: Dictionary = {}
var _moves: Dictionary = {}
var _steps: Array[AudioStream] = []
var _music := AudioStreamPlayer.new()


func _ready() -> void:
	for bus: String in ["Music", "Sounds"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for sound in NAMES:
		_sounds[sound] = load("res://assets/sounds/%s.wav" % sound)
	for emote: String in MonsterBody.IDLES + MonsterBody.EMOTES + ["tap", "slapped"]:
		_moves[emote] = load("res://assets/sounds/moves/%s.ogg" % emote)
	for i in STEPS:
		_steps.append(load("res://assets/sounds/moves/step%d.ogg" % i))
	_music.bus = "Music"
	add_child(_music)


func play(sound: String, volume_db := -8.0) -> void:
	_play_once(_sounds[sound], volume_db, 1.0)


func play_pitched(sound: String, volume_db: float, pitch: float) -> void:
	_play_once(_sounds[sound], volume_db, pitch)


## A soft footstep.
func step(volume_db: float) -> void:
	_play_once(_steps.pick_random(), volume_db, randf_range(0.9, 1.15))


## The sound of a monster animation, or null if it has none.
func move(emote: String) -> AudioStream:
	return _moves.get(emote)


## The music of the intro. Its first part plays only once.
func play_intro() -> void:
	song = ""
	_play_music("intro", true, INTRO_LOOP)


## The song of the races. It isn't in the jukebox.
func play_race() -> void:
	song = ""
	_play_music("race", true)


## "win" or "lose". The song stops for it.
func play_jingle(id: String) -> void:
	song = ""
	_play_music(id, false)


func song_position() -> float:
	return _music.get_playback_position() if _music.playing else 0.0


func seek(seconds: float) -> void:
	if _music.playing:
		_music.seek(seconds)


func play_song(id: String) -> void:
	if id == song and _music.playing:
		return
	song = id
	_play_music(Rules.songs[id].file, true)


func _play_music(file: String, loops: bool, loop_from := 0.0) -> void:
	var stream: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % file)
	stream.loop = loops
	stream.loop_offset = loop_from
	_music.stream = stream
	_music.play()


## Both go from 0 to 1.
func set_volumes(music: float, sounds: float) -> void:
	_set_bus("Music", music / FULL_MUSIC)
	_set_bus("Sounds", sounds / FULL_SOUNDS)


func _set_bus(bus: String, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, volume <= 0.0)


func _play_once(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = "Sounds"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
