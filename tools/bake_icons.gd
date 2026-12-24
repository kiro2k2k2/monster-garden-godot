extends SceneTree
## Takes pictures of all item models for the menus and saves them in assets/icons.
## Needs a window, so it doesn't work with --headless:
##   godot -s tools/bake_icons.gd
## Names after "--" make only those pictures.

const SIZE := 256
## Dark border around every picture, as a part of the picture size.
const BORDER := 0.07
const BORDER_SHADER := "
shader_type canvas_item;
uniform float border;
void fragment() {
	float edge = 0.0;
	for (int ring = 1; ring <= 4; ring++) {
		for (int i = 0; i < 48; i++) {
			float a = float(i) * TAU / 48.0;
			edge = max(edge, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * border * float(ring) / 4.0).a);
		}
	}
	vec4 inside = texture(TEXTURE, UV);
	vec3 color = mix(vec3(0.09, 0.04, 0.13), inside.rgb / max(inside.a, 0.001), inside.a);
	COLOR = vec4(color, max(edge, inside.a));
}"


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

	var border_view := SubViewport.new()
	border_view.size = view.size
	border_view.transparent_bg = true
	border_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(border_view)
	var flat := TextureRect.new()
	flat.texture = view.get_texture()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = BORDER_SHADER
	material.set_shader_parameter("border", BORDER)
	flat.material = material
	border_view.add_child(flat)

	var ids: Array = rules.fruits.keys() + rules.treasures.keys() + rules.brushes.keys() + ["egg_basic", "egg_light", "egg_dark", "coin", "shard", "heart", "heart_broken", "halo", "horns", "crown", "hand", "glove", "camera", "eye", "mystery_chest", "dragon_kid", "trophy"]
	for animal: String in ["injector"] + rules.animals_to_wear.keys():
		ids.append("dna_" + animal)
	for kind: String in ["run", "climb", "swim", "fly", "chest", "relic", "rest", "boss", "special"]:
		ids.append("stop_" + kind)
	for relic: String in rules.relics:
		ids.append("relic_" + relic)
	if not OS.get_cmdline_user_args().is_empty():
		ids = Array(OS.get_cmdline_user_args())
	for id: String in ids:
		var model: Node3D = models.create(id)
		view.add_child(model)
		model.rotation.y = -0.35 if id != "coin" else 0.3
		if id in ["monkeystaff", "fireorb", "rockorb", "moonorb", "hand", "glove", "camera", "eye", "trophy", "heart", "heart_broken", "horns"] or id.begins_with("relic_") or id.begins_with("stop_") and id != "stop_chest":
			model.rotation.y = 0.0
		var box := AABB()
		model.process_mode = Node.PROCESS_MODE_DISABLED
		for part: Node in [model] + model.find_children("*", "MeshInstance3D", true, false):
			if part is MeshInstance3D:
				var place: Transform3D = model.global_transform.affine_inverse() * part.global_transform
				var own: AABB = Transform3D(Basis.from_scale(model.scale)) * place * part.get_aabb()
				box = own if box.size == Vector3.ZERO else box.merge(own)
		var middle := Basis(Vector3.UP, model.rotation.y) * box.get_center()
		var radius := maxf(box.size.x, box.size.y) * 0.5
		camera.position = middle + Vector3(0, 0.25, 1).normalized() * radius * 7.4
		camera.look_at(middle)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := border_view.get_texture().get_image()
		picture.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		picture.save_png("res://assets/icons/%s.png" % id)
		model.free()
	print("%d icons saved" % ids.size())
	quit()
