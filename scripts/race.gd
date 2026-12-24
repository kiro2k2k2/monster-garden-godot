class_name Race
extends Node3D
## One race that you can see and play. RaceSim has the rules, RaceLand the scenery.
## This moves the monsters, the camera and the sounds. The WorldMap waits for "finished".

## With "rank" and "order", or empty if the player went back before the start.
signal finished(result: Dictionary)

enum State { WAITING, COUNTDOWN, RUNNING, OVER }

const MONSTER := preload("res://scenes/monster.tscn")
const HUD := preload("res://scenes/race_hud.tscn")
const SIZE := 0.95
const CHAMPION_SIZE := 1.15
const LANE := 1.45
const FLY_HEIGHT := 2.3
const PITCH := -0.50
const WALL_PITCH := -0.26
## From the side it looks almost straight at the monster.
const SIDE_PITCH := -0.30
## From behind, more of the track ahead can be seen.
const LOOK_AHEAD := 0.09
const BOB := 0.18
const DISTANCE := 14.5
const FOV := 45.0
const MIDDLE := 0.8

var sim: RaceSim
var state := State.WAITING
var hud: RaceHud
var rig := MapCamera.new()
var land: RaceLand
var _title := ""
## The first race of a new player.
var is_first := false
## True while the player holds the nitro key.
var wants_nitro := false

var _runners: Array[Runner] = []
var _countdown := 0.0
## What the player pressed during the countdown: "", "dash" or "perfect". Remembered until GO.
var _start_press := ""
var _world := 1
var _shown_count := 0
var _after := 0.0
var _rule: Dictionary = Rules.data.race
var _marker: MeshInstance3D
## The camera follows the middle of the player's body.
var _focus := Node3D.new()
var _time := 0.0

## The picture of a racer.
class Runner:
	var racer: RaceSim.Racer
	var monster: Monster
	var lane := 0.0
	var style := "run"
	var dash := 0.0
	var nitro := 0.0
	var step_wait := 0.0
	var nitro_wait := 0.0
	var dust_wait := 0.0
	var streak_wait := 0.0
	var has_stopped := false


## "main" is the stat of the race, "row" its row on the map.
## See RaceSim for bosses.
func _init(title: String, parts: Array[String], main: String, row: int, difficulty := "normal") -> void:
	_title = title
	var relics: Array[String] = []
	if main != "first":  # that one comes before the first map
		relics = Game.run.relics
		_world = Game.run.world
	sim = RaceSim.new(parts, Game.selected, relics, main, row, difficulty, _world)
	is_first = main == "first"
	sim.happened.connect(_on_happened)


func _ready() -> void:
	land = RaceLand.new(sim.track, _world)
	add_child(land)
	var lanes := [0, 1, 4, 5]
	lanes.shuffle()
	# The player runs in the middle.
	var middle := [2, 3]
	middle.shuffle()
	lanes = [middle[0], middle[1]] + lanes
	for i in sim.racers.size():
		var runner := Runner.new()
		runner.racer = sim.racers[i]
		runner.lane = (lanes[i] - 2.5) * LANE
		runner.monster = MONSTER.instantiate()
		add_child(runner.monster)
		runner.monster.setup(runner.racer.data, null)
		runner.monster.home_turn = PI
		runner.monster.appear_at(_target(runner), true, SIZE * (CHAMPION_SIZE if runner.racer.is_champion else 1.0))
		if runner.racer.is_champion:
			_add_boss_mark(runner.monster)
		_runners.append(runner)
	var arrow := MeshPainter.new()
	arrow.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(0.26, 0.34), Vector2(0.11, 0.35), Vector2(0.11, 0.58), Vector2(0, 0.6)]), PackedColorArray([Color("#ffb81f"), Color("#ffd93a"), Color("#ffd93a"), Color("#fff3a0")]), Basis.IDENTITY, 16)
	_marker = arrow.add_to(self, Vector3.ZERO, MeshPainter.toon(true, 0.0, 0.5, 0.0))
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rig)
	add_child(_focus)
	_focus.position = _runners[0].monster.position
	rig.target = _focus
	rig.height = MIDDLE
	rig.is_stiff = true
	rig.pitch = -0.34
	rig.start_distance = DISTANCE
	rig.distance = 8.0
	rig.look_ahead = 0.0
	rig.yaw = PI + 0.75  # first from the front, so the faces can be seen
	rig.jump_to_target()
	rig.camera.make_current()
	hud = HUD.instantiate()
	add_child(hud)
	hud.setup(sim)
	hud.window_opened.connect(func(open: bool) -> void: rig.keys_enabled = not open)
	hud.start_wanted.connect(start)
	hud.back_wanted.connect(func() -> void: finished.emit({}))
	hud.dash_wanted.connect(dash)
	hud.nitro_held.connect(func(on: bool) -> void: wants_nitro = on)
	hud.show_intro(_title, is_first)


func _add_boss_mark(monster: Monster) -> void:
	var mark := MapStop.picture("boss", 0.75)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.position.y = 2.35
	monster.add_child(mark)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("see_through", Vector4.ZERO)


func start() -> void:
	if state != State.WAITING:
		return
	state = State.COUNTDOWN
	_countdown = _rule.countdown
	rig.yaw = 0.0
	rig.distance = DISTANCE
	hud.show_race()
	land.lift_start_sign()
	Sound.play_race()


func dash() -> void:
	if state == State.RUNNING:
		sim.dash()
	elif state == State.COUNTDOWN and _start_press == "":
		_start_press = RaceSim.start_press(_countdown)
		if _start_press != "":  # too early counts as not pressed
			hud.show_start_press(_start_press)
			Sound.play("bright" if _start_press == "perfect" else "click", -10.0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.25)
	_time += delta
	match state:
		State.COUNTDOWN:
			_countdown -= delta
			hud.start_meter.level = RaceSim.start_level(_countdown)
			var count := ceili(_countdown)
			if _countdown <= 0.0:
				_go()
			elif count != _shown_count and count <= 3:
				_shown_count = count
				hud.big_text(str(count), 0.9)
				Sound.play_pitched("race_peep", -7.0, [1.0, 1.335, 1.123, 1.0][count])
		State.RUNNING:
			_run(delta)
	for runner in _runners:
		_show(runner, delta)
	var is_clear := state in [State.COUNTDOWN, State.RUNNING] and not sim.player.is_finished
	var middle := _runners[0].monster.position + Vector3(0, MIDDLE, 0)
	RenderingServer.global_shader_parameter_set("see_through", Vector4(middle.x, middle.y, middle.z, float(is_clear)))
	# It doesn't go up and down with the wings.
	_focus.position = _runners[0].monster.position
	if sim.track.kind_at(sim.player.distance) == "fly":
		_focus.position.y -= _bob(_runners[0])
	_marker.position = _runners[0].monster.position + Vector3(0, 2.35 + 0.12 * sin(_time * 5.0), 0)
	_marker.rotation.y = _time * 2.0
	_marker.visible = state in [State.COUNTDOWN, State.RUNNING] and not sim.player.is_finished
	var you := _runners[0]
	land.sea.position = Vector3(0, RaceLand.SEA + you.monster.position.y * 0.92, 0)
	if state != State.WAITING:
		var is_climbing := sim.track.is_on_wall(sim.player.distance) or sim.track.is_on_wall(sim.player.distance + 2.5)
		if not sim.player.is_finished:
			# 0 from behind, 1 from the side or the front.
			var turned := smoothstep(0.0, 1.0, 1.0 - cos(rig.shown_yaw()))
			rig.pitch = lerpf(WALL_PITCH if is_climbing else PITCH, SIDE_PITCH, turned)
			rig.look_ahead = LOOK_AHEAD * (1.0 - turned)
		rig.fov = FOV + 7.0 * you.nitro + 3.0 * you.dash
	hud.refresh(delta, state == State.RUNNING)


func _go() -> void:
	state = State.RUNNING
	hud.big_text(Rules.text("race_go"), 0.9)
	Sound.play("race_go", -6.0)
	for runner in _runners:
		runner.monster.start_travel("run")
	hud.start_meter.hide()
	if _start_press != "":
		sim.dash(_rule.start.perfect_boost if _start_press == "perfect" else 0.0)


func _run(delta: float) -> void:
	# When the player is done, the others hurry.
	var left: float = delta * (_rule.fast_forward if sim.player.is_finished else 1.0)
	while left > 0.0:
		sim.step(minf(left, 0.034), wants_nitro)
		left -= 0.034
	if sim.is_over():
		_after += delta
		if _after > 1.6 and state != State.OVER:
			state = State.OVER
			finished.emit({"rank": sim.rank(sim.player), "order": sim.order()})
	elif sim.player.is_finished:
		_after += delta
		if _after > _rule.longest_wait:
			sim.finish_all()
			_after = 0.0


# --- the monsters ---

func _target(runner: Runner) -> Vector3:
	var distance := runner.racer.distance
	var place := sim.track.place(distance)
	var height := place.y
	match sim.track.kind_at(distance):
		"swim":
			height -= 1.0
		"fly":
			height += FLY_HEIGHT + _bob(runner)
	return Vector3(runner.lane, height, -place.x)


func _bob(runner: Runner) -> float:
	return BOB * sin(_time * 2.5 + runner.lane * 2.0)


func _show(runner: Runner, delta: float) -> void:
	var monster := runner.monster
	var racer := runner.racer
	var target := _target(runner)
	var on_wall := sim.track.is_on_wall(racer.distance)
	monster.position.x = target.x
	monster.position.z = lerpf(monster.position.z, target.z, minf(1.0, delta * 10.0))
	monster.position.y = lerpf(monster.position.y, target.y, minf(1.0, delta * (14.0 if on_wall else 6.0)))
	if state != State.RUNNING or runner.has_stopped:
		return
	var is_moving := not racer.is_finished or racer.speed > 0.7
	if not is_moving:
		_stop(runner)
		return
	monster.rotation.y = rotate_toward(monster.rotation.y, PI, delta * 8.0)
	var style := sim.track.kind_at(racer.distance)
	if style == "climb" and not on_wall:
		style = "run"
	var body := monster.body
	if style != runner.style:
		if style == "swim" or runner.style == "swim":
			_splash(monster.position, 12, 1.4)
		runner.style = style
		body.travel = style
		body.travel_amount = 0.3
	body.travel_amount = move_toward(body.travel_amount, 1.0, delta * 3.5)
	body.pace = clampf(0.7 + racer.speed * 0.055, 0.8, 1.7)
	var is_thunder := racer.is_player and sim.is_thunder_on()
	runner.dash = move_toward(runner.dash, 1.0 if racer.is_dashing or is_thunder else 0.0, delta * 7.0)
	runner.nitro = move_toward(runner.nitro, 1.0 if racer.is_using_nitro else 0.0, delta * 9.0)
	body.dash = runner.dash
	body.nitro = runner.nitro
	body.thunder = move_toward(body.thunder, 1.0 if is_thunder else 0.0, delta * 4.0)
	_make_effects(runner, delta)
	_make_sounds(runner, delta)


## Behind the finish line: the first three are happy.
func _stop(runner: Runner) -> void:
	runner.has_stopped = true
	var body := runner.monster.body
	for value: String in ["dash", "nitro", "thunder"]:
		body.set(value, 0.0)
	body.pace = 1.0
	runner.monster.arrive()
	runner.monster.home_turn = 0.0
	if sim.rank(runner.racer) <= 3:
		runner.monster.celebrate(30.0)
	else:
		runner.monster.perform("shy")


func _make_effects(runner: Runner, delta: float) -> void:
	var at := runner.monster.position
	runner.streak_wait -= delta
	if runner.dash > 0.5 and runner.style in ["run", "fly"] and runner.streak_wait <= 0.0:
		runner.streak_wait = 0.05
		# Around the monster, not in front of it.
		var side := Vector2.from_angle(randf_range(-0.4, PI + 0.4)) * randf_range(0.75, 1.15)
		Effects.streak(self, at + Vector3(side.x, 0.75 + side.y * 0.8, -0.6), Vector3(0, 0, 8.0), 0.34)
	runner.dust_wait -= delta
	if runner.dust_wait > 0.0 or absf(at.z - _runners[0].monster.position.z) > 22.0:
		return
	match runner.style:
		"run":
			runner.dust_wait = 0.18
			Effects.puff(self, at + Vector3(randf_range(-0.2, 0.2), 0.06, 0.2), Color("#f0dcb0"), Vector3(randf_range(-0.3, 0.3), 0.6, 1.2), 0.45, 1.7)
		"swim":
			runner.dust_wait = 0.13
			_splash(at, 1, 0.9)
		"climb":
			runner.dust_wait = 0.26
			Effects.puff(self, at + Vector3(randf_range(-0.4, 0.4), 0.6, -0.4), Color("#d8c0a0"), Vector3(0, -1.6, 0.5), 0.6, 1.5)
		"fly":
			runner.dust_wait = 0.2
			Effects.puff(self, at + Vector3(randf_range(-0.7, 0.7), 0.4, 0.4), Color.WHITE, Vector3(0, -0.4, 1.4), 0.7, 1.5)
	if runner.racer.is_player and is_struggling():
		Effects.puff(self, runner.monster.body.head_position() + Vector3(randf_range(-0.4, 0.4), 0, 0.1), Color("#7fd0ff"), Vector3(randf_range(-0.6, 0.6), 1.1, 0.8), 0.5, 1.6)


func _splash(at: Vector3, count: int, power: float) -> void:
	var level := sim.track.levels[sim.track.part_at(sim.player.distance)]
	for i in count:
		Effects.puff(self, Vector3(at.x + randf_range(-0.6, 0.6), roundf(maxf(level, at.y) * 2.0) / 2.0 + RaceLand.WATER if count > 1 else at.y + 0.7, at.z + randf_range(-0.8, 0.4)),
			[Color.WHITE, Color("#a8f0f8")].pick_random(), Vector3(randf_range(-0.8, 0.8), randf_range(0.8, 1.8), randf_range(-0.3, 1.0)) * power, 0.5, 1.6)


## Much slower here than the rivals.
func is_struggling() -> bool:
	var stat := sim.track.parts[sim.track.part_at(sim.player.distance)]
	return not sim.player.is_finished and sim.player.speed > 0.0 and sim.player.speed / maxf(1.0, sim.rival_speed(stat)) < 0.82


# --- sounds ---

## Every movement has its own soft sound. Rivals are only heard when they are near.
func _make_sounds(runner: Runner, delta: float) -> void:
	var loud := 0.55
	if not runner.racer.is_player:
		var away := runner.monster.position.distance_to(_runners[0].monster.position)
		loud = 0.33 * pow(maxf(0.0, 1.0 - away / 11.0), 2.0)
	if loud < 0.02 or runner.racer.is_finished:
		return
	var speed := runner.racer.speed + 1.5
	runner.step_wait -= delta
	if runner.step_wait <= 0.0 and runner.style != "run":  # steps come from the body
		runner.step_wait = {"climb": clampf(2.8 / speed, 0.2, 0.5), "swim": clampf(4.0 / speed, 0.3, 0.65), "fly": clampf(3.4 / speed, 0.3, 0.55)}[runner.style]
		Sound.play_pitched("race_" + runner.style, linear_to_db(loud) - 9.0, randf_range(0.9, 1.12))
	runner.nitro_wait -= delta
	if runner.racer.is_using_nitro and runner.nitro_wait <= 0.0:
		runner.nitro_wait = 0.16
		Sound.play_pitched("race_nitro", linear_to_db(loud) - 9.0, randf_range(0.95, 1.05))


func _on_happened(what: String, racer: RaceSim.Racer) -> void:
	var you := _runners[0].monster
	match what:
		"dash":
			Sound.play("race_dash", -9.0)
			for i in 10:
				Effects.puff(self, you.position + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.2), 0.5), Color.WHITE, Vector3(randf_range(-0.8, 0.8), 0.4, randf_range(2.5, 5.0)), 0.5, 2.4)
		"storm":
			Sound.play("race_zap", -11.0)
			for runner in _runners:
				if not runner.racer.is_player:
					for i in 6:
						Effects.puff(self, runner.monster.position + Vector3(randf_range(-0.3, 0.3), 1.5 + i * 0.22, 0), Color("#fff06a"), Vector3(0, -1.6, 0), 0.4, 2.2)
		"gas":
			Sound.play("poof", -12.0)
			for i in 12:
				Effects.puff(self, you.position + Vector3(randf_range(-0.5, 0.5), 0.4, 0.8), Color("#9bc83a"), Vector3(randf_range(-0.9, 0.9), 0.6, randf_range(0.8, 2.6)), 1.1, 3.6)
		"recharged":
			Sound.play("bright", -12.0)
			Effects.burst(self, you.position + Vector3(0, 1.2, 0), [Color("#9fe0ff"), Color.WHITE], 12)
		"section":
			var part := sim.track.part_at(racer.distance)
			var kind := sim.track.parts[part]
			if part > 0 and kind != sim.track.parts[part - 1]:
				hud.big_text(Rules.text("race_section_" + kind), 1.5)
		"finished":
			if racer.is_player:
				_finish(sim.rank(racer))


func _finish(rank: int) -> void:
	if _start_press == "perfect":
		Game.count_perfect_start()
	var is_good := rank <= 3
	hud.big_text(Rules.text("race_finished", {"place": hud.place_name(rank)}), 2.4)
	Sound.play_jingle("win" if is_good else "lose")
	rig.yaw = PI - 0.4  # to its face
	rig.pitch = -0.34
	rig.distance = 10.0
	rig.look_ahead = 0.0
	if is_good:
		var place := sim.track.place(sim.track.length)
		for side: float in [-1.0, 1.0]:
			Effects.burst(self, Vector3(side * 4.5, place.y + 3.0, -place.x), [Color("#ffd93a"), Color("#ff7a9a"), Color("#8fd0ff"), Color("#8af0a0"), Color.WHITE], 40, 3.0)
