extends SceneTree
## Takes pictures of all item models for the menus and saves them in assets/icons.
## Needs a window, so it doesn't work with --headless:
##   godot -s tools/bake_icons.gd

const SIZE := 128


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var rules := root.get_node("Rules")
	var models: GDScript = load("res://scripts/item_models.gd")
	DirAccess.make_dir_recursive_absolute("res://assets/icons")
	var view := SubViewport.new()
	view.size = Vector2i(SIZE * 2, SIZE * 2)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 25, 0)
	light.light_energy = 0.95
	view.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.85, 0.85, 1.0)
	world.environment.ambient_light_energy = 0.75
	view.add_child(world)
	var camera := Camera3D.new()
	camera.fov = 20.0
	view.add_child(camera)

	var ids: Array = rules.fruits.keys() + rules.brushes.keys() + ["egg_basic", "egg_light", "egg_dark", "coin"]
	for animal in rules.animals:
		ids.append("dna_" + animal)
	for id: String in ids:
		var model: Node3D = models.create(id)
		view.add_child(model)
		model.rotation.y = -0.35 if id != "coin" else 0.3
		var box := AABB()
		for part: Node in [model] + model.get_children():
			if part is MeshInstance3D:
				box = part.get_aabb() if box.size == Vector3.ZERO else box.merge(part.get_aabb())
		var middle := model.basis * box.get_center()
		var radius := maxf(box.size.x, box.size.y) * 0.5
		camera.position = middle + Vector3(0, 0.25, 1).normalized() * radius * 7.4
		camera.look_at(middle)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		picture.save_png("res://assets/icons/%s.png" % id)
		model.free()
	print("%d icons saved" % ids.size())
	quit()
