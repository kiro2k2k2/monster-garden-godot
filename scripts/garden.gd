class_name Garden
extends Node3D
## The garden scene: connects island, monster, camera and menus.

const FIRST_SEED := 132512
const CLICK_RADIUS := 0.85  # size of the monster for mouse clicks

var fruits: Dictionary = {}

var _press_at := Vector2.ZERO

@onready var island: Island = $Island
@onready var monster: Monster = $Monster
@onready var rig: CameraRig = $CameraRig
@onready var hud: Hud = $Hud


func _ready() -> void:
	fruits = Rules.data.start_fruits.duplicate()
	monster.island = island
	monster.become(FIRST_SEED)
	monster.position = island.ground_point(Island.CENTER.x, Island.CENTER.y)
	monster.home_turn = CameraRig.START_YAW
	monster.rotation.y = monster.home_turn
	monster.fed.connect(_on_fed)
	monster.finished_eating.connect(_refresh)
	rig.island = island
	rig.follow_target = monster
	rig.follow_changed.connect(func(on: bool) -> void: hud.toast(Rules.text("follow_on" if on else "follow_off")))
	hud.feed_pressed.connect(feed.bind("apple"))
	hud.refill_pressed.connect(_refill)
	hud.new_monster_pressed.connect(new_monster)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
		elif event.position.distance_to(_press_at) < 6.0 and _is_monster_at(event.position):
			monster.greet()
			Sound.play("hop")
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F:
				feed("apple")
			KEY_N:
				new_monster()
			KEY_SPACE:
				rig.set_following(not rig.following)


## Throws a fruit to the monster. Returns false if that isn't possible right now.
func feed(fruit_id: String) -> bool:
	if monster.is_busy() or fruits.get(fruit_id, 0) <= 0:
		return false
	fruits[fruit_id] -= 1
	monster.wait_for_fruit()
	_refresh()
	Sound.play("throw")

	var camera := rig.camera
	var distance := camera.global_position.distance_to(monster.body.mouth_position()) * 0.85
	var from := camera.project_position(hud.feed_button_center(), distance)
	var fruit := Effects.apple()
	fruit.scale = Vector3.ONE * 1.4
	add_child(fruit)
	var fly := func(t: float) -> void:
		var to := monster.body.mouth_position()
		var top := from.lerp(to, 0.5) + Vector3(0, 1.6, 0)
		fruit.position = from.lerp(top, t).lerp(top.lerp(to, t), t)
		fruit.rotation = Vector3(0, t * 6.0, t * 4.0)
		fruit.scale = Vector3.ONE * lerpf(1.4, 0.8, t * t)
	fly.call(0.0)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, Rules.data.feeding.fly_seconds)
	await tween.finished
	fruit.queue_free()
	monster.eat(fruit_id)
	Sound.play("munch")
	Effects.burst(self, monster.body.mouth_position(), [Color(Rules.fruits[fruit_id].color), Color.WHITE, Color("#ffe27a")])
	return true


func _on_fed(fruit_id: String, old_love: float) -> void:
	for i in 7:
		Effects.heart(self, monster.body.head_position() + Vector3(randf_range(-0.7, 0.7), randf_range(-0.1, 0.6), randf_range(-0.5, 0.5)))
	Sound.play("chime")
	var love := monster.love
	var message := Rules.text("loved_fruit", {"name": monster.monster_name, "fruit": Rules.fruit_name(fruit_id), "love": roundi(love)})
	if floorf(love / 10.0) > floorf(old_love / 10.0):
		message += Rules.text("dash_now", {"seconds": "%.1f" % Rules.dash_cooldown(love)})
	if old_love < Rules.data.love.hearts_float_from and love >= Rules.data.love.hearts_float_from:
		message = Rules.text("so_happy", {"name": monster.monster_name})
	hud.toast(message)
	_refresh()


## Test helper: shows another random monster. Hatching eggs comes in phase 2.
func new_monster() -> void:
	if monster.is_busy():
		return
	monster.become(MonsterLook.random_seed())
	monster.love = Rules.data.love.start
	monster.body.play("hop")
	Effects.burst(self, monster.global_position + Vector3(0, 0.8, 0), [Color.WHITE, Color("#ffe27a"), Color("#ffb3d1")], 22)
	Sound.play("hop")
	_refresh()


## Test helper: the fruit shop comes in phase 2.
func _refill() -> void:
	fruits["apple"] = int(Rules.data.start_fruits.apple)
	_refresh()


func _refresh() -> void:
	hud.show_monster(monster)
	hud.show_apples(int(fruits.get("apple", 0)), monster.is_busy())


func _is_monster_at(screen: Vector2) -> bool:
	var center := monster.global_position + Vector3(0, 0.8, 0)
	var from := rig.camera.project_ray_origin(screen)
	var way := rig.camera.project_ray_normal(screen)
	var along := (center - from).dot(way)
	return along > 0.0 and (from + way * along).distance_to(center) < CLICK_RADIUS
