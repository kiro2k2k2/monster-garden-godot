class_name Garden
extends Node3D
## The garden scene: connects the player's progress (Game), the island, the
## monsters, the camera and the menus. Plays hatching and feeding.

const CLICK_RADIUS := 0.85  # size of a monster for mouse clicks
const THROW_SIZE := 1.0  # height of a thrown picture in the garden
const JUKEBOX := Vector2(-3.1, -0.9)
const CHEST := Vector2(3.35, -1.7)
const MONSTER := preload("res://scenes/monster.tscn")

## True while something is hatching, eating or changing places.
var busy := false

var jukebox: Jukebox
var chest: MysteryChest
## The egg of a new player, until it is open.
var first_egg: FirstEgg
## The world map while it is open. The garden rests meanwhile.
var world: WorldMap
## The first race of a new player while it runs.
var race: Race
## The intro while it runs.
var intro: Intro

var _nodes: Dictionary = {}  # MonsterData -> Monster
var _press_at := Vector2.ZERO
## How many meals are not finished yet, and the number of the newest one.
var _meals := 0
var _last_meal := 0
## Pieces of food in the air.
var _flying := 0
## True for a second after every feeding.
var _feed_wait := false

@onready var island: Island = $Island
@onready var rig: CameraRig = $CameraRig
@onready var hud: Hud = $Hud


func _ready() -> void:
	Game.start()
	hud.rebuild()  # now the language is known
	rig.island = island
	if not Game.show_intro:
		_show_surroundings()
	rig.follow_changed.connect(func(on: bool) -> void: hud.toast(Rules.text("follow_on" if on else "follow_off")))
	hud.window_opened.connect(func(open: bool) -> void: rig.keys_enabled = not open)
	hud.free_camera_wanted.connect(rig.set_free)
	rig.free_changed.connect(hud.show_free_camera)
	hud.hatch_wanted.connect(hatch)
	hud.feed_wanted.connect(feed)
	hud.select_wanted.connect(select)
	hud.release_wanted.connect(release)
	hud.animation_wanted.connect(func(emote: String) -> void: selected_monster().perform(emote))
	hud.punish_wanted.connect(punish)
	hud.start_over_wanted.connect(start_over)
	hud.map_wanted.connect(open_map)
	hud.new_run_wanted.connect(func() -> void:
		Game.new_map()  # from the first island on
		open_map())
	hud.switch_back_wanted.connect(func() -> void:
		await select(Game.racer())
		open_map())
	hud.ending_wanted.connect(watch_ending)
	hud.chest_wanted.connect(open_chest)
	hud.first_race_wanted.connect(run_first_race)
	var news := AchievementNews.new()
	news.must_wait = func() -> bool:
		if world:
			return world.race != null or world.ending != null or world.hud.is_window_open()
		return intro != null or race != null or hud.is_window_open()
	add_child(news)
	hud.chest_area = _chest_area
	hud.egg_area = _egg_area
	hud.chest_look_wanted.connect(_look_at_chest)
	_build_jukebox()  # first, so that no monster appears inside it
	_build_chest()
	for data in Game.monsters:
		if not Game.first_egg:
			_add_node(data)
	Sound.set_volumes(Game.settings.music, Game.settings.sounds)
	hud.refresh(busy, _can_feed())
	Game.changed.connect(_on_changed)
	if Game.show_intro:
		Game.show_intro = false
		await _play_intro()
	if Game.first_egg:
		_lay_first_egg()
	Sound.play_song(Game.settings.song)
	if Game.load_message != "":
		hud.toast(Rules.text(Game.load_message))
	hud.welcome()


func _play_intro() -> void:
	_rest(true)
	intro = Intro.new()
	add_child(intro)
	await intro.finished
	intro.queue_free()
	intro = null
	_rest(false)
	_show_surroundings()
	rig.camera.make_current()
	hud.flash()


func _on_changed() -> void:
	hud.refresh(busy, _can_feed())
	# While it eats, the look changes later, when it has swallowed.
	if not busy and _nodes.has(Game.selected):
		selected_monster().refresh_look()


func selected_monster() -> Monster:
	return _nodes[Game.selected]


func _unhandled_input(event: InputEvent) -> void:
	if world or intro or race:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
		elif first_egg:
			if Phone.is_tap(event, _press_at) and _hits(event.position, first_egg.to_global(FirstEgg.MIDDLE), FirstEgg.CLICK_RADIUS):
				_click_first_egg()
		elif Phone.is_tap(event, _press_at):
			var monster := _monster_at(event.position)
			if monster:
				monster.greet()
			elif _hits_jukebox(event.position):
				next_song()
			elif _hits_chest(event.position) and not hud.is_window_open():
				Sound.play("click", -14.0)
				hud.open_chest()
	elif event is InputEventKey and event.pressed and not event.echo and not first_egg and not hud.is_window_open():
		match event.physical_keycode:
			KEY_F:
				for id: String in Rules.fruits:
					if Game.fruits.get(id, 0) > 0:
						feed("fruit", id)
						break
			KEY_SPACE:
				rig.set_following(not rig.following)


## Deletes everything and begins with a new egg, like for a new player.
func start_over() -> void:
	if busy:
		return
	for monster: Monster in _nodes.values():
		monster.free()
	_nodes.clear()
	rig.follow_target = null
	Game.start_over()
	_show_surroundings()
	rig.reset()
	_lay_first_egg()
	hud.toast(Rules.text("fresh_start"))


# --- world map ---

## Only the monster that started the run can go on with it.
func open_map() -> void:
	if busy or world:
		return
	if Game.is_run_taken():
		hud.ask_new_run()
		return
	Game.open_map()
	_show_map(WorldMap.new())


func _show_map(map: WorldMap) -> void:
	rig.set_free(false)
	_rest(true)
	world = map
	world.closed.connect(close_map)
	world.completed.connect(_come_home)
	add_child(world)


## Plays the ending on a map of the last world and keeps the player's own map.
func watch_ending() -> void:
	if busy or world:
		return
	var own := Game.run
	Game.run = MapRun.create(null, Rules.worlds.size())
	Game.run.place = Game.run.boss()
	var map := WorldMap.new()
	map.is_preview = true
	_show_map(map)
	await map.completed
	Game.run = own


## After the ending.
func _come_home() -> void:
	close_map()
	hud.flash()
	Sound.play_song(Game.settings.song)
	hud.toast(Rules.text("ending_home", {"world": Rules.world_name(1)}))
	var monster := selected_monster()
	monster.celebrate(3.0)
	Sound.play("hatch")
	Effects.burst(self, monster.position + Vector3(0, 1.2, 0), [Color("#ffd93a"), Color.WHITE, Color("#ff6a4a"), Color("#8fd0ff")], 34, 2.0)


func close_map() -> void:
	world.queue_free()
	world = null
	_rest(false)
	rig.camera.make_current()
	# Later, because after watching the ending the player's own map comes back first.
	_show_surroundings.call_deferred()
	selected_monster().refresh_look()
	hud.refresh(busy, _can_feed())
	hud.offer_free_chest()


## Sky, sea and horizon follow the island of the player's map.
func _show_surroundings() -> void:
	if not world:
		island.show_world(Game.garden_world())


func _rest(on: bool) -> void:
	for node: Node in [island, jukebox, chest, rig, hud] + _nodes.values():
		node.visible = not on
		node.process_mode = PROCESS_MODE_DISABLED if on else PROCESS_MODE_INHERIT


# --- jukebox ---

func _build_jukebox() -> void:
	jukebox = Jukebox.new()
	jukebox.position = island.ground_point(JUKEBOX.x, JUKEBOX.y)
	jukebox.rotation.y = CameraRig.START_YAW + 0.45
	add_child(jukebox)
	island.obstacles.append(Vector3(JUKEBOX.x, JUKEBOX.y, 0.85))


func next_song() -> void:
	Game.next_song()
	jukebox.next_song()
	hud.toast(Rules.text("now_playing" if Game.settings.music > 0.0 else "now_playing_silent", {"song": Rules.item_name(Rules.songs[Game.settings.song])}))


func _hits_jukebox(screen: Vector2) -> bool:
	return _hits(screen, jukebox.to_global(Jukebox.MIDDLE), Jukebox.CLICK_RADIUS)


# --- mystery chest ---

func _build_chest() -> void:
	chest = MysteryChest.new()
	chest.position = island.ground_point(CHEST.x, CHEST.y)
	chest.rotation.y = CameraRig.START_YAW - 0.25
	add_child(chest)
	island.obstacles.append(Vector3(CHEST.x, CHEST.y, 0.9))


## Where the chest is on the screen.
func _chest_area() -> Rect2:
	return _area_of(chest.to_global(MysteryChest.MIDDLE), MysteryChest.CLICK_RADIUS)


## Where a ball in the garden is on the screen.
func _area_of(middle: Vector3, radius: float) -> Rect2:
	var place := rig.camera.unproject_position(middle)
	var side := rig.camera.unproject_position(middle + rig.camera.global_basis.x * radius)
	return Rect2(place, Vector2.ZERO).grow(place.distance_to(side))


## Below the middle, so that there is room for words above it.
func _look_at_chest(on: bool) -> void:
	if on:
		rig.look_at_place(chest.global_position + Vector3(0, 1.7, 0), 8.0)
	else:
		rig.reset()


func _hits_chest(screen: Vector2) -> bool:
	return _hits(screen, chest.to_global(MysteryChest.MIDDLE), MysteryChest.CLICK_RADIUS)


## Pays, shakes the chest open, and shows what flies out of it. Everything is saved
## before that, so nothing gets lost if the game closes now.
func open_chest() -> void:
	if busy or not Game.can_open_mystery_chest():
		return
	_set_busy(true)
	var found := Game.open_mystery_chest()
	Sound.play("coin")
	rig.look_at_place(chest.global_position + Vector3(0, 1.0, 0), 6.5)
	await chest.open_up()
	var pictures: Array[Sprite3D] = []
	var ids: Array = found.brushes.duplicate()
	for soul: Dictionary in found.souls:  # between the brushes
		ids.insert(ids.size() - 1, "dna_" + soul.soul)
	for i in ids.size():
		pictures.append(_fly_out(ids[i], (i - (ids.size() - 1) * 0.5) * 0.85))
	if not found.souls.is_empty():
		var best: String = Rules.animals_to_wear[found.souls.back().soul].hidden
		Sound.play("chime" if best == "rare" else "bright")
		var color: Color = Hud.RARITY[best]
		Effects.burst(self, chest.to_global(Vector3(0, 1.4, 0.2)), [color, color.lightened(0.5), Color.WHITE], 44, 2.6)
	else:
		Sound.play("chime")
	await get_tree().create_timer(1.5).timeout
	for picture in pictures:
		picture.queue_free()
	chest.close_again()
	rig.reset()
	_set_busy(false)
	hud.show_chest_find(found)


## The picture of an item rises out of the chest.
func _fly_out(id: String, side: float) -> Sprite3D:
	var picture := _picture(id, 0.95)
	add_child(picture)
	var from := chest.to_global(Vector3(0, 0.5, 0))
	var to := chest.to_global(Vector3(side, 1.65, 0.35))
	picture.position = from
	picture.scale = Vector3.ONE * 0.1
	var tween := create_tween().set_parallel()
	tween.tween_property(picture, "position", to, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(picture, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return picture


# --- choosing and releasing ---

func select(data: MonsterData) -> void:
	if busy or data == Game.selected:
		return
	_set_busy(true)
	var old := selected_monster()
	Game.select(data)
	await _swap(old, _nodes[data])
	_set_busy(false)


func release(data: MonsterData) -> void:
	if busy or Game.monsters.size() < 2:
		return
	_set_busy(true)
	var node: Monster = _nodes[data]
	var was_selected := node.selected
	Game.release(data)
	_nodes.erase(data)
	hud.toast(Rules.text("released", {"name": data.name}))
	_poof(node)
	await node.vanish()
	node.queue_free()
	if was_selected:
		await _swap(null, selected_monster())
	_set_busy(false)


## The old monster goes back to the others, the new one comes to the middle.
func _swap(old: Monster, new: Monster) -> void:
	for monster: Monster in [old, new]:
		if monster:
			_poof(monster, false)
	if old:
		old.vanish()
	await new.vanish()
	if old:
		await get_tree().process_frame
		old.appear_at(_free_spot(old), false)
	_put_in_middle(new)
	await get_tree().create_timer(0.35).timeout


func _put_in_middle(monster: Monster) -> void:
	monster.appear_at(_middle(), true)
	rig.follow_target = monster


func _middle() -> Vector3:
	return island.ground_point(Island.CENTER.x, Island.CENTER.y)


func _free_spot(monster: Monster) -> Vector3:
	var spot := island.random_spot()
	for i in 20:
		if monster.is_free(spot):
			break
		spot = island.random_spot()
	return spot


func _add_node(data: MonsterData) -> Monster:
	var monster: Monster = MONSTER.instantiate()
	add_child(monster)
	monster.add_to_group("monsters")
	monster.setup(data, island)
	monster.home_turn = CameraRig.START_YAW
	_nodes[data] = monster
	if data == Game.selected:
		_put_in_middle(monster)
	else:
		monster.appear_at(_free_spot(monster), false)
	return monster


# --- hatching ---

func hatch(egg: String) -> void:
	if busy:
		return
	if Game.is_full():
		hud.toast(Rules.text("garden_full", {"count": int(Rules.data.garden.max_monsters)}))
		return
	var old := selected_monster()
	var data := Game.add_monster(egg)
	if data == null:
		return
	_set_busy(true)
	rig.follow_target = null
	rig.look_at_middle()
	_poof(old)
	await old.vanish()
	old.appear_at(_free_spot(old), false)

	var colors: Array[Color] = []
	colors.assign(ItemModels.EGG_COLORS[egg])
	var ground := _middle()
	var model := ItemModels.egg(egg)
	add_child(model)
	model.rotation.y = 0.5
	var drop := create_tween()
	drop.tween_method(func(y: float) -> void: model.position = ground + Vector3(0, y, 0), 5.0, 0.0, 1.0) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.38).timeout
	Sound.play("land")
	Effects.burst(self, ground + Vector3(0, 0.1, 0), colors, 10)
	await drop.finished
	await get_tree().create_timer(0.2).timeout

	# Shakes harder and harder, and cracks twice.
	var shake := func(t: float) -> void:
		var strength := 0.04 + 0.3 * t * t
		var speed := t * 2.3 * (10.0 + 11.0 * t)
		model.rotation = Vector3(cos(speed * 0.7) * strength * 0.3, 0.5, sin(speed) * strength)
	var wobble := create_tween()
	wobble.tween_method(shake, 0.0, 1.0, 2.3)
	for wait: float in [1.05, 0.7]:
		await get_tree().create_timer(wait).timeout
		ItemModels.add_crack(model)
		Sound.play("crack")
		Effects.burst(self, ground + Vector3(0, 0.7, 0), colors, 6)
	await wobble.finished

	await _open_egg(model, data, colors)
	_set_busy(false)


## The upper half flies away, and the monster stands there.
func _open_egg(model: Node3D, data: MonsterData, colors: Array[Color]) -> void:
	var ground := _middle()
	model.rotation = Vector3(0, 0.5, 0)
	Sound.play("dark" if data.born == "dark" else "hatch")
	Effects.burst(self, ground + Vector3(0, 0.8, 0), colors, 34, 2.4)
	hud.flash()
	var top: Node3D = model.get_node("Top")
	var bottom: Node3D = model.get_node("Bottom")
	var push := Vector3(randf_range(-1.0, 1.0), 4.6, randf_range(-1.6, -0.8))
	var fly := func(t: float) -> void:
		top.position = push * t + Vector3(0, -6.0 * t * t, 0)
		top.rotation = Vector3(t * 5.0, 0, t * 4.0)
		top.scale = Vector3.ONE * clampf(2.0 - t * 2.0, 0.01, 1.0)
		bottom.scale = Vector3.ONE * clampf(1.4 - t * 1.6, 0.01, 1.0)
	var open := create_tween()
	open.tween_method(fly, 0.0, 1.0, 1.0)
	var monster := _add_node(data)
	hud.toast(Rules.text("say_hi", {"name": data.name}))
	await open.finished
	model.queue_free()
	monster.body.play("wave")


# --- the first egg ---

## A new player begins with an egg instead of a monster. Until it is open, the garden
## is busy, so nothing else can happen.
func _lay_first_egg() -> void:
	_set_busy(true)
	first_egg = FirstEgg.new(Game.selected)
	first_egg.position = _middle()
	add_child(first_egg)
	first_egg.ready_to_open.connect(_open_first_egg)
	hud.show_first_egg("egg_click")


func _click_first_egg() -> void:
	first_egg.click()
	if first_egg.clicks < FirstEgg.CLICKS:
		hud.show_first_egg("egg_click_again")
	else:
		hud.hide_egg_hint()


func _open_first_egg() -> void:
	var egg := first_egg
	first_egg = null
	Game.open_first_egg()
	rig.look_at_middle()
	hud.end_first_egg()
	await _open_egg(egg.model, Game.selected, egg.colors)
	egg.queue_free()
	await get_tree().create_timer(1.6).timeout  # time to look at it
	_set_busy(false)
	hud.welcome()


# --- the first race ---

## Right after the first monster is out: a short race against one funny rival. It is easy,
## and whoever still loses it may try again. The prize is the first animal part.
func run_first_race() -> void:
	if busy or world or race:
		return
	_set_busy(true)
	rig.set_free(false)
	_rest(true)
	var parts: Array[String] = []
	parts.assign(Rules.data.race.first.parts)
	var has_won := false
	while not has_won:
		race = Race.new(Rules.text("first_race_title"), parts, "first", 0)
		add_child(race)
		race.hud.flash()
		var result: Dictionary = await race.finished
		has_won = result.rank == 1
		race.free.call_deferred()
		await get_tree().process_frame
	race = null
	_rest(false)
	rig.camera.make_current()
	hud.flash()
	Sound.play_song(Game.settings.song)
	var prize := Game.win_first_race()
	var monster := selected_monster()
	monster.refresh_look()
	monster.celebrate(3.0)
	Sound.play("hatch")
	Effects.burst(self, monster.position + Vector3(0, 1.2, 0), [Color("#ffd93a"), Color.WHITE, Color("#ff7a9a"), Color("#8fd0ff")], 34, 2.0)
	_set_busy(false)
	await get_tree().create_timer(1.2).timeout  # time to see the new ears
	await hud.show_first_prize(prize)
	hud.welcome()


## Where the egg is on the screen.
func _egg_area() -> Rect2:
	return _area_of(first_egg.to_global(FirstEgg.MIDDLE), FirstEgg.CLICK_RADIUS * 0.8)


# --- feeding ---

## Kinds: "fruit", "brush", "egg" (basic, light, dark) and "dna" (with a quality).
## The next food can come after a second, even while the monster still eats.
func feed(kind: String, id: String, quality := "") -> void:
	if not _can_feed() or _feed_wait:
		return
	var monster := selected_monster()
	var taken := false
	match kind:
		"fruit", "brush":
			taken = Game.take_fruit(id)
		"egg":
			taken = Game.take_egg(id)
		"dna":
			taken = Game.take_dna(id, quality)
			if not taken and id == "injector" and Game.dna[id][quality] > 0:
				hud.toast(Rules.text("stamina_full"))
	if not taken:
		return
	_meals += 1
	_last_meal += 1
	var meal := _last_meal
	_set_busy(true)
	_feed_wait = true
	get_tree().create_timer(Rules.data.feeding.cooldown_seconds).timeout.connect(func() -> void: _feed_wait = false)
	monster.wait_for_food()
	Sound.play("throw")
	var item := id
	var pieces := 1
	if kind == "egg":
		item = "egg_" + id
	elif kind == "dna":
		item = "dna_" + id
		pieces = 1 if id == "injector" else int(Rules.data.dna.pieces[quality])
	_flying += pieces
	for i in pieces - 1:
		_throw(monster, item, kind)
		await get_tree().create_timer(0.2).timeout
	await _throw(monster, item, kind)

	monster.chew(0.65)
	await get_tree().create_timer(Rules.data.feeding.love_added_after_seconds).timeout
	hud.toast(_give(monster, kind, id, quality))
	monster.refresh_look()
	await get_tree().create_timer(0.35).timeout
	# Only the last food in a row ends with joy.
	if meal != _last_meal:
		if _flying > 0:
			monster.wait_for_food()
	elif kind == "egg":
		if id == "light":
			monster.body.play("hop")
		monster.calm_down()
		await get_tree().create_timer(0.4).timeout
	else:
		var seconds: float = Rules.data.feeding.done_after_seconds - 0.65
		monster.celebrate(seconds)
		await get_tree().create_timer(seconds).timeout
	_meals -= 1
	if _meals == 0:
		_set_busy(false)


func _can_feed() -> bool:
	return not busy or _meals > 0


func _give(monster: Monster, kind: String, id: String, quality: String) -> String:
	var head := monster.body.head_position()
	var hearts := 0
	var message := ""
	match kind:
		"fruit":
			message = Game.give_fruit(monster.data, id)
			if Rules.treasures.has(id):
				Sound.play("hatch")
				Effects.burst(self, head, [Color("#ffc83a"), Color("#ff6a4a"), Color.WHITE], 36)
			else:
				hearts = 7
				Sound.play("chime")
		"brush":
			message = Game.give_brush(monster.data, id)
			hearts = 6
			Sound.play("chime")
			Effects.burst(self, head, [MonsterLook.from_hsl(Rules.brushes[id].hue, 0.7, 0.64), Color.WHITE], 30)
		"egg":
			var level := monster.data.beast_level
			message = Game.give_egg(monster.data, id)
			Sound.play({"basic": "click", "light": "bright", "dark": "dark"}[id])
			if monster.data.beast_level > level:
				hearts = 5
				Sound.play("hatch")
				Effects.burst(self, head, [Color("#ffc83a"), Color("#ffe27a"), Color.WHITE], 36)
		"dna":
			message = Game.give_dna(monster.data, id, quality)
			Sound.play("hatch")
	for i in hearts:
		Effects.heart(self, head + Vector3(randf_range(-0.7, 0.7), randf_range(-0.1, 0.6), randf_range(-0.5, 0.5)))
	return message


## The item's picture flies from the item bar into the mouth. It always faces the
## player and doesn't spin.
func _throw(monster: Monster, item: String, kind: String) -> void:
	var camera := rig.camera
	var distance := camera.global_position.distance_to(monster.body.mouth_position()) * 0.85
	var from := camera.project_position(hud.throw_from() + Vector2(randf_range(-90, 90) if kind == "dna" else 0.0, 0), distance)
	var picture := _picture(item, THROW_SIZE)
	add_child(picture)
	var fly := func(t: float) -> void:
		var to := monster.body.mouth_position()
		var top := from.lerp(to, 0.5) + Vector3(0, 1.6, 0)
		picture.position = from.lerp(top, t).lerp(top.lerp(to, t), t)
		picture.scale = Vector3.ONE * lerpf(1.0, 0.5, t * t)
	fly.call(0.0)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, Rules.data.feeding.fly_seconds)
	await tween.finished
	_flying -= 1
	picture.queue_free()
	Sound.play("munch" if kind != "dna" else "click")
	var color := Color("#ff8fb1")
	if kind == "fruit":
		color = Color(Rules.treasures[item].color if Rules.treasures.has(item) else Rules.fruits[item].color)
	elif kind == "egg":
		color = ItemModels.EGG_COLORS[item.trim_prefix("egg_")][2]
	Effects.burst(self, monster.body.mouth_position(), [color, Color.WHITE, Color("#ffe27a")], 14 if kind != "dna" else 6)


# --- the magic glove ---

## Slaps the selected monster, so it falls on its bottom.
func punish() -> void:
	if busy:
		return
	_set_busy(true)
	rig.follow_target = null
	rig.look_at_middle()
	var monster := selected_monster()
	monster.calm_down()
	monster.body.stop()
	var head := monster.position + Vector3(0, 1.15, 0)
	# It comes from the right side of the picture.
	var turn := Basis(Vector3.UP, rig.camera.global_rotation.y)
	var glove := ItemModels.create("glove") as MeshInstance3D
	glove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glove)
	var fly := func(t: float) -> void:
		var at := Vector3(lerpf(3.2, 1.7, smoothstep(0.0, 0.6, t)), lerpf(0.9, 0.5, smoothstep(0.0, 0.6, t)), 0.35)
		var size := lerpf(0.2, 1.1, smoothstep(0.0, 0.6, t))
		var lean := lerpf(-0.9, -0.5, smoothstep(0.0, 0.6, t))
		if t > 0.75:
			var away := smoothstep(0.75, 1.3, t)
			at = Vector3(0.55 + 2.4 * away, 0.05 + 0.7 * away, 0.35)
			size = 1.1 * (1.0 - away)
			lean = 0.45 - 0.5 * away
		elif t > 0.6:
			var hit := (t - 0.6) / 0.15
			at = Vector3(1.7 - 1.15 * hit, 0.5 - 0.45 * hit, 0.35)
			lean = -0.5 + 0.95 * hit
		glove.transform = Transform3D(turn * Basis(Vector3.BACK, lean) * Basis(Vector3.UP, -0.75), head + turn * at).scaled_local(Vector3.ONE * maxf(size, 0.01))
	fly.call(0.0)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.3, 1.3)
	tween.tween_callback(glove.queue_free)
	Sound.play("poof")
	for i in 5:
		Effects.spark(self, glove.position, Color("#ffe27a") if i % 2 else Color.WHITE)
		await get_tree().create_timer(0.1).timeout
	Sound.play("swish")
	await get_tree().create_timer(0.24).timeout

	var message := Game.punish(monster.data)
	monster.fall_down()
	Sound.play("slap")
	hud.flash()
	Effects.burst(self, head + turn * Vector3(0.5, 0, 0.4), [Color.WHITE, Color("#ffe27a"), Color("#ff8fb1")], 24, 1.6)
	hud.float_text(Rules.text("less_love", {"love": -int(Rules.data.punish.love)}), rig.camera.unproject_position(head + Vector3(0, 1.0, 0)), Color("#d9b8ff"))
	hud.float_text(Rules.text("more_coins", {"count": int(Rules.data.punish.coins)}), hud.spot("coins").get_center() + Vector2(0, 40), Color("#ffd93a"))
	for i in 7:
		Effects.heart(self, head + Vector3(randf_range(-0.7, 0.7), randf_range(0.2, 0.7), randf_range(0.0, 0.4)), 0.9, true)
		await get_tree().create_timer(0.38).timeout
	await get_tree().create_timer(0.7).timeout
	Sound.play("chime")
	hud.toast(message)
	rig.follow_target = monster
	_set_busy(false)


# --- helpers ---

## A flat picture of an item that always faces the player.
func _picture(id: String, high: float) -> Sprite3D:
	var picture := Sprite3D.new()
	picture.texture = load("res://assets/icons/%s.png" % id)
	picture.pixel_size = high / picture.texture.get_height()
	picture.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.no_depth_test = true
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return picture


## True if a click at this place of the screen meets a ball in the garden.
func _hits(screen: Vector2, middle: Vector3, radius: float) -> bool:
	var from := rig.camera.project_ray_origin(screen)
	var way := rig.camera.project_ray_normal(screen)
	var along := (middle - from).dot(way)
	return along > 0.0 and (from + way * along).distance_to(middle) < radius


func _set_busy(on: bool) -> void:
	busy = on
	hud.refresh(busy, _can_feed())


func _poof(monster: Monster, loud := true) -> void:
	Effects.burst(self, monster.global_position + Vector3(0, 0.7, 0), [Color.WHITE, Color("#ffe27a"), Color("#a8e6e2")], 14)
	if loud:
		Sound.play("poof")


func _monster_at(screen: Vector2) -> Monster:
	var from := rig.camera.project_ray_origin(screen)
	var way := rig.camera.project_ray_normal(screen)
	var best: Monster = null
	var nearest := INF
	for monster: Monster in _nodes.values():
		var size := monster.scale.x
		var center := monster.global_position + Vector3(0, 0.8, 0) * size
		var along := (center - from).dot(way)
		if along > 0.0 and along < nearest and (from + way * along).distance_to(center) < CLICK_RADIUS * size:
			nearest = along
			best = monster
	return best
