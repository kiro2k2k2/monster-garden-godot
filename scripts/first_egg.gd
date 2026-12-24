class_name FirstEgg
extends Node3D
## The egg that waits in the middle of the garden of a new player. It cracks a little
## with every click, and after the last one it is ready to open.

## The last click is done, and the egg has shaken long enough.
signal ready_to_open

const CLICKS := 2
const MIDDLE := Vector3(0, 0.55, 0)
const CLICK_RADIUS := 0.85
const SHAKE_SECONDS := 0.7

var clicks := 0
var colors: Array[Color] = []
var model: Node3D

var _time := 0.0
## Counts down after every click.
var _shake := 0.0


func _init(data: MonsterData) -> void:
	# In the colour of the monster inside, like the eggs of the intro.
	colors.assign(ItemModels.egg_colors_for(data))
	model = ItemModels.egg("basic", colors)
	add_child(model)


func _process(delta: float) -> void:
	_time += delta
	# Something inside wants to come out: a few small wobbles, then a break.
	var strength := (0.05 + 0.05 * clicks) * maxf(0.0, sin(_time * 2.6))
	if _shake > 0.0:
		_shake -= delta
		strength = 0.12 + 0.14 * clicks
		if _shake <= 0.0 and clicks >= CLICKS:
			set_process(false)
			ready_to_open.emit()
			return
	model.rotation = Vector3(cos(_time * 13.0) * strength * 0.3, 0.5, sin(_time * 19.0) * strength)


func click() -> void:
	if clicks >= CLICKS:
		return
	clicks += 1
	_shake = SHAKE_SECONDS
	for i in clicks:
		ItemModels.add_crack(model)
	Sound.play("crack")
	Effects.burst(get_parent(), position + Vector3(0, 0.7, 0), colors, 6 * clicks)
