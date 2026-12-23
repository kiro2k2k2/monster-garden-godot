class_name WorldMap
extends Node3D
## The world map: shows the land, moves the selected monster from stop to stop and
## asks Game what it finds there.

signal closed
## The last world is won and the ending is over.
signal completed

const MONSTER := preload("res://scenes/monster.tscn")
const HUD := preload("res://scenes/map_hud.tscn")
const CLICK_RADIUS := 1.9
const DISTANCE := 27.0  # the islet of the Special Boss is in the picture
const PITCH := -0.88
const LOOK_AHEAD := 0.15
const PLACE_IN_FRONT := 0.06  # height of the stone place

## True while the monster is on its way or finds something.
var busy := true
var land: MapLand
var monster: Monster
var rig := MapCamera.new()
var hud: MapHud
## The race that runs now, or null.
var race: Race
## The ending while it runs.
var ending: Ending
## Shows nothing but the ending. Then it changes nothing.
var is_preview := false

var _press_at := Vector2.ZERO


func _ready() -> void:
	rig.start_distance = DISTANCE
	rig.max_distance = 110.0  # the whole island
	rig.look_ahead_far = 0.07
	add_child(rig)
	hud = HUD.instantiate()
	add_child(hud)
	hud.window_opened.connect(func(open: bool) -> void: rig.keys_enabled = not open)
	hud.free_camera_wanted.connect(rig.set_free)
	rig.free_changed.connect(hud.show_free_camera)
	hud.back_wanted.connect(func() -> void:
		if not busy:
			_point_at(MapHud.NOWHERE)
			closed.emit())
	hud.restart_wanted.connect(func(world: int) -> void: new_map(false, world))
	hud.go_wanted.connect(go)
	hud.stop_chosen.connect(func(_stop: Vector2i) -> void: _refresh())
	monster = MONSTER.instantiate()
	add_child(monster)
	monster.setup(Game.selected, null)
	Game.changed.connect(_refresh)
	if is_preview:
		hud.hide()
		await _build()
		_play_ending()
	else:
		_build()


## The random land takes a moment to build, so a cover hides it.
func _build(through_portal := false) -> void:
	busy = true
	rig.set_free(false)
	hud.cover(true, through_portal)
	for i in 2:
		await get_tree().process_frame
	if land:
		land.free()
	var was_swapped := not is_preview and Game.enter_world()
	land = MapLand.new(Game.run)
	LandTheme.paint_sky(get_viewport(), Game.run.world)
	add_child(land)
	rig.flight.ground = func(x: float, z: float) -> float: return maxf(land.height_at(x, z), MapWay.WATER)
	rig.flight.room = land.camera_room()
	var at := land.place_of(Game.run.place)
	monster.home_turn = 0.0
	monster.appear_at(Vector3(at.x, MapWay.LEVEL + PLACE_IN_FRONT, at.y), true)
	land.islet.target = monster
	land.islet.is_gone = Game.run.special_used
	land.islet.jump_to_target()
	rig.target = monster
	rig.pitch = PITCH
	rig.look_ahead = LOOK_AHEAD
	# The next stops are in the picture even where the ways are longer.
	rig.start_distance = DISTANCE * maxf(1.0, land.row_length / 15.2)
	rig.reset()
	rig.jump_to_target()
	rig.camera.make_current()
	hud.cover(false)
	if through_portal:
		_refresh()
		await _come_out_of_portal()
	busy = false
	_refresh()
	if was_swapped:
		hud.toast(Rules.text("rivals_swapped", {"name": Game.selected.name}))


func _refresh() -> void:
	if not land:
		return
	var open := Game.run.open_stops()
	hud.refresh(busy)
	land.islet.is_gone = Game.run.special_used
	for stop: Vector2i in land.stops:
		var state := MapStop.State.LOCKED
		if stop == MapLand.SPECIAL:
			state = MapStop.State.DONE if Game.run.special_used else MapStop.State.OPEN
		elif stop == Game.run.place or stop in Game.run.cleared:
			state = MapStop.State.DONE
		elif stop in open and not busy:
			state = MapStop.State.OPEN
		land.stops[stop].show_state(state)
		land.stops[stop].is_chosen = stop == hud.chosen()


func _set_busy(on: bool) -> void:
	busy = on
	if on:
		_point_at(MapHud.NOWHERE)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if busy or hud.is_window_open():
		return
	if event is InputEventMouseMotion:
		_point_at(_stop_at(event.position) if event.button_mask == 0 else MapHud.NOWHERE)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
		elif Phone.is_tap(event, _press_at):
			var stop := _stop_at(event.position)
			if stop == MapHud.NOWHERE and _hits(event.position, monster.global_position + Vector3(0, 0.8, 0), 0.85):
				monster.greet()
			else:
				hud.show_stop(stop)


## The stop at this place of the screen, or NOWHERE. The flag at the beginning of a
## way belongs to its stop too.
func _stop_at(screen: Vector2) -> Vector2i:
	for stop: Vector2i in land.stops:
		if stop == MapLand.SPECIAL and land.islet.is_gone:
			continue
		if stop != Game.run.place and stop != MapRun.START and _hits(screen, land.stops[stop].global_position + Vector3(0, 0.7, 0), CLICK_RADIUS):
			return stop
	for i in land.ways.size():
		if land.ways[i].from == Game.run.place and _hits(screen, land.flags[i].global_position + Vector3(0, 1.75, 0), 0.8):
			return land.ways[i].to
	return MapHud.NOWHERE


func _point_at(stop: Vector2i) -> void:
	for other: Vector2i in land.stops:
		land.stops[other].is_pointed_at = other == stop
	Input.set_default_cursor_shape(Input.CURSOR_ARROW if stop == MapHud.NOWHERE else Input.CURSOR_POINTING_HAND)


func _hits(screen: Vector2, middle: Vector3, radius: float) -> bool:
	var from := rig.camera.project_ray_origin(screen)
	var way := rig.camera.project_ray_normal(screen)
	var along := (middle - from).dot(way)
	return along > 0.0 and (from + way * along).distance_to(middle) < radius


# --- stops ---

## Go! was pressed. A race comes before the way, everything else after it.
func go(stop: Vector2i, difficulty: String) -> void:
	if busy:
		return
	if stop == MapLand.SPECIAL:
		if not Game.run.special_used:
			_run_special()
		return
	if stop not in Game.run.open_stops():
		return
	var kind := Game.run.kind(stop)
	if Game.run.is_race(stop) or kind == "boss":
		_run_race(stop, difficulty if kind == "boss" else "normal")
		return
	_set_busy(true)
	await _travel(stop)
	match kind:
		"chest":
			var found := Game.open_chest(stop)
			_celebrate(1.6, [Color("#ffd93a"), Color.WHITE, Color("#c88aff")])
			await get_tree().create_timer(0.7).timeout
			await hud.show_found(Rules.text("map_chest"), found)
		"relic":
			var list := Game.roll_relics()
			var id := "" if list.is_empty() else await hud.choose_relic(list)
			var found := Game.take_relic(stop, id)
			_celebrate(1.4, [Color("#8ff5ea"), Color.WHITE])
			if id == "":
				await hud.show_found(Rules.text("map_relic"), found)
			else:
				hud.toast(Rules.text("relic_taken", {"name": Rules.item_name(Rules.relics[id])}))
		"rest":
			await _use_resting_spot(stop)
	_set_busy(false)


## Either a rest or a mini race. The monster is already there.
func _use_resting_spot(stop: Vector2i) -> void:
	var result := {}
	while result.is_empty():  # Back returns to the choice
		var stat := await hud.ask_rest()
		if stat == "":
			await _sleep(stop)
			return
		var parts: Array[String] = []
		parts.resize(int(Rules.data.map.mini_race.parts))
		parts.fill(stat)
		result = await _show_race(Race.new(Rules.text("mini_race_title", {"stat": Rules.text("stat_" + stat)}), parts, stat, stop.y))
		if not result.is_empty():
			var tired := Game.count_race()
			var found := Game.finish_mini_race(stop, stat, result.rank)
			if result.rank <= 3:
				_celebrate(1.8, [Color("#ffd93a"), Color.WHITE, MapStop.color_of(stat)])
				await get_tree().create_timer(1.0).timeout
			await hud.show_found(hud.result_title(result.rank), found, result.order, "mini_race_outside")
			if tired:
				_say_tired()


func _sleep(stop: Vector2i) -> void:
	var healed := Game.rest(stop)
	monster.perform("sleepy")
	await get_tree().create_timer(MonsterBody.LENGTH.sleepy).timeout
	Sound.play("chime")
	hud.toast(Rules.text("rested" if healed else "rested_full"))
	if healed:
		for i in 6:
			Effects.heart(self, monster.body.head_position() + Vector3(randf_range(-0.7, 0.7), randf_range(-0.1, 0.5), randf_range(-0.4, 0.4)))


func _run_race(stop: Vector2i, difficulty: String) -> void:
	_set_busy(true)
	var kind := Game.run.kind(stop)
	var title := hud.long_name(kind)
	if kind == "boss":
		title += " · " + Rules.text("boss_" + difficulty)
	var result := await _show_race(Race.new(title, Game.run.track(stop), kind, stop.y, difficulty))
	_set_busy(false)
	if result.is_empty():
		hud.show_stop(stop)
		return
	var tired := Game.count_race()
	await finish_race(stop, result.rank <= 3, difficulty, result)
	if tired:
		_say_tired()


func _run_special() -> void:
	_set_busy(true)
	var special := Race.new(hud.long_name("special"), Game.run.special_track, "special", 0)
	var egg := special.sim.racers[1].egg
	var result := await _show_race(special)
	_set_busy(false)
	if result.is_empty():
		hud.show_stop(MapLand.SPECIAL)
		return
	var tired := Game.count_race()
	await finish_special(result.rank == 1, egg, result.order)
	if tired:
		_say_tired()


func _say_tired() -> void:
	hud.toast(Rules.text("stamina_less", {"name": Game.selected.name, "stamina": Rules.number(Game.selected.stats.stamina)}))


## Hides the map until the race is over. The result is empty if the player went back.
func _show_race(new_race: Race) -> Dictionary:
	hud.cover(true)
	for i in 2:
		await get_tree().process_frame
	race = new_race
	add_child(race)
	race.hud.flash()
	_rest(true)
	var result: Dictionary = await race.finished
	race.queue_free()
	race = null
	_rest(false)
	hud.cover(false)
	rig.camera.make_current()
	Sound.play_song(Game.settings.song)
	return result


func _rest(on: bool) -> void:
	for node: Node in [land, monster, rig, hud]:
		node.visible = not on
		node.process_mode = PROCESS_MODE_DISABLED if on else PROCESS_MODE_INHERIT


## "result" comes from a Race.
func finish_race(stop: Vector2i, won: bool, difficulty: String, result := {}) -> void:
	if busy:
		return
	_set_busy(true)
	var rank: int = result.get("rank", 1)
	if won:
		var found := Game.win_race(stop, rank, difficulty)
		_celebrate(1.8, [Color("#ffd93a"), Color.WHITE, MapStop.color_of(Game.run.kind(stop))])
		await get_tree().create_timer(1.0).timeout
		await hud.show_found(Rules.text("race_won") if result.is_empty() else hud.result_title(rank), found, result.get("order", []))
		await _travel(stop)
		if stop == Game.run.boss():
			_celebrate(3.0, [Color("#ffd93a"), Color.WHITE, Color("#ff6a4a"), Color("#8fd0ff")])
			await get_tree().create_timer(1.2).timeout
			if Rules.is_last_world(Game.run.world):
				_play_ending()
				return
			var next := Rules.world_after(Game.run.world)
			await hud.tell("map_cleared", "map_cleared_text", "map_next",
				{"world": Rules.world_name(Game.run.world), "next": Rules.world_name(next)})
			await _go_into_portal()
			Game.new_map(true, next)
			_build(true)
			return
	else:
		Game.lose_race()
		if not result.is_empty():
			await hud.show_found(hud.result_title(rank), {}, result.order)
		await _be_sad()
		if Game.run.lives <= 0:
			await hud.tell("map_over", "map_over_text", "map_start_over")
			new_map(false)
			return
		hud.toast(Rules.text("race_lost", {"lives": Game.run.lives}))
	_set_busy(false)


func finish_special(won: bool, egg: String, order: Array) -> void:
	if busy:
		return
	_set_busy(true)
	var found := Game.finish_special(won, egg)
	if won:
		_celebrate(1.8, [Color("#d9b8ff"), Color("#ffd93a"), Color.WHITE])
		await get_tree().create_timer(1.0).timeout
		await hud.show_found(Rules.text("special_won"), found, order)
	else:
		monster.perform("shy")
		await hud.show_found(Rules.text("special_lost"), {}, order, "special_lost_text")
	_set_busy(false)


func new_map(keep: bool, world := 1) -> void:
	Game.new_map(keep, world)
	_build()


# --- the portal to the next world ---

## A portal opens in the gate of the boss and takes the monster along.
func _go_into_portal() -> void:
	rig.set_free(false)
	hud.hide()
	rig.keys_enabled = false
	var from := monster.position
	var portal := Portal.new()
	portal.position = from + Vector3(0, 1.75, -1.9)
	add_child(portal)
	portal.open()
	var focus := Node3D.new()
	focus.position = from + Vector3(0, 0.7, -1.0)
	add_child(focus)
	rig.target = focus
	rig.yaw = rig.shown_yaw() + wrapf(0.55 - rig.shown_yaw(), -PI, PI)
	rig.pitch = -0.22
	rig.distance = 9.0
	rig.look_ahead = 0.0
	Sound.play("portal", -7.0)
	monster.start_travel("fly")
	var time := 0.0
	while time < 3.45:
		await get_tree().process_frame
		time += get_process_delta_time()
		var way := smoothstep(1.1, 3.4, time)
		monster.position = from + Vector3(0, 1.0 * smoothstep(1.1, 1.9, time) + sin(time * 3.0) * 0.05 * (1.0 - way), -1.9 * way)
		monster.rotation.y = lerp_angle(monster.rotation.y, PI, 0.1) if time < 1.3 else PI + pow(time - 1.3, 2.0) * 2.2
		monster.scale = Vector3.ONE * maxf(0.02, 1.0 - 0.95 * smoothstep(2.7, 3.45, time))
		monster.body.travel_amount = smoothstep(1.0, 1.6, time)
	monster.hide()
	Effects.burst(self, portal.position, [Color.WHITE, Portal.VIOLET, Portal.BLUE], 40, 3.0)
	portal.close()
	hud.show()
	hud.flash()
	await get_tree().create_timer(0.45).timeout
	portal.queue_free()
	focus.queue_free()


## The other side: the monster hops out onto the new island.
func _come_out_of_portal() -> void:
	var at := monster.position
	monster.hide()
	var portal := Portal.new()
	portal.position = at + Vector3(0, 1.75, -1.7)
	add_child(portal)
	portal.open()
	await get_tree().create_timer(0.7).timeout
	Sound.play("bright")
	Effects.burst(self, portal.position, [Color.WHITE, Portal.VIOLET, Portal.BLUE], 24, 1.6)
	monster.show()
	var jump := func(t: float) -> void:
		monster.position = at + Vector3(0, 0.9 * (1.0 - t) + 0.9 * sin(t * PI), -1.7 * (1.0 - t))
		monster.scale = Vector3.ONE * lerpf(0.1, 1.0, minf(1.0, t * 1.6))
	jump.call(0.0)
	var tween := create_tween()
	tween.tween_method(jump, 0.0, 1.0, 0.7)
	await tween.finished
	portal.close()
	_celebrate(1.4, [Portal.VIOLET, Portal.BLUE, Color.WHITE])
	hud.toast(Rules.text("world_arrived", {"world": Rules.world_name(Game.run.world)}))
	await get_tree().create_timer(0.9).timeout
	portal.queue_free()
	rig.keys_enabled = true


# --- the end of the game ---

func _play_ending() -> void:
	busy = true
	await _leave_on_dragon()
	for i in 2:
		await get_tree().process_frame
	ending = Ending.new(Game.selected)
	add_child(ending)
	_rest(true)
	await ending.finished
	ending.queue_free()
	ending = null
	if not is_preview:
		Game.new_map(false)
	completed.emit()


## The red dragon comes out of the sky and stops in front of the monster, which jumps on
## its back. Then they fly away.
func _leave_on_dragon() -> void:
	rig.set_free(false)
	hud.hide()
	rig.keys_enabled = false
	var from := monster.position
	var dragon := SkyDragon.new()
	dragon.position = from
	var points: Array[Vector3] = [Vector3(-30, 40, -62), Vector3(-27, 26, -40), Vector3(-22, 14, -18), Vector3(-13, 5.0, -1.5), Vector3(-6, 1.7, 3.0), Vector3(0, 1.2, 3.6), Vector3(6, 1.9, 3.4),
		Vector3(13, 4.5, 0.5), Vector3(20, 9.0, -8), Vector3(26, 16, -24), Vector3(30, 26, -46), Vector3(32, 36, -72)]
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		dragon.path.add_point(points[i], -along, along)
	# It stops when the seat is in front of the monster.
	var stop := dragon.path.get_closest_offset(Vector3(0, 1.2, 3.6)) + Ending.SEAT
	add_child(dragon)
	var focus := Node3D.new()
	focus.position = from + Vector3(1.5, 0.6, 1.0)
	add_child(focus)
	rig.target = focus
	rig.yaw = rig.shown_yaw() + wrapf(0.3 - rig.shown_yaw(), -PI, PI)
	rig.pitch = -0.36
	rig.distance = 17.0
	rig.look_ahead = 0.0
	Sound.play("portal", -7.0)
	monster.home_turn = rig.yaw
	const COME := 3.2
	const JUMP := 4.0
	const SIT := 4.75
	const GO := 5.3
	const END := 7.8
	var time := 0.0
	var is_up := false
	while time < END:
		await get_tree().process_frame
		time += get_process_delta_time()
		var late := 1.0 - minf(time / COME, 1.0)
		var away := maxf(time - GO, 0.0)
		dragon.travelled = stop * (1.0 - late * late) + 5.5 * away * away + 1.5 * away
		dragon.calm = smoothstep(COME - 1.0, COME, time) * (1.0 - smoothstep(GO, GO + 1.0, time))
		dragon.look_at_player = 0.8 * smoothstep(COME - 0.6, COME + 0.3, time) * (1.0 - smoothstep(GO - 0.4, GO + 0.3, time))
		var seat := dragon.position + dragon.seat(Ending.SEAT).origin
		if time >= SIT:
			monster.position = seat
			if not is_up:
				is_up = true
				monster.arrive()
				_celebrate(1.4, [Color("#ffd93a"), Color.WHITE, Color("#ff6a4a")])
				Sound.play("bright")
		elif time >= JUMP:
			if monster.body.travel_amount == 0.0:
				Sound.play("swish")
				monster.start_travel("fly")
			var t := (time - JUMP) / (SIT - JUMP)
			monster.body.travel_amount = sin(t * PI)
			monster.position = from.lerp(seat, t) + Vector3(0, 2.2 * sin(t * PI), 0)
		if time > GO + 0.4:
			focus.position = focus.position.lerp(monster.position, 1.0 - exp(-2.0 * get_process_delta_time()))
		if time > END - 0.35 and not hud.visible:
			hud.show()
			hud.cover(true, true)
	dragon.queue_free()
	focus.queue_free()


# --- the monster ---

func _celebrate(seconds: float, colors: Array[Color]) -> void:
	monster.celebrate(seconds)
	Sound.play("hatch")
	Effects.burst(self, monster.position + Vector3(0, 1.2, 0), colors, 34, 2.0)


func _be_sad() -> void:
	monster.fall_down()
	Sound.play("dark")
	for i in 5:
		Effects.heart(self, monster.position + Vector3(randf_range(-0.7, 0.7), randf_range(1.4, 1.9), randf_range(-0.3, 0.3)), 1.0, true)
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(MonsterBody.LENGTH.slapped - 1.5).timeout


## Runs, climbs, swims or flies to the next stop.
func _travel(stop: Vector2i) -> void:
	var way := land.way_to_from(stop, _standing_at())
	var style := way.style(0.0)
	monster.start_travel(style)
	var distance := 0.0
	var wait := 0.0
	var was_in := false
	while distance < way.length:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		var amount := way.amount(distance)
		if way.style(distance) != style:
			style = way.style(distance)
			monster.body.travel = style
		distance = minf(distance + lerpf(MapWay.SPEED.run, MapWay.SPEED[style], amount) * delta, way.length)
		var before := monster.position
		monster.position = way.feet(distance)
		monster.position.y += PLACE_IN_FRONT * (1.0 - amount)
		var ahead := way.direction(distance)
		monster.rotation.y = lerp_angle(monster.rotation.y, atan2(ahead.x, ahead.y), 1.0 - exp(-9.0 * delta))
		monster.body.travel_amount = amount
		wait -= delta
		if style == "swim" and (amount > 0.5) != was_in:
			was_in = not was_in
			_splash(16, 1.5)
		if amount > 0.6 and wait <= 0.0:
			wait = 0.13
			match style:
				"swim":
					_splash(3, 0.8)
				"climb":
					Effects.puff(self, before + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(-0.3, 0.3)), Color("#d8c0a0"), Vector3(0, 0.4, 0), 0.6, 1.6)
				"fly":
					Effects.puff(self, before + Vector3(randf_range(-0.7, 0.7), 0.3, randf_range(-0.3, 0.3)), Color.WHITE, Vector3(-ahead.x, -0.3, -ahead.y), 0.8, 1.6)
				"run":
					Effects.puff(self, before + Vector3(randf_range(-0.2, 0.2), 0.05, 0), Color("#f0dcb0"), Vector3(-ahead.x, 0.5, -ahead.y) * 0.8, 0.5, 1.8)
	monster.home_turn = rig.yaw
	monster.arrive()


## Where the monster is now: the place may already be the next one after a won race.
func _standing_at() -> Vector2i:
	for stop: Vector2i in land.stops:
		if stop != MapLand.SPECIAL and land.place_of(stop).distance_to(Vector2(monster.position.x, monster.position.z)) < 0.5:
			return stop
	return Game.run.place


func _splash(count: int, power: float) -> void:
	for i in count:
		Effects.puff(self, Vector3(monster.position.x, MapWay.WATER, monster.position.z) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)),
			[Color.WHITE, Color("#a8f0f8")].pick_random(), Vector3(randf_range(-0.8, 0.8), randf_range(0.8, 1.8), randf_range(-0.8, 0.8)) * power, 0.55, 1.7)
