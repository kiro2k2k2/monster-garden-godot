extends SceneTree
## Quick check of the Phase 1 rules. Run from the project folder:
##   godot --headless --fixed-fps 20 -s tests/smoke_test.gd
## Exit code 0 means everything passed.

# Calculated with rng() and genName() from the browser game.
const DICE_12345 := 0.9797282677609473
const NAME_12345 := "PoMi"

var _failed := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var garden: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(garden)
	await process_frame
	var rules: Node = root.get_node("Rules")
	var monster: Node = garden.monster
	var rig: Node = garden.rig
	var island: Node = garden.island

	# Same numbers as the browser game.
	_check("dash cooldown at 0 love is 6.0", is_equal_approx(rules.dash_cooldown(0), 6.0))
	_check("dash cooldown at 19 love is 5.7", is_equal_approx(rules.dash_cooldown(19), 5.7))
	_check("dash cooldown at 100 love is 3.0", is_equal_approx(rules.dash_cooldown(100), 3.0))
	_check("dash cooldown at -100 love is 9.0", is_equal_approx(rules.dash_cooldown(-100), 9.0))
	_check("10 fruits", rules.fruits.size() == 10)

	# Feeding.
	_check("starts with 3 apples", int(garden.fruits.apple) == 3)
	garden.feed("apple")
	garden.feed("apple")  # must be ignored, it is still eating
	await _wait(5.0)
	_check("one apple gives 2 love", is_equal_approx(monster.love, 2.0))
	_check("only one apple is used at a time", int(garden.fruits.apple) == 2)
	for i in 3:
		garden.feed("apple")
		await _wait(4.0)
	_check("3 apples give 6 love, a 4th is not possible", is_equal_approx(monster.love, 6.0) and int(garden.fruits.apple) == 0)
	garden._refill()
	monster.love = 99.0
	garden.feed("apple")
	await _wait(4.0)
	_check("love stops at 100", is_equal_approx(monster.love, 100.0))

	# The selected monster stays where it is.
	var home: Vector3 = monster.position
	var moved := false
	for i in 1200:
		await process_frame
		if i % 100 == 0:
			monster.greet()
		moved = moved or monster.position.distance_to(home) > 0.001
	_check("selected monster stays in the middle", not moved)

	# Looks: same seed, same monster. Names match the browser game.
	_check("random numbers match the browser game", is_equal_approx(MonsterLook.Dice.new(12345).roll(), DICE_12345))
	_check("names match the browser game", MonsterLook.name_from_seed(12345) == NAME_12345)
	var seen := {}
	for i in 300:
		var look := MonsterLook.from_seed(i * 7919)
		seen["%s %s %s %s %s %s" % [look.eyes, look.ears, look.top, look.mouth, look.nose, look.pattern]] = true
	_check("300 seeds give %d different part mixes" % seen.size(), seen.size() > 270)
	for i in 60:
		garden.new_monster()
	_check("60 new monsters in a row build fine", monster.body.get_child_count() == 3)

	# Other monsters may walk around. Three minutes.
	monster.selected = false
	var travelled := 0.0
	var stayed_on_land := true
	var last: Vector3 = monster.position
	for i in 3600:
		await process_frame
		travelled += last.distance_to(monster.position)
		last = monster.position
		if not island.is_walkable(last.x, last.z, 0.4):
			stayed_on_land = false
	_check("monster walks around (%.0f m)" % travelled, travelled > 15.0)
	_check("monster never walks into water or objects", stayed_on_land)

	# Camera limits.
	var inside := true
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.UP, Vector3.DOWN]:
		rig.rotate_view(Vector2(137, -900 if way.y >= 0 else 900))
		for i in 120:
			rig.fly(way, 0.05, true)
			rig.zoom(0.9 if i % 60 < 30 else 1.12)
			await process_frame
			var eye: Vector3 = rig.camera.global_position
			if eye.y < maxf(island.height_at(eye.x, eye.z), 0.0) + 0.3 or eye.length() > 60.0:
				inside = false
	_check("camera stays above ground and near the island", inside)

	print("FAILED: %d" % _failed if _failed else "ALL PASSED")
	quit(1 if _failed else 0)


func _wait(seconds: float) -> void:
	for i in int(seconds * 20):
		await process_frame


func _check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failed += 1
