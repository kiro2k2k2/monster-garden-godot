extends SceneTree
## Checks the menus and the touch controls of a phone. Run from the project folder:
##   godot --headless --fixed-fps 20 --resolution 915x412 -s tests/phone_test.gd -- phone
## With a screen and "-- phone shots=/some/folder" it also saves pictures of every menu.
## "language=ja" checks the map and the races in Japanese, the garden always has all languages.
## Exit code 0 means everything passed. It uses its own save file.

const SAVE := "user://phone_test_save.json"

var _failed := 0
var _garden: Node
var _game: Node
var _rules: Node
var _phone: Node
var _shots := ""
var _language := "en"


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_rules = root.get_node("Rules")
	_game = root.get_node("Game")
	_phone = root.get_node("Phone")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots = argument.trim_prefix("shots=")
		if argument.begins_with("language="):
			_language = argument.trim_prefix("language=")
	RenderingServer.render_loop_enabled = false  # only the saved pictures are drawn
	_game.save_path = SAVE
	_game.show_intro = false
	_delete_save()
	_garden = load("res://scenes/main.tscn").instantiate()
	root.add_child(_garden)
	await _wait(3)
	_check("the phone menus are on, the menus have at least %s" % _phone.LEAST, _phone.is_phone and _garden.hud._root.size.x >= _phone.LEAST.x - 1.0 and _garden.hud._root.size.y >= _phone.LEAST.y - 1.0)
	await _check_first_egg()
	for language: String in ["de", "ja", "en"]:
		await _check_garden_menus(language)
	_garden.hud._choose_language(_language)
	await _check_panels_stay()
	await _check_garden_touch()
	await _check_map()
	await _check_race()
	await _check_turning()
	_delete_save()
	print("FAILED: %d" % _failed if _failed else "ALL PASSED")
	quit(1 if _failed else 0)


# --- the first egg ---

func _check_first_egg() -> void:
	var hud: Node = _garden.hud
	var good := true
	hud._choose_language("de")
	for click in 2:
		await _wait(20)
		var words: Rect2 = hud._egg_hint._box.get_global_rect()
		var hand: Rect2 = hud._egg_hint._hand.get_global_rect()
		good = good and _screen().encloses(words) and _screen().encloses(hand) and not hud._list_box.visible
		await _shot("first-egg-%d" % click)
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = root.get_camera_3d().unproject_position(_garden.first_egg.to_global(Vector3(0, 0.55, 0)))
		for pressed: bool in [true, false]:
			tap.pressed = pressed
			_garden._unhandled_input(tap)
	for i in 200:
		await process_frame
		if not _garden.busy:
			break
	while _garden.race == null or _garden.race.hud == null:
		await process_frame
	await _check_screen("first-race-start")
	var race: Node = _garden.race
	race.hud.start_wanted.emit()
	race.hud.close_window()
	while race._countdown > 0.6:
		await process_frame
	var dash: Vector2 = race.hud._dash[0].get_global_rect().get_center()
	_finger(0, dash, true)
	_finger(0, dash, false)
	_check("a tap on DASH in the red part is a perfect start", race._start_press == "perfect")
	await _wait(6)
	await _check_screen("first-race-countdown")
	race.finished.emit({"rank": 1, "order": []})
	while _garden.race != null or not hud.is_window_open():
		await process_frame
	await _check_screen("first-race-prize")
	hud._window.find_children("*", "Button", true, false).back().pressed.emit()
	await _wait(3)
	good = good and hud._tutorial != null
	hud._tutorial.finish()
	_check("two taps open the first egg, its words and the hand are on the screen", good and _garden.first_egg == null and _garden._nodes.size() == 1 and hud._list_box.visible)


# --- menus ---

func _check_garden_menus(language: String) -> void:
	var hud: Node = _garden.hud
	_game.settings.tutorial_done = false
	hud._choose_language(language)
	await _wait(3)
	var good := true
	for i in load("res://scripts/tutorial.gd").STEPS.size():
		await _wait(12)
		var hole: Rect2 = hud._tutorial.hole()
		var card: Rect2 = hud._tutorial._card.get_global_rect()
		good = good and hole.has_area() and _screen().encloses(hole.grow(-9.0)) and _screen().encloses(card) and not card.intersects(hole.grow(-9.0))
		if not good:
			print("      step ", i, " ", hole, " ", card)
		await _shot("%s-tutorial-%d" % [language, i])
		hud._tutorial.next()
	_check("%s: the tutorial shows every place, and its card covers none" % language, good)
	_check("%s: the monster list and the stats are open again after the tutorial" % language, _open_panels() == [true, true])
	_game.eggs.basic = 9
	while not _game.is_full():
		_garden._add_node(_game.add_monster("basic"))
	_garden.select(_game.monsters[0])
	_game.gift_coins()
	_game.gift_dna()
	_game.gift_eggs()
	_game.fruits.apple = 5
	_game.changed.emit()
	for tab: String in ["eggs", "fruit", "dna"]:
		hud._open_tab(tab)
		await _check_screen("%s-garden-%s" % [language, tab])
	await _check_screen("%s-garden-open-panels" % language)
	var parts: Array[Control] = [hud._list_box, hud._name_label.get_parent().get_parent().get_parent(), hud._items_box, hud._trophy, hud._camera_button, hud._hide_button]
	var apart := true
	for one in parts:
		for other in parts:
			apart = apart and (one == other or not one.get_global_rect().intersects(other.get_global_rect()))
	_check("%s: the open list, stats, cards and corner buttons don't cover each other" % language, apart)
	_check("%s: the stats and the Naughty! button fit without scrolling or can be scrolled to" % language, _reachable(hud._naughty))
	for entry: Array in [["shop", hud._open_shop], ["souls", hud._open_souls], ["unlock", hud._ask_unlock.bind("lion")], ["codex", hud._open_codex], ["achievements", hud._open_achievements], ["options", hud._open_options], ["help", hud._open_help],
			["test", hud._open_test], ["animations", hud._open_animations], ["language", hud._open_language], ["rename", hud._ask_rename], ["password", hud._ask_cheat_password],
			["hatch", hud._ask_hatch.bind("light")], ["release", hud._ask_release.bind(_game.selected)], ["naughty", hud._ask_punish], ["delete", hud._ask_start_over],
			["chest", hud.open_chest], ["chest-list", hud._open_chest_list], ["chest-soul", hud.show_chest_find.bind({"brushes": ["brush0", "brush1"], "souls": [{"soul": "fox", "count": 5, "shards": 3}, {"soul": "elephant", "count": 2}, {"soul": "lion", "count": 1}]})]]:
		entry[1].call()
		await _check_screen("%s-%s" % [language, entry[0]])
	_game.run = load("res://scripts/map_run.gd").create()
	_game.run.take(_game.monsters[1])
	hud.ask_new_run()
	await _check_screen("%s-run-taken" % language)
	hud._ask_release(_game.monsters[1])
	await _check_screen("%s-release-racer" % language)
	_game.run.racers.assign(["5"])
	hud.ask_new_run()
	await _check_screen("%s-run-left" % language)
	_game.run = null
	hud.close_window()
	_game.settings.free_chest = "won"
	hud.offer_free_chest()
	await _check_screen("%s-free-chest" % language)
	hud._window.find_children("*", "Button", true, false)[0].pressed.emit()
	await _wait(60)
	var place: Rect2 = hud._tutorial.hole()
	var words: Rect2 = hud._tutorial._card.get_global_rect()
	_check("%s: the hand shows the free chest, and the words don't cover it" % language, _screen().encloses(place) and _screen().encloses(words) and not words.intersects(place))
	await _shot("%s-free-chest-hand" % language)
	hud._tutorial.next()
	_check("%s: the list and the stats are open again after the hand at the chest" % language, _open_panels() == [true, true])
	await _check_screen("%s-free-chest-menu" % language)
	_game.settings.free_chest = "used"
	hud.close_window()


## Are the monster list and the stats open?
func _open_panels() -> Array:
	var hud: Node = _garden.hud
	return [hud._list.is_visible_in_tree(), hud._dash_label.is_visible_in_tree()]


## Only a tap on the arrow closes a panel for longer, windows and the tutorial don't.
func _check_panels_stay() -> void:
	var hud: Node = _garden.hud
	await _tap(hud._list_fold.get_global_rect().get_center())
	hud.start_tutorial()
	hud._tutorial.finish()
	hud.rebuild()
	await _wait(3)
	_check("garden: a list closed with its arrow stays closed, the stats stay open", _open_panels() == [false, true])
	await _tap(hud._list_fold.get_global_rect().get_center())
	_check("garden: another tap on the arrow opens the list", _open_panels() == [true, true])


## Every button must be on the screen, or in a list that scrolls there.
func _check_screen(what: String) -> void:
	await _wait(4)
	var bad := PackedStringArray()
	for part: Node in root.find_children("*", "Control", true, false):
		if part.is_visible_in_tree() and (part is BaseButton or part is PanelContainer or part is ScrollContainer or part is Label and part.text != "" and part.modulate.a > 0.0 and part != _big_text()):
			if not _reachable(part):
				bad.append("%s %s %s" % [part.get_class(), part.get("text"), part.get_global_rect()])
	_check("%s: everything can be reached" % what, bad.is_empty())
	for line in bad:
		print("      ", line)
	await _shot(what)


## Its box is wider than the words in it.
func _big_text() -> Label:
	var race: Node = _garden.race if _garden.race else (_garden.world.race if _garden.world else null)
	return race.hud._big if race else null


func _reachable(part: Control) -> bool:
	var rect := part.get_global_rect()
	var above := part.get_parent()
	while above is Control:
		if above is ScrollContainer:
			# Only the directions in which it doesn't scroll count.
			var inside: Rect2 = above.get_global_rect()
			if above.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				rect = Rect2(rect.position.x, inside.position.y, rect.size.x, 1.0)
			if above.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				rect = Rect2(inside.position.x, rect.position.y, 1.0, rect.size.y)
			# Too small to scroll in. One line of text that fits doesn't need to scroll.
			if (inside.size.x < 60.0 or inside.size.y < 40.0) and not inside.encloses(part.get_global_rect()):
				return false
		above = above.get_parent()
	return _screen().encloses(rect)


# --- fingers ---

func _check_garden_touch() -> void:
	var rig: Node = _garden.rig
	var middle := _screen().size * Vector2(0.5, 0.35)
	await _wait(60)
	var yaw: float = rig._yaw
	_finger(0, middle, true)
	_drag(0, middle + Vector2(80, 0))
	_check("garden: one finger turns the camera once, not twice", is_equal_approx(rig._yaw, yaw - 80 * 0.006))
	_finger(0, middle + Vector2(80, 0), false)
	var distance: float = rig._distance
	await _pinch(middle, 60.0, 120.0)
	_check("garden: two fingers apart come closer", is_equal_approx(rig._distance, distance / 2.0))
	await _pinch(middle, 120.0, 60.0)
	_check("garden: two fingers together go away", is_equal_approx(rig._distance, distance))
	OS.delay_msec(400)
	await _tap(middle + Vector2(0, -60))
	await _tap(middle + Vector2(0, -60))
	_check("garden: a double tap brings the camera back", is_equal_approx(rig._distance, rig.START_DISTANCE) and is_equal_approx(rig._pitch, rig.START_PITCH))
	OS.delay_msec(400)
	await _wait(80)
	var monster: Node = _garden.selected_monster()
	monster.body.stop()
	await _tap(rig.camera.unproject_position(monster.global_position + Vector3(0, 0.6, 0)))
	_check("garden: a tap on the monster plays a trick", monster.body.playing() in monster.body.EMOTES)
	var tab: Button = _garden.hud._tab_buttons[_garden.hud._tab]
	await _tap(tab.get_global_rect().get_center())
	var folded: bool = not _garden.hud._items_box.visible
	await _wait(2)
	await _tap(tab.get_global_rect().get_center())
	_check("garden: a tap on the open tab folds the cards away, another one brings them back", folded and _garden.hud._items_box.visible)
	await _check_list_swipe()
	await _check_joystick(rig, _garden.hud, "garden")


func _check_list_swipe() -> void:
	var hud: Node = _garden.hud
	hud._open_shop()
	await _wait(4)
	var scroll: ScrollContainer = hud._window.find_children("*", "ScrollContainer", true, false)[0]
	var button: Button = scroll.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return not one.disabled and scroll.get_global_rect().encloses(one.get_global_rect()))[0]
	var coins: int = _game.coins
	var from := button.get_global_rect().get_center()
	_finger(0, from, true)
	for i in 10:
		await process_frame
		_drag(0, from - Vector2(0, 12 * (i + 1)))
	await process_frame
	_finger(0, from - Vector2(0, 120), false)
	await _wait(2)
	_check("a list follows the finger, even from a button, and buys nothing", scroll.scroll_vertical > 60 and _game.coins == coins)
	hud.close_window()
	await _wait(30)


## Flying, looking around and climbing with three fingers at the same time.
func _check_joystick(rig: Node, hud: Node, place: String) -> void:
	await _tap(hud._camera_button.get_global_rect().get_center())
	await _wait(3)
	var pad: Control = hud._pad
	_check("%s: the camera button brings the joystick, the other menus make room" % place, rig.flight.is_on and pad.visible and hud._away.size() > 0 and hud._camera_button.is_visible_in_tree() and hud._toast_label.text == _rules.text("camera_free_on"))
	await _shot(place + "-joystick")
	var start: Vector3 = rig.flight._eye
	var yaw: float = rig.flight._yaw
	var stick: Vector2 = pad._middle("stick")
	var free := _screen().size * Vector2(0.6, 0.4)
	_finger(0, stick, true)
	_drag(0, stick + Vector2(0, -90))
	_check("%s: the finger on the joystick doesn't turn the camera" % place, is_equal_approx(rig.flight._yaw, yaw))
	await _wait(6)
	var forward: Vector3 = rig.flight._eye - start
	_finger(1, free, true)
	_drag(1, free + Vector2(-50, 0))
	_finger(2, pad._middle("up"), true)
	await _wait(1)
	var way: Vector3 = _phone.way
	await _shot(place + "-joystick-used")
	_check("%s: the joystick flies forward" % place, forward.length() > 0.5 and forward.dot(-rig.camera.global_basis.z) > 0.3 * forward.length())
	_check("%s: a second finger looks around, a third one climbs" % place, is_equal_approx(rig.flight._yaw, yaw + 50 * 0.005) and way.y == 1.0 and way.z < -0.9)
	for i in 3:
		_finger(i, free, false)
	_check("%s: without fingers it stops" % place, _phone.way == Vector3.ZERO)
	await _tap(hud._camera_button.get_global_rect().get_center())
	await _wait(3)
	_check("%s: the button brings the menus back" % place, not rig.flight.is_on and not pad.visible and hud._away.is_empty())


# --- map and race ---

func _check_map() -> void:
	_garden.open_map()
	var world: Node = _garden.world
	while world.busy:
		await process_frame
	await _wait(20)
	for id: String in _rules.relics:
		_game.run.relics.append(id)
	world._refresh()
	await _check_screen("map")
	_check("map: the stats are open from the start", world.hud._love_label.is_visible_in_tree())
	var hud: Node = world.hud
	for button: Button in hud._root.find_children("*", "Button", true, false):
		if button.toggle_mode and button != hud._camera_button:
			button.button_pressed = true
	await _check_screen("map-open-panels")
	var told := true
	for i in 3:
		await _tap(hud._relics.get_child(i).get_global_rect().get_center())
		await _wait(2)
		told = told and _tells_relic(hud, _game.run.relics[i])
		await _shot("map-relic-%d" % i)
	_check("map: a tap on a relic tells what it does", told)
	await _wait(110)
	_check("map: the words go away again", not hud._relic_info.visible)
	(hud._hearts.get_child(-1) as Button).button_pressed = false  # the stats stay open
	var stop: Vector2i = _game.run.open_stops()[1]
	await _tap(world.rig.camera.unproject_position(world.land.stops[stop].global_position + Vector3(0, 0.7, 0)))
	await _wait(2)
	_check("map: a tap chooses a stop", hud.chosen() == stop)
	await _check_screen("map-stop")
	var stats: Rect2 = hud._name_label.get_parent().get_parent().get_parent().get_global_rect()
	_check("map: the stats stay open beside a chosen stop, which doesn't cover them", hud._love_label.is_visible_in_tree() and not hud._box.get_global_rect().intersects(stats))
	hud.show_stop(_game.run.boss())
	await _check_screen("map-boss")
	hud.show_stop(world.land.SPECIAL)
	await _check_screen("map-special")
	hud.show_stop(Vector2i(-99, -99))
	await _wait(3)
	var distance: float = world.rig.distance
	await _pinch(_screen().size * Vector2(0.5, 0.45), 50.0, 100.0)
	_check("map: two fingers zoom", is_equal_approx(world.rig.distance, maxf(distance / 2.0, world.rig.MIN_DISTANCE)))
	world.rig.reset()
	hud._ask_restart()
	await _check_screen("map-restart")
	_game.cheats = true
	hud._ask_restart()
	await _check_screen("map-restart-cheats")
	_game.cheats = false
	hud.close_window()
	hud.choose_relic(_three_relics())
	await _check_screen("map-relics")
	_game.run.shop = _game._roll_shop()
	hud.show_shop()
	await _check_screen("map-shop")
	hud.close_window()
	await _wait(30)
	await _check_joystick(world.rig, hud, "map")


func _three_relics() -> Array[String]:
	var list: Array[String] = []
	list.assign(_rules.relics.keys().slice(0, 3))
	return list


func _check_race() -> void:
	var world: Node = _garden.world
	world.go(_game.run.open_stops()[1], "")
	while world.race == null or world.race.hud == null:
		await process_frame
	var race: Node = world.race
	await _check_screen("race-start")
	race.hud.start_wanted.emit()
	race.hud.close_window()
	while race.state != 2:
		await process_frame
	await _check_screen("race")
	var nitro: Vector2 = race.hud._nitro[0].get_global_rect().get_center()
	var dash: Vector2 = race.hud._dash[0].get_global_rect().get_center()
	var yaw: float = race.rig.yaw
	var free := _screen().size * Vector2(0.5, 0.5)
	# First a finger for the camera, so the other two are never the first one.
	_finger(0, free, true)
	_finger(1, nitro, true)
	await _wait(2)
	_check("race: nitro burns while another finger is on the picture", race.wants_nitro and race.sim.player.is_using_nitro)
	_finger(2, dash, true)
	_drag(0, free + Vector2(40, 0))
	await _wait(2)
	_check("race: dash and the camera work while nitro is held", race.wants_nitro and race.sim.player.is_dashing and is_equal_approx(race.rig.yaw, yaw - 40 * 0.006))
	await _shot("race-three-fingers")
	_finger(2, dash, false)
	_check("race: letting go of dash keeps nitro", race.wants_nitro)
	_finger(1, nitro, false)
	_check("race: letting go of nitro stops it", not race.wants_nitro)
	_finger(0, free, false)
	# The other way around: nitro is the first finger, and Godot makes a mouse out of it.
	_finger(0, nitro, true)
	_finger(1, dash, true)
	_finger(1, dash, false)
	_check("race: the same with nitro first", race.wants_nitro)
	_finger(0, nitro, false)
	_check("race: and it stops", not race.wants_nitro)
	var icons: Dictionary = race.hud._relic_icons
	_check("race: every relic has an icon, none is under the dash button", icons.size() == _game.run.relics.size() and icons.size() > 8
		and icons.values().all(func(icon: Control) -> bool: return not icon.get_global_rect().intersects(race.hud._dash[0].get_global_rect().grow(10.0))))
	_finger(0, nitro, true)
	var told := true
	for id: String in icons:
		var at: Vector2 = icons[id].get_global_rect().get_center()
		_finger(1, at, true)
		_finger(1, at, false)
		await _wait(2)
		told = told and _tells_relic(race.hud, id)
	_check("race: a tap on a relic tells what it does, while nitro is held", told and race.wants_nitro)
	await _shot("race-relic")
	_finger(0, nitro, false)
	await _wait(110)
	_check("race: the words go away again", not race.hud._relic_info.visible)


## True if the words about this relic are open, and all of them are on the screen.
func _tells_relic(hud: Node, id: String) -> bool:
	var words: Array = hud._relic_info.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	return hud._relic_info.visible and _rules.in_language(_rules.relics[id].text) in words and _screen().encloses(hud._relic_info.get_global_rect())


func _check_turning() -> void:
	if DisplayServer.get_name() == "headless":
		print("skip  holding the phone upright: needs a screen")
		return
	var wide := root.size
	root.size = Vector2i(wide.y, wide.x)
	await _wait(3)
	_check("held upright the game waits and asks to turn the phone", paused and _phone._turn != null)
	await _shot("upright")
	root.size = wide
	await _wait(3)
	_check("turned again it goes on", not paused and _phone._turn == null and root.content_scale_size.x > root.content_scale_size.y)


# --- helpers ---

func _finger(index: int, place: Vector2, on: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = place * _to_window()
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(index: int, place: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = place * _to_window()
	event.relative = (place - _phone.fingers[index]) * _to_window()
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(place: Vector2) -> void:
	_finger(0, place, true)
	await process_frame
	_finger(0, place, false)
	await process_frame


func _pinch(middle: Vector2, from: float, to: float) -> void:
	_finger(0, middle, true)
	_finger(1, middle + Vector2(from, 0), true)
	for i in 6:
		_drag(1, middle + Vector2(lerpf(from, to, (i + 1) / 6.0), 0))
		await process_frame
	_finger(1, middle, false)
	_finger(0, middle, false)


func _to_window() -> float:
	return root.get_final_transform().get_scale().x


func _screen() -> Rect2:
	return Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(what: String) -> void:
	if _shots == "" or DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_jpg(_shots.path_join(what + ".jpg"), 0.85)


func _delete_save() -> void:
	for ending: String in ["", ".new", ".backup", ".broken"]:
		if FileAccess.file_exists(SAVE + ending):
			DirAccess.remove_absolute(SAVE + ending)


func _check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failed += 1
