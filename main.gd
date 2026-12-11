extends Node3D

var speed: float = 3.2
var menu: PanelContainer
var menu_body: VBoxContainer
var menu_button: Button
var options_button: Button
var prefs := ConfigFile.new()
var world_names: Dictionary = {}
var tint_materials: Array[StandardMaterial3D] = []
var config_url := "https://www.google.com/"
var world: Node3D
var bat_signal: Node3D
var player: CharacterBody3D
var camera: Camera3D
var heading: Label
var hint: Label
var action_button: Button
var current_world: String = "hub"
var movement := Vector2.ZERO
var move_finger: int = -1
var look_finger: int = -1
var move_start := Vector2.ZERO
var selected: StaticBody3D
var up_button: Button
var down_button: Button
var textures: Dictionary = {}
var tower_button: Button
var tower: Node3D
var tower_visible := true
var tower_tween: Tween
var world_environment: Environment
var import_dialog: FileDialog
var import_mode := ""
var imported_textures: Dictionary = {}
var status_text := ""
var fly_button: Button
var quick_button: Button
var flying := false
var tap_starts: Dictionary = {}
var pending_tap := Vector2(-1, -1)
var menu_scroll: ScrollContainer
var shortcut_labels: Dictionary = {}
var poster_sprites: Dictionary = {}
var poster_slot := ""
var sun_light: DirectionalLight3D
var room_lights: Array[OmniLight3D] = []
var flight_touch: Dictionary = {}
var lift_time := 0.0
var theme_materials: Array[StandardMaterial3D] = []
var object_edit := false
var star_field: Node3D
var earth_portals: Array[StaticBody3D] = []
var earth_spawn := Vector3.ZERO
var earth_water: Array[ShaderMaterial] = []
var orb: Node3D
var orb_base := Vector3.ZERO
var scene_clock := 0.0
var water_material: ShaderMaterial
var exterior_lights: Array[OmniLight3D] = []
var weather := "clear"
var time_mode := "day"
var auto_weather := true
var auto_day := true
var weather_left := 0.0
var day_left := 0.0
var climate_rng := RandomNumberGenerator.new()
var climate_tween: Tween
var rain: CPUParticles3D
var nature_groups: Array[MultiMeshInstance3D] = []
var graphics_quality := "balanced"
var sanctuary_lights: Array[OmniLight3D] = []

func _ready() -> void:
	var environment_node := WorldEnvironment.new()
	var env := Environment.new()
	world_environment = env
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#6289b5")
	sky_material.sky_horizon_color = Color("#f0cdb4")
	sky_material.ground_bottom_color = Color("#3d5256")
	sky_material.ground_horizon_color = Color("#c9b9a2")
	sky.sky_material = sky_material
	env.sky = sky
	prefs.load("user://reborn.cfg")
	speed = float(prefs.get_value("general", "speed", 3.2))
	config_url = str(prefs.get_value("general", "url", "https://www.google.com/"))
	var catalog = JSON.parse_string(FileAccess.get_file_as_string("res://worlds/catalog.json"))
	if catalog is Dictionary:
		world_names = catalog
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("111a29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aabed9")
	env.ambient_light_energy = 0.8
	environment_node.environment = env
	add_child(environment_node)
	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 0.70
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	create_player()
	create_hud()
	if "--earth80-suite" in OS.get_cmdline_user_args():
		run_earth80_suite.call_deferred()
	elif "--earth80-area" in OS.get_cmdline_user_args():
		var args := OS.get_cmdline_user_args()
		var idx := args.find("--earth80-area")
		if idx + 1 < args.size() and args[idx + 1] in EARTH_AREAS:
			load_world(args[idx + 1])
			if "--capture" in args: capture_earth80.call_deferred(args[idx + 1])
		else: get_tree().quit(1)
	elif "--earth80-test" in OS.get_cmdline_user_args():
		load_world("earth80")
		if "--capture" in OS.get_cmdline_user_args(): capture_earth80.call_deferred("earth80")
	elif "--earth80-cave-test" in OS.get_cmdline_user_args():
		load_world("earth80_cave")
		if "--capture" in OS.get_cmdline_user_args(): capture_earth80.call_deferred("earth80_cave")
	elif "--earth80-upper-test" in OS.get_cmdline_user_args():
		load_world("earth80_upper")
	elif "--earth80-attic-test" in OS.get_cmdline_user_args():
		load_world("earth80_attic")
	elif "--earth80-deep-test" in OS.get_cmdline_user_args():
		load_world("earth80_deep")
	elif "--library-test" in OS.get_cmdline_user_args():
		load_world("library_lab")
		if "--capture" in OS.get_cmdline_user_args(): capture_library.call_deferred()
	else:
		load_world("earth80")

func create_player() -> void:
	player = CharacterBody3D.new()
	player.floor_snap_length = 0.35
	add_child(player)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.65
	shape.shape = capsule
	shape.position.y = 0.825
	player.add_child(shape)
	camera = Camera3D.new()
	camera.position.y = 1.55
	camera.fov = 78
	player.add_child(camera)
	camera.current = true

func create_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = classic_theme()
	heading = Label.new()
	heading.position = Vector2(24, 16)
	heading.add_theme_font_size_override("font_size", 26)
	root.add_child(heading)
	hint = Label.new()
	root.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -500
	hint.offset_right = 500
	hint.offset_top = -76
	hint.offset_bottom = -18
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 19)
	var crosshair := Label.new()
	root.add_child(crosshair)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -18
	crosshair.offset_right = 18
	crosshair.offset_top = -20
	crosshair.offset_bottom = 20
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 26)
	action_button = Button.new()
	action_button.text = "INTERAGISCI / E"
	root.add_child(action_button)
	action_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action_button.offset_left = -210
	action_button.offset_right = -24
	action_button.offset_top = -90
	action_button.offset_bottom = -24
	action_button.focus_mode = Control.FOCUS_NONE
	action_button.pressed.connect(interact)
	var instructions := Label.new()
	root.add_child(instructions)
	instructions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	instructions.offset_left = 24
	instructions.offset_top = -85
	instructions.text = "SINISTRA: movimento\nDESTRA: visuale"
	instructions.add_theme_font_size_override("font_size", 18)
	menu_button = Button.new()
	root.add_child(menu_button)
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_button.offset_left = -300
	menu_button.offset_right = -155
	menu_button.offset_top = 12
	menu_button.offset_bottom = 68
	menu_button.text = "MONDI"
	menu_button.pressed.connect(show_worlds)
	options_button = Button.new()
	root.add_child(options_button)
	options_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	options_button.offset_left = -150
	options_button.offset_right = -12
	options_button.offset_top = 12
	options_button.offset_bottom = 68
	options_button.text = "OPZIONI"
	options_button.pressed.connect(show_options)
	up_button = view_button(root, "▲", -220, -158, -95)
	down_button = view_button(root, "▼", -150, -88, -95)
	up_button.pressed.connect(func():
		if not flying: camera.rotation.x = clampf(camera.rotation.x + 0.22, -1.35, 1.35)
	)
	down_button.pressed.connect(func():
		if not flying: camera.rotation.x = clampf(camera.rotation.x - 0.22, -1.35, 1.35)
	)
	tower_button = view_button(root, "TORRE", -326, -228, -95)
	tower_button.pressed.connect(toggle_tower)
	fly_button = view_button(root, "VOLO", -430, -334, -95)
	fly_button.pressed.connect(toggle_flight)
	quick_button = view_button(root, "APP", -535, -438, -95)
	quick_button.pressed.connect(show_panel.bind("quick"))
	for child in root.get_children():
		if child is Label:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu = PanelContainer.new()
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.offset_left = -330
	menu.offset_right = 330
	menu.offset_top = -290
	menu.offset_bottom = 290
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	menu.add_child(margin)
	menu_scroll = ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(menu_scroll)
	menu_body = VBoxContainer.new()
	menu_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_body.add_theme_constant_override("separation", 7)
	menu_scroll.add_child(menu_body)
	menu.hide()
	import_dialog = FileDialog.new()
	import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	import_dialog.use_native_dialog = true
	add_child(import_dialog)
	import_dialog.file_selected.connect(import_selected)

func view_button(root: Control, label: String, left: float, right: float, bottom: float) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_NONE
	root.add_child(btn)
	btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = left
	btn.offset_right = right
	btn.offset_top = bottom - 58
	btn.offset_bottom = bottom
	return btn

func start_menu(title: String) -> void:
	movement = Vector2.ZERO
	move_finger = -1
	look_finger = -1
	tap_starts.clear()
	pending_tap = Vector2(-1, -1)
	menu_scroll.scroll_vertical = 0
	for child in menu_body.get_children():
		menu_body.remove_child(child)
		child.queue_free()
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 26)
	menu_body.add_child(title_label)
	menu.show()

func add_menu_button(parent: Control, label: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	button.pressed.connect(callback)

func show_worlds() -> void:
	start_menu("NAVIGATORE / MONDI REBORN")
	var grid := GridContainer.new()
	grid.columns = 2
	menu_body.add_child(grid)
	for id in world_names:
		add_menu_button(grid, str(world_names[id]), choose_world.bind(str(id)))
	if FileAccess.file_exists("user://loft_original.glb"):
		add_menu_button(grid, "Loft originale (anteprima)", choose_world.bind("original_preview"))
	add_menu_button(menu_body, "Earth-80 / tutti i piani", show_earth_levels)
	add_menu_button(menu_body, "Asset personali GLB", show_private_assets)
	add_menu_button(menu_body, "Chiudi", menu.hide)

func choose_world(id: String) -> void:
	menu.hide()
	load_world.call_deferred(id)

func show_options() -> void:
	start_menu("PERSONALIZZAZIONE / OPZIONI")
	var caption := Label.new()
	caption.text = "Colore delle pareti del mondo corrente"
	menu_body.add_child(caption)
	var colors := HBoxContainer.new()
	menu_body.add_child(colors)
	for entry in [["Blu", "#405a83"], ["Caldo", "#95745d"], ["Verde", "#526e59"], ["Originale", ""]]:
		add_menu_button(colors, entry[0], set_tint.bind(entry[1]))
	var speed_label := Label.new()
	speed_label.text = "Velocita di movimento"
	menu_body.add_child(speed_label)
	var slider := HSlider.new()
	slider.min_value = 1.5
	slider.max_value = 5.0
	slider.step = 0.1
	slider.value = speed
	slider.custom_minimum_size.y = 42
	menu_body.add_child(slider)
	slider.value_changed.connect(change_speed)
	var url_label := Label.new()
	url_label.text = "Indirizzo HTTPS del terminale personale"
	menu_body.add_child(url_label)
	var edit := LineEdit.new()
	edit.text = config_url
	edit.custom_minimum_size.y = 48
	menu_body.add_child(edit)
	add_menu_button(menu_body, "Salva collegamento", save_url.bind(edit))
	add_menu_button(menu_body, "Poster e fotografie", show_posters)
	add_menu_button(menu_body, "Atmosfera e cielo", show_atmosphere)
	add_menu_button(menu_body, "Meteo e mondo vivo", show_climate)
	add_menu_button(menu_body, "Qualità grafica", show_quality)
	add_menu_button(menu_body, "Stili e materiali", show_styles)
	add_menu_button(menu_body, "Mondo esterno / viaggi", show_exterior)
	add_menu_button(menu_body, "Elara", show_elara)
	if current_world.begins_with("earth80"):
		add_menu_button(menu_body, "Navigatore piani e sotterranei", show_earth_levels)
		add_menu_button(menu_body, "Asset personali GLB", show_private_assets)
	add_menu_button(menu_body, "Modifica oggetti: " + ("ON" if object_edit else "OFF"), toggle_edit)
	add_menu_button(menu_body, "Risorse originali / importazione", show_import_menu)
	add_menu_button(menu_body, "Torna al mondo", menu.hide)

func save_url(edit: LineEdit) -> void:
	if edit.text.strip_edges().begins_with("https://"):
		config_url = edit.text.strip_edges()
		prefs.set_value("general", "url", config_url)
		prefs.save("user://reborn.cfg")
		menu.hide()
	else:
		edit.text = config_url

func change_speed(value: float) -> void:
	speed = value
	prefs.set_value("general", "speed", speed)
	prefs.save("user://reborn.cfg")

func set_tint(value: String) -> void:
	prefs.set_value(current_world, "tint", value)
	prefs.save("user://reborn.cfg")
	apply_tint()

func apply_tint() -> void:
	var value := str(prefs.get_value(current_world, "tint", ""))
	for mat in tint_materials:
		mat.albedo_color = Color.from_string(value, mat.get_meta("base_color"))

func vector3_of(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))

func load_world(id: String) -> void:
	if not id.is_valid_identifier():
		return
	if id == "original_preview":
		load_original_preview()
		return
	var path := "user://worlds/" + id + ".json"
	if not FileAccess.file_exists(path):
		path = "res://worlds/" + id + ".json"
	if not FileAccess.file_exists(path):
		push_warning("Mondo non trovato: " + id)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("boxes") or not data.has("spawn"):
		push_warning("Mondo non valido: " + id)
		return
	if tower_tween != null and tower_tween.is_valid():
		tower_tween.kill()
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	tint_materials.clear()
	selected = null
	earth_portals.clear()
	earth_water.clear()
	star_field = null
	bat_signal = null
	world = Node3D.new()
	add_child(world)
	current_world = id
	reborn_chunks.clear()
	camera.far = 650.0 if id == "colonna" else 400.0
	flying = false
	fly_button.text = "VOLO"
	fly_button.visible = id in ["loft", "colonna"] or id.begins_with("earth80")
	shortcut_labels.clear()
	flight_touch.clear()
	lift_time = 0.0
	theme_materials.clear()
	poster_sprites.clear()
	room_lights.clear()
	exterior_lights.clear()
	sanctuary_lights.clear()
	nature_groups.clear()
	rain = null
	if climate_tween != null and climate_tween.is_valid(): climate_tween.kill()
	world_environment.fog_enabled = false
	orb = null
	water_material = null
	player.collision_mask = 1
	player.collision_layer = 1
	tower = Node3D.new()
	tower.name = "NavigatorTower"
	world.add_child(tower)
	tower_visible = true
	tower_button.visible = id in ["loft", "colonna"] or id.begins_with("earth80")
	tower_button.text = "PIANI" if id.begins_with("earth80") else "TORRE"
	world_environment.background_mode = Environment.BG_SKY if id in ["loft", "colonna", "earth80", "earth80_ground", "earth80_upper", "earth80_attic", "earth80_tower"] else Environment.BG_COLOR
	heading.text = ("GOTHAM LEGACY / " if id.begins_with("earth80") else "3DNA REBORN / ") + str(data.get("name", id)).to_upper()
	for item in data["boxes"]:
		make_box(item)
	if id == "library_lab":
		load_library_lab()
	if id in ["loft", "colonna"]:
		if id == "colonna":
			reborn_landscape()
			reborn_places()
		else:
			create_mountain_landscape()
			create_water()
			create_nature()
		decorate_lighting()
		if id == "colonna":
			create_colonna_hill()
			create_garden_water()
			# Regional trees are streamed with terrain.
		else:
			create_hinterland()
			create_sanctuary_lights()
		if id != "colonna": create_rockscape()
		create_stars()
		create_rain()
		climate_rng.randomize()
		apply_style(str(prefs.get_value("loft", "style", "classic")))
		time_mode = str(prefs.get_value("loft", "atmosphere", "day"))
		weather = str(prefs.get_value("loft", "weather", "clear"))
		auto_weather = bool(prefs.get_value("loft", "auto_weather", true))
		auto_day = bool(prefs.get_value("loft", "auto_day", true))
		weather_left = climate_rng.randf_range(180.0, 360.0)
		day_left = climate_rng.randf_range(150.0, 300.0)
		apply_climate(false)
		apply_quality(str(prefs.get_value("loft", "quality", "balanced")))
	elif id.begins_with("earth80"):
		time_mode = str(prefs.get_value("earth80", "atmosphere", "night"))
		weather = str(prefs.get_value("earth80", "weather", "clear"))
		auto_weather = bool(prefs.get_value("earth80", "auto_weather", false))
		auto_day = bool(prefs.get_value("earth80", "auto_day", false))
		climate_rng.randomize()
		weather_left = climate_rng.randf_range(180.0, 360.0)
		day_left = climate_rng.randf_range(150.0, 300.0)
		if id in ["earth80", "earth80_ground", "earth80_upper", "earth80_attic", "earth80_tower"]:
			create_stars()
			create_bat_signal()
			create_rain()
			apply_climate(false)
		else:
			create_gotham_cavern()
			world_environment.background_color = Color("#101522")
			world_environment.ambient_light_color = Color("#aabbd0")
			world_environment.ambient_light_energy = 0.38 if id in ["earth80_ground", "earth80_upper", "earth80_attic", "earth80_tower"] else 0.40
			sun_light.light_energy = 0.0
		apply_earth_style(str(prefs.get_value("earth80", "style", "gothic")))
		apply_quality(str(prefs.get_value("earth80", "quality", "balanced")))
	elif id != "library_lab":
		sun_light.light_energy = 0.75
		world_environment.background_color = Color("#111a29")
		world_environment.ambient_light_color = Color("#aabed9")
		world_environment.ambient_light_energy = 0.8
	apply_tint()
	player.position = vector3_of(data["spawn"])
	earth_spawn = player.position
	player.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO

func make_box(item: Dictionary) -> void:
	var body := StaticBody3D.new()
	if item.get("tower", false):
		tower.add_child(body)
	else:
		world.add_child(body)
	body.position = vector3_of(item["position"])
	if item.has("rotation"):
		body.rotation_degrees = vector3_of(item["rotation"])
	var dimensions := vector3_of(item["size"])
	var mesh := MeshInstance3D.new()
	if item.get("shape", "box") == "sphere":
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 24
		sphere.rings = 12
		mesh.mesh = sphere
		mesh.scale = dimensions
	elif item.get("shape", "box") == "torus":
		var ring := TorusMesh.new()
		ring.inner_radius = dimensions.x * 0.40
		ring.outer_radius = dimensions.x * 0.50
		mesh.mesh = ring
	elif item.get("shape", "box") == "cone":
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = dimensions.x / 2.0
		cone.height = dimensions.y
		cone.radial_segments = 7
		mesh.mesh = cone
	elif item.get("shape", "box") == "cylinder":
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = dimensions.x / 2.0
		cylinder.bottom_radius = dimensions.x / 2.0
		cylinder.height = dimensions.y
		mesh.mesh = cylinder
	else:
		var box := BoxMesh.new()
		box.size = dimensions
		mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.from_string(str(item.get("color", "#999999")), Color.GRAY)
	mat.roughness = float(item.get("roughness", 0.82))
	mat.metallic = float(item.get("metallic", 0.0))
	if item.has("texture"):
		var tex_name := str(item["texture"])
		if current_world == "colonna":
			if tex_name in ["wood","beam"]: tex_name = "lab_wood"
			elif tex_name in ["chapel_stone","rockface"]: tex_name = "lab_stone"
		if not textures.has(tex_name):
			textures[tex_name] = surface_texture(tex_name)
		if textures[tex_name] is Texture2D:
			mat.albedo_texture = textures[tex_name]
			if not tex_name.is_empty():
				var normal_path := "res://materials/photo/" + tex_name + "_normal.jpg"
				var rough_path := "res://materials/photo/" + tex_name + "_rough.jpg"
				if ResourceLoader.exists(normal_path):
					mat.normal_enabled = true
					mat.normal_texture = load(normal_path) as Texture2D
					mat.normal_scale = 0.6
				if ResourceLoader.exists(rough_path):
					mat.roughness_texture = load(rough_path) as Texture2D
					mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			if tex_name in ["brick", "wood", "beam", "stone"] or (current_world.begins_with("earth80") and tex_name in ["lab_wood","lab_stone","gothic_parquet","gothic_marble"]):
				mat.set_meta("earth_original_color", mat.albedo_color)
				mat.set_meta("theme_texture", tex_name)
				mat.set_meta("original_texture", mat.albedo_texture)
				theme_materials.append(mat)
			if item.get("tile", true):
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				var scale_value := float(item.get("tile_scale", 0.65))
				mat.uv1_scale = Vector3.ONE * scale_value
			else:
				mat.uv1_scale = Vector3.ONE
				mat.uv1_offset = Vector3(0, 0, 0)
	if item.get("glass", false):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = float(item.get("opacity", 0.70))
		if item.get("window", false):
			mat.roughness = 0.2
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if item.get("unlit", false):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if item.get("tint", false):
		mat.set_meta("base_color", mat.albedo_color)
		tint_materials.append(mat)
	if item.get("glow", false):
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 0.6
	mesh.material_override = mat
	if item.get("water_surface", false) or item.get("waterfall", false):
		mesh.material_override = earth_water_material(bool(item.get("waterfall", false)))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if item.has("model") and reborn_model(body,item,dimensions):
		mesh.free()
	elif item.get("visible", true) or (item.has("model") and not str(item["model"]).begins_with("private_")):
		body.add_child(mesh)
		if item.has("lamp"):
			var lamp := OmniLight3D.new()
			lamp.light_color = Color.from_string(str(item.get("lamp_color", "#ffd5a1")), Color("#ffd5a1"))
			lamp.light_energy = float(item.get("lamp_energy", 1.0))
			lamp.omni_range = float(item.get("lamp_range", 5.0))
			lamp.set_meta("earth_base_energy", lamp.light_energy)
			body.add_child(lamp)
			if item["lamp"] == "sanctuary": sanctuary_lights.append(lamp)
			elif item["lamp"] == "outside": exterior_lights.append(lamp)
			else: room_lights.append(lamp)
		if item.get("orb", false):
			orb = body
			orb_base = body.position
	else:
		mesh.free()
	if item.get("art", null) != null:
		var art_tex := load("res://materials/" + str(item["art"]) + ".svg") as Texture2D
		if art_tex != null:
			var artwork := Sprite3D.new()
			artwork.texture = art_tex
			artwork.shaded = not item.get("glow", false)
			artwork.pixel_size = 0.001
			var art_size: Array = item.get("art_size", [dimensions.x, dimensions.y])
			artwork.scale = Vector3(float(art_size[0])/(art_tex.get_width()*0.001), float(art_size[1])/(art_tex.get_height()*0.001), 1.0)
			artwork.position.z = float(item.get("art_offset", dimensions.z/2.0+0.01))
			body.add_child(artwork)
	if item.has("poster_id"):
		var slot_id := str(item["poster_id"])
		var picture := Sprite3D.new()
		picture.shaded = false
		picture.pixel_size = 0.001
		picture.position.z = dimensions.z / 2.0 + 0.014
		picture.set_meta("frame_size", Vector2(dimensions.x * 0.91, dimensions.y * 0.89))
		body.add_child(picture)
		poster_sprites[slot_id] = picture
		refresh_poster(slot_id)
	if item.has("original_button"):
		var image_id := str(item["original_button"])
		var button_tex := get_original_texture(image_id)
		if button_tex != null:
			var art := Sprite3D.new()
			art.texture = button_tex
			art.pixel_size = 0.001
			art.scale = Vector3(dimensions.x / (float(button_tex.get_width()) * 0.001), dimensions.y / (float(button_tex.get_height()) * 0.001), 1.0)
			art.position.z = dimensions.z / 2.0 + 0.006
			art.shaded = false
			body.add_child(art)
	if item.get("solid", true) or (current_world.begins_with("earth80") and item.has("action")):
		if not item.get("solid", true):
			body.collision_layer = 2
			body.collision_mask = 0
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collision.shape = shape
		body.add_child(collision)
	if item.has("action"):
		body.set_meta("action", item["action"])
		body.set_meta("label", item.get("label", "Oggetto"))
		if current_world.begins_with("earth80") and item["action"].get("type", "") == "world": earth_portals.append(body)
		var label := Label3D.new()
		label.text = str(item.get("label", "Oggetto"))
		if item.has("caption"):
			label.text = str(item["caption"])
		label.position.y = dimensions.y / 2.0 + 0.12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 42
		label.pixel_size = float(item.get("label_size", 0.005))
		if item.has("shortcut_key"):
			var slot := str(item["shortcut_key"])
			label.text = str(prefs.get_value("shortcut_names", slot, item.get("label", "")))
			label.position = Vector3(0, -dimensions.y * 0.29, dimensions.z / 2.0 + 0.04)
			label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			label.font_size = 34
			label.pixel_size = 0.0038
			label.outline_size = 4
			shortcut_labels[slot] = label
			if item.has("glyph"):
				var glyph := Label3D.new()
				glyph.text = str(item["glyph"])
				glyph.font_size = 64
				glyph.pixel_size = 0.0045
				glyph.position = Vector3(0, dimensions.y * 0.13, dimensions.z / 2.0 + 0.04)
				glyph.modulate = Color("#dcecff")
				body.add_child(glyph)
		if item.get("show_label", true):
			body.add_child(label)
		else:
			label.free()

func set_tower_collision(enabled: bool) -> void:
	if not is_instance_valid(tower):
		return
	for body in tower.get_children():
		for part in body.get_children():
			if part is CollisionShape3D:
				part.set_deferred("disabled", not enabled)

func toggle_tower() -> void:
	if current_world.begins_with("earth80"):
		show_earth_levels()
		return
	if current_world not in ["loft", "colonna"] or not is_instance_valid(tower):
		return
	if tower_tween != null and tower_tween.is_valid():
		tower_tween.kill()
	tower_visible = not tower_visible
	selected = null
	set_tower_collision(false)
	tower.show()
	tower_tween = create_tween().set_parallel(true)
	tower_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tower_tween.tween_property(tower, "position:y", 0.0 if tower_visible else -2.2, 0.48)
	tower_tween.chain().tween_callback(finish_tower_animation)

func finish_tower_animation() -> void:
	if not is_instance_valid(tower):
		return
	tower.visible = tower_visible
	set_tower_collision(tower_visible)

func rotate_view(delta: Vector2) -> void:
	player.rotate_y(-delta.x * 0.003)
	camera.rotation.x = clampf(camera.rotation.x - delta.y * 0.003, -1.35, 1.35)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(menu):
		return
	if event is InputEventScreenTouch and not event.pressed:
		flight_touch.erase(event.index)
	if menu.visible:
		return
	if event is InputEventScreenTouch and event.pressed and flying:
		if up_button.get_global_rect().has_point(event.position):
			flight_touch[event.index] = 1.0
			lift_time = 0.0
			return
		if down_button.get_global_rect().has_point(event.position):
			flight_touch[event.index] = -1.0
			lift_time = 0.0
			return
	if event is InputEventScreenTouch:
		if event.pressed:
			if action_button.get_global_rect().has_point(event.position) or menu_button.get_global_rect().has_point(event.position) or options_button.get_global_rect().has_point(event.position) or up_button.get_global_rect().has_point(event.position) or down_button.get_global_rect().has_point(event.position) or (tower_button.visible and tower_button.get_global_rect().has_point(event.position)) or (fly_button.visible and fly_button.get_global_rect().has_point(event.position)) or quick_button.get_global_rect().has_point(event.position):
				return
			tap_starts[event.index] = [event.position, Time.get_ticks_msec()]
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.5 and move_finger == -1:
				move_finger = event.index
				move_start = event.position
			elif look_finger == -1:
				look_finger = event.index
		else:
			if tap_starts.has(event.index):
				var start: Array = tap_starts[event.index]
				if event.position.distance_to(start[0]) < 18.0:
					var held := Time.get_ticks_msec() - int(start[1])
					if held < 350 or held >= 550:
						pending_long_press = held >= 550
						pending_tap = event.position
				tap_starts.erase(event.index)
			if event.index == move_finger:
				move_finger = -1
				movement = Vector2.ZERO
			if event.index == look_finger:
				look_finger = -1
	elif event is InputEventScreenDrag:
		if tap_starts.has(event.index) and event.position.distance_to(tap_starts[event.index][0]) > 18.0:
			tap_starts.erase(event.index)
		if event.index == move_finger:
			movement = ((event.position - move_start) / 80.0).limit_length()
		elif event.index == look_finger:
			rotate_view(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotate_view(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		interact()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if menu.visible:
		player.velocity = Vector3.ZERO
		return
	if pending_tap.x >= 0.0:
		var screen_point := pending_tap
		pending_tap = Vector2(-1, -1)
		var from := camera.project_ray_origin(screen_point)
		var to := from + camera.project_ray_normal(screen_point) * 18.0
		var touch_query := PhysicsRayQueryParameters3D.create(from, to)
		touch_query.exclude = [player.get_rid()]
		var touch_hit := get_world_3d().direct_space_state.intersect_ray(touch_query)
		if not touch_hit.is_empty() and touch_hit.get("collider") is StaticBody3D and touch_hit["collider"].has_meta("action"):
			selected = touch_hit["collider"]
			var long_press := pending_long_press
			pending_long_press = false
			if long_press and selected.get_meta("action").get("type","") == "object_link":
				reborn_edit(str(selected.get_meta("action").get("key","")),str(selected.get_meta("label","Oggetto")))
			else:
				interact()
			return
		pending_long_press = false
	var axis := movement
	if Input.is_physical_key_pressed(KEY_W): axis.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): axis.y += 1.0
	if Input.is_physical_key_pressed(KEY_A): axis.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): axis.x += 1.0
	axis = axis.limit_length()
	if current_world == "original_preview":
		player.velocity = camera.global_transform.basis * Vector3(axis.x, 0, axis.y) * speed
		player.move_and_slide()
		hint.text = "ANTEPRIMA: guarda in alto/basso e avanza per volare. MONDI per uscire."
		return
	var direction := player.transform.basis * Vector3(axis.x, 0, axis.y)
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if flying:
		var vertical := 0.0
		for finger in flight_touch:
			vertical += float(flight_touch[finger])
		if up_button.is_pressed() or Input.is_physical_key_pressed(KEY_SPACE): vertical += 1.0
		if down_button.is_pressed() or Input.is_physical_key_pressed(KEY_SHIFT): vertical -= 1.0
		if lift_time > 0.0:
			lift_time -= delta
			vertical = maxf(vertical, 1.0)
		player.velocity.y = clampf(vertical, -1.0, 1.0) * 3.8
		if player.position.y > 180.0: player.velocity.y = minf(player.velocity.y, 0.0)
		if player.position.y < -1.0: player.velocity.y = maxf(player.velocity.y, 0.0)
	else:
		if not player.is_on_floor():
			player.velocity.y -= 9.8 * delta
		else:
			player.velocity.y = 0
	player.move_and_slide()
	var boundary := REBORN_LIMIT-2.0 if current_world == "colonna" else 210.0
	if player.position.y < -6.0 or absf(player.position.x) > boundary or absf(player.position.z) > boundary:
		player.position = earth_spawn if current_world.begins_with("earth80") else Vector3(0, 0.2, 5.6)
		player.velocity = Vector3.ZERO
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_transform.basis.z * 5.0)
	query.exclude = [player.get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	selected = null
	if not result.is_empty():
		var hit = result.get("collider")
		if hit is StaticBody3D and hit.has_meta("action"):
			selected = hit
	if not is_instance_valid(selected) and current_world.begins_with("earth80"):
		selected = nearest_earth_portal()
	if is_instance_valid(selected):
		var a: Dictionary = selected.get_meta("action")
		var display := str(prefs.get_value("shortcut_names",str(a.get("key","")),selected.get_meta("label"))) if a.get("type","") == "object_link" else str(selected.get_meta("label"))
		hint.text = display + " / INTERAGISCI"
	else:
		hint.text = "Esplora il mondo e inquadra un oggetto luminoso."

func interact() -> void:
	if not is_instance_valid(selected) and current_world.begins_with("earth80"):
		selected = nearest_earth_portal()
	if not is_instance_valid(selected):
		return
	var action: Dictionary = selected.get_meta("action")
	match action.get("type", ""):
		"object_link":
			var key := str(action.get("key",""))
			if key == "earth80_batcomputer":
				show_batcomputer_menu()
				return
			if key in ["earth80_batmobile_terminal","private_batmobile_1989"]:
				show_batmobile_selector()
				return
			if key in ["earth80_suit_terminal","earth80_batwing_terminal"] or key.begins_with("earth80_import_capsule_"):
				show_private_assets()
				return
			var target := str(prefs.get_value("shortcuts",key,""))
			if object_edit or target.is_empty(): reborn_edit(key,str(selected.get_meta("label","Oggetto")))
			else: open_shortcut(key,target)
		"world":
			load_world.call_deferred(str(action.get("target", "hub")))
		"menu":
			show_worlds()
		"kiosk":
			show_kiosk()
		"style":
			show_styles()
		"sky":
			show_atmosphere()
		"outside":
			show_exterior()
		"elara":
			show_elara()
		"climate":
			show_climate()
		"edit_slot":
			var key := str(action.get("key", ""))
			edit_shortcut(key.get_slice("_", 0), key, str(action.get("name", "Collegamento")), str(action.get("target", "")))
		"options":
			show_options()
		"panel":
			show_panel(str(action.get("target", "apps")))
		"poster":
			show_poster(str(action.get("target", "")))
		"shortcut":
			var key := str(action.get("key", ""))
			if object_edit or str(prefs.get_value("shortcuts", key, action.get("target", ""))).is_empty():
				edit_shortcut(key.get_slice("_", 0), key, str(selected.get_meta("label")), str(action.get("target", "")))
			else:
				open_shortcut(key, str(action.get("target", "")))
		"personal":
			if config_url.begins_with("https://"):
				OS.shell_open(config_url)
		"url":
			var url := str(action.get("target", ""))
			if url.begins_with("https://"):
				OS.shell_open(url)

# Configurable launcher panels: native Android intent for installed packages,
# HTTPS for websites. No permissions for reading user files or contacts.
const PANEL_DEFAULTS = {
	"games": [["Gioco 1", ""], ["Gioco 2", ""], ["Gioco 3", ""], ["Gioco 4", ""], ["Gioco 5", ""], ["Gioco 6", ""]],
	"quick": [["ChatGPT", "com.openai.chatgpt"], ["Notion", "notion.id"], ["Musica", "com.spotify.music"], ["Maps", "com.google.android.apps.maps"], ["Preferito 1", ""], ["Preferito 2", ""]],
	"apps": [["ChatGPT", "com.openai.chatgpt"], ["Notion", "notion.id"], ["Gmail", "com.google.android.gm"], ["Chrome", "com.android.chrome"], ["Maps", "com.google.android.apps.maps"], ["Calendario", "com.google.android.calendar"]],
	"media": [["Spotify", "com.spotify.music"], ["YouTube", "com.google.android.youtube"], ["VLC", "org.videolan.vlc"]],
	"browser": [["Google", "https://www.google.com/"], ["Wikipedia", "https://it.wikipedia.org/"], ["GitHub", "https://github.com/"]]
}

func show_panel(kind: String) -> void:
	start_menu({"apps":"APPLICATIONS", "media":"MEDIA", "browser":"BROWSER", "quick":"MENU PERSONALE"}.get(kind, "PANNELLO"))
	var entries: Array = PANEL_DEFAULTS.get(kind, []).duplicate(true)
	if kind != "quick":
		while entries.size() < 12:
			entries.append(["Slot " + str(entries.size() + 1), ""])
	for i in range(entries.size()):
		var pair: Array = entries[i]
		var key := kind + "_" + str(i)
		var row := HBoxContainer.new()
		menu_body.add_child(row)
		add_menu_button(row, str(prefs.get_value("shortcut_names", key, pair[0])), open_or_edit.bind(kind, key, str(pair[0]), str(pair[1])))
		add_menu_button(row, "Modifica", edit_shortcut.bind(kind, key, str(pair[0]), str(pair[1])))
	add_menu_button(menu_body, "Chiudi", menu.hide)

func edit_shortcut(kind: String, key: String, default_name: String, default_target: String) -> void:
	start_menu("MODIFICA COLLEGAMENTO")
	var name_edit := LineEdit.new()
	name_edit.text = str(prefs.get_value("shortcut_names", key, default_name))
	menu_body.add_child(name_edit)
	var target_edit := LineEdit.new()
	target_edit.text = str(prefs.get_value("shortcuts", key, default_target))
	menu_body.add_child(target_edit)
	var explanation := Label.new()
	explanation.text = "Indirizzo https:// oppure nome pacchetto Android (es. com.spotify.music)"
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(explanation)
	add_menu_button(menu_body, "Salva", func():
		prefs.set_value("shortcut_names", key, name_edit.text.strip_edges())
		prefs.set_value("shortcuts", key, target_edit.text.strip_edges())
		prefs.save("user://reborn.cfg")
		if shortcut_labels.has(key) and is_instance_valid(shortcut_labels[key]):
			shortcut_labels[key].text = name_edit.text.strip_edges()
		show_panel(kind)
	)
	add_menu_button(menu_body, "Scegli app installata", open_installed_apps.bind(kind,key,default_name,default_target))
	add_menu_button(menu_body, "Annulla", show_panel.bind(kind))

func open_shortcut(key: String, fallback: String) -> void:
	var target := str(prefs.get_value("shortcuts", key, fallback)).strip_edges()
	if target.begins_with("https://") or target.begins_with("http://"):
		if OS.shell_open(target) == OK:
			menu.hide()
		return
	if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper") and not target.is_empty():
		var runtime = Engine.get_singleton("AndroidRuntime")
		var activity = runtime.getActivity()
		var task := func():
			var wrapper = Engine.get_singleton("JavaClassWrapper")
			var intent_class = wrapper.wrap("android.content.Intent")
			var launch_intent = activity.getPackageManager().getLaunchIntentForPackage(target)
			if launch_intent == null:
				launch_intent = intent_class.Intent()
				launch_intent.setAction("android.intent.action.MAIN")
				launch_intent.addCategory("android.intent.category.LAUNCHER")
				launch_intent.setPackage(target)
			activity.startActivity(launch_intent)
			launch_finished.call_deferred(target, wrapper.get_exception() == null)
		activity.runOnUiThread(runtime.createRunnableFromGodotCallable(task))
		return
	launch_finished(target, false)

func launch_finished(target: String, success: bool) -> void:
	if success:
		menu.hide()
		return
	start_menu("COLLEGAMENTO NON DISPONIBILE")
	var notice := Label.new()
	notice.text = "Non riesco ad aprire " + target + ". Controlla che l'app sia installata oppure usa un indirizzo web."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(notice)
	add_menu_button(menu_body, "Chiudi", menu.hide)

func show_import_menu() -> void:
	start_menu("RISORSE ORIGINALI DEL LOFT")
	var explanation := Label.new()
	explanation.text = "Importa lo ZIP recuperato per applicare le immagini originali ai pulsanti della torre. Se hai convertito il W3D in GLB, puoi anche esplorare la geometria in anteprima volante."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(explanation)
	var status := Label.new()
	status.text = status_text
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(status)
	add_menu_button(menu_body, "Importa ZIP texture", pick_original.bind("zip"))
	add_menu_button(menu_body, "Importa scena GLB", pick_original.bind("glb"))
	if FileAccess.file_exists("user://loft_original.glb"):
		add_menu_button(menu_body, "Esplora GLB (anteprima)", choose_world.bind("original_preview"))
	add_menu_button(menu_body, "Torna", show_options)

func pick_original(kind: String) -> void:
	import_mode = kind
	import_dialog.filters = PackedStringArray(["*.zip; Archivio ZIP; application/zip"] if kind == "zip" else ["*.glb; Scena GLB; model/gltf-binary"])
	import_dialog.popup_centered_ratio(0.85)

func import_selected(path: String) -> void:
	if import_mode.begins_with("private_"):
		import_private_asset(path)
		return
	if import_mode == "poster":
		import_poster(path)
		return
	if import_mode == "zip":
		var reader := ZIPReader.new()
		if reader.open(path) != OK:
			status_text = "Non riesco ad aprire lo ZIP. Seleziona un file locale scaricato."
			show_import_menu()
			return
		var ids := ["104", "71", "75", "96", "97", "102", "103", "110", "111", "112", "107", "109"]
		DirAccess.make_dir_recursive_absolute("user://original_textures")
		var loaded := 0
		for entry in reader.get_files():
			var base := entry.get_file()
			for id in ids:
				if base == "642_XMED_jpeg" + id + ".jpg":
					var bytes := reader.read_file(entry)
					if bytes.size() > 0 and bytes.size() <= 1048576:
						var img := Image.new()
						if img.load_jpg_from_buffer(bytes) == OK:
							img.save_jpg("user://original_textures/" + id + ".jpg", 0.95)
							loaded += 1
		reader.close()
		imported_textures.clear()
		status_text = str(loaded) + " immagini dei pulsanti originali importate. Riapri il Loft per vederle."
		show_import_menu()
	elif import_mode == "glb":
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_length() > 157286400 or f.get_length() < 12:
			status_text = "GLB non leggibile oppure superiore a 150 MB."
			show_import_menu()
			return
		var bytes := f.get_buffer(f.get_length())
		f.close()
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_buffer(bytes, "", state) != OK:
			status_text = "Il file non è un GLB valido."
			show_import_menu()
			return
		var output := FileAccess.open("user://loft_original.glb", FileAccess.WRITE)
		if output != null:
			output.store_buffer(bytes)
			output.close()
			status_text = "Scena importata. Puoi aprirla in anteprima volante."
		show_import_menu()

func get_original_texture(id: String) -> Texture2D:
	if imported_textures.has(id):
		return imported_textures[id] as Texture2D
	var path := "user://original_textures/" + id + ".jpg"
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	imported_textures[id] = tex
	return tex

func load_original_preview() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file("user://loft_original.glb", state) != OK:
		status_text = "Impossibile leggere la scena."
		show_import_menu()
		return
	var model := doc.generate_scene(state)
	if model == null or not model is Node3D:
		if model != null:
			model.free()
		return
	if tower_tween != null and tower_tween.is_valid():
		tower_tween.kill()
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	world.add_child(model)
	var bounds := AABB()
	var found := false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var box: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if not found:
		world.remove_child(model)
		model.queue_free()
		load_world("loft")
		return
	var extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	var factor := 30.0 / maxf(extent, 0.001)
	model.scale *= factor
	model.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
	current_world = "original_preview"
	flying = false
	fly_button.hide()
	tint_materials.clear()
	selected = null
	tower_button.hide()
	world_environment.background_mode = Environment.BG_SKY
	player.collision_layer = 0
	player.collision_mask = 0
	player.position = Vector3(0, 3.0, bounds.size.z * factor / 2.0 + 5.0)
	player.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	heading.text = "3DNA REBORN / LOFT GLB - ANTEPRIMA"
	menu.hide()

func toggle_flight() -> void:
	if current_world not in ["loft", "colonna"] and not current_world.begins_with("earth80"):
		return
	flying = not flying
	fly_button.text = "ATTERRA" if flying else "VOLO"
	player.velocity = Vector3.ZERO
	flight_touch.clear()
	lift_time = 0.85 if flying else 0.0
	if not flying:
		player.velocity.y = -0.5

# Irregular ridge mesh with continuous slopes and per-vertex shading.
func mountain_point(a: float, t: float) -> Vector3:
	var r := lerpf(34.0, 142.0, t)
	var ridge := 30.0 + 13.0 * sin(a * 3.0 + 0.7) + 8.0 * sin(a * 7.0 - 0.5) + 4.0 * cos(a * 13.0)
	if current_world == "colonna": ridge = ridge * 1.48 + 14.0 * pow(absf(sin(a * 5.0 + 0.7)), 7.0)
	var profile := pow(maxf(0.0, sin(t * PI)), 1.18)
	var detail := (sin(a * 19.0 + t * 9.0) + cos(a * 11.0 - t * 21.0)) * 2.0 * profile
	detail += 1.8 * sin(a * 39.0 + t * 36.0) * profile
	detail += 1.4 * cos(a * 64.0 - t * 26.0) * profile
	return Vector3(cos(a) * r, -2.35 + ridge * profile + detail, sin(a) * r)

func mountain_vertex(st: SurfaceTool, p: Vector3) -> void:
	var mix_value := clampf((p.y + 2.0) / 28.0, 0.0, 1.0)
	var low := Color("#80985b")
	var high := Color("#c0b9a7")
	var shade := 0.82 + 0.18 * sin(p.x * 0.18 + p.z * 0.11) + 0.07 * cos(p.z * 0.9 - p.x * 0.5)
	var strata := 0.5 + 0.5 * sin(p.x * 0.17 + p.z * 0.21 + p.y * 0.72)
	var color := low.lerp(high, clampf(mix_value * 1.2 + strata * 0.16, 0.0, 1.0))
	if current_world == "colonna": color = Color("#80945e").lerp(Color("#b4b1a7"), smoothstep(13.0, 42.0, p.y)).lerp(Color("#e7ebef"), smoothstep(42.0, 66.0, p.y + strata * 5.0))
	st.set_color(color * Color(shade, shade, shade))
	st.set_uv(Vector2(p.x, p.z) * 0.24)
	st.add_vertex(p)

func create_mountain_landscape() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(224):
		var a := TAU * float(i) / 224.0
		var b := TAU * float(i + 1) / 224.0
		for j in range(36):
			var t := float(j) / 36.0
			var u := float(j + 1) / 36.0
			var p := mountain_point(a, t)
			var q := mountain_point(b, t)
			var r := mountain_point(a, u)
			var s := mountain_point(b, u)
			for vertex in [p, q, r, r, q, s]:
				mountain_vertex(st, vertex)
	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = surface_texture("meadow")
	if current_world == "colonna":
		mat.albedo_texture = surface_texture("rockface")
		mat.uv1_scale = Vector3(0.7,0.7,0.7)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	terrain.material_override = mat
	world.add_child(terrain)
	terrain.create_trimesh_collision()
	for shape_node in terrain.find_children("*", "CollisionShape3D", true, false):
		if shape_node.shape is ConcavePolygonShape3D: shape_node.shape.backface_collision = true

func classic_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 20
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#18334c") if state == "normal" else Color("#315d7e")
		style.border_color = Color("#7799b5")
		style.set_border_width_all(1)
		style.set_corner_radius_all(7)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		th.set_stylebox(state, "Button", style)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.105, 0.17, 0.97)
	panel_style.border_color = Color("#9cb3c4")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	th.set_stylebox("panel", "PanelContainer", panel_style)
	th.set_color("font_color", "Button", Color("#f1f5f8"))
	return th

func poster_path(id: String) -> String:
	return "user://posters/" + id + ".jpg"

func refresh_poster(id: String) -> void:
	if not poster_sprites.has(id):
		return
	var sprite: Sprite3D = poster_sprites[id]
	if not is_instance_valid(sprite):
		return
	var tex: Texture2D = null
	if FileAccess.file_exists(poster_path(id)):
		var image := Image.load_from_file(poster_path(id))
		if image != null and not image.is_empty():
			tex = ImageTexture.create_from_image(image)
	if tex == null:
		tex = load("res://materials/painting.svg") as Texture2D
	if tex == null:
		return
	sprite.texture = tex
	var bounds: Vector2 = sprite.get_meta("frame_size")
	var fit := minf(bounds.x / float(tex.get_width()), bounds.y / float(tex.get_height()))
	sprite.pixel_size = fit

func show_posters() -> void:
	start_menu("GALLERIA PERSONALE")
	if current_world not in ["loft", "colonna"] and not current_world.begins_with("earth80"):
		add_menu_button(menu_body, "Vai al Loft", choose_world.bind("loft"))
	else:
		for id in poster_sprites:
			add_menu_button(menu_body, "Cornice " + str(id).capitalize(), show_poster.bind(str(id)))
	add_menu_button(menu_body, "Chiudi", menu.hide)

func show_poster(id: String) -> void:
	if not poster_sprites.has(id):
		return
	poster_slot = id
	start_menu("PERSONALIZZA POSTER / " + id.to_upper())
	var preview := TextureRect.new()
	preview.texture = poster_sprites[id].texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(0, 210)
	menu_body.add_child(preview)
	add_menu_button(menu_body, "Scegli fotografia dal tablet", pick_poster)
	add_menu_button(menu_body, "Apri file locale (alternativa)", pick_local_poster)
	add_menu_button(menu_body, "Ripristina quadro originale Reborn", reset_poster.bind(id))
	add_menu_button(menu_body, "Chiudi", menu.hide)

func pick_poster() -> void:
	import_mode = "poster"
	import_dialog.use_native_dialog = true
	var filters := PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp;Immagini;image/png,image/jpeg,image/webp"])
	if OS.get_name() == "Android" and DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var err := DisplayServer.file_dialog_show("Scegli una foto", OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, filters, photo_picker_result)
		if err == OK: return
	import_dialog.filters = filters
	import_dialog.popup_centered_ratio(0.85)

func import_poster(path: String) -> void:
	var image := read_photo(path)
	if image == null or image.is_empty():
		var failure := Label.new()
		failure.text = "Foto non leggibile. Prova un JPG o PNG in Download. Sorgente: " + ("URI Android" if path.begins_with("content://") else "file locale")
		failure.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_body.add_child(failure)
		return
	var longest := maxi(image.get_width(), image.get_height())
	if longest > 1536:
		var ratio := 1536.0 / float(longest)
		image.resize(maxi(1, int(image.get_width() * ratio)), maxi(1, int(image.get_height() * ratio)), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("user://posters")
	if image.save_jpg(poster_path(poster_slot), 0.92) != OK:
		var failure := Label.new()
		failure.text = "Impossibile salvare la foto."
		menu_body.add_child(failure)
		return
	refresh_poster(poster_slot)
	show_poster(poster_slot)

func reset_poster(id: String) -> void:
	if FileAccess.file_exists(poster_path(id)):
		DirAccess.remove_absolute(poster_path(id))
	refresh_poster(id)
	show_poster(id)

func decorate_lighting() -> void:
	for p in [Vector3(-3.6, 5.4, -7.0), Vector3(3.6, 5.4, -7.0), Vector3(-4.2, 5.4, 3.0), Vector3(4.2, 5.4, 3.0)]:
		var light := OmniLight3D.new()
		light.position = p
		light.light_color = Color("#ffe4b9")
		light.light_energy = 1.0
		light.omni_range = 6.5
		light.omni_attenuation = 1.4
		world.add_child(light)
		room_lights.append(light)

func show_atmosphere() -> void:
	start_menu("ATMOSFERA E CIELO")
	for pair in [["Giorno", "day"], ["Tramonto", "dusk"], ["Notte stellata", "night"], ["Aurora viola", "violet"], ["Alba", "dawn"]]:
		add_menu_button(menu_body, pair[0], set_atmosphere.bind(pair[1]))
	add_menu_button(menu_body, "Chiudi", menu.hide)

func set_atmosphere(mode: String) -> void:
	var section := climate_section()
	prefs.set_value(section, "atmosphere", mode)
	time_mode = mode
	auto_day = false
	prefs.set_value(section, "auto_day", false)
	prefs.save("user://reborn.cfg")
	if current_world in ["loft", "colonna", "earth80"]: apply_climate(true)
	menu.hide()

func apply_atmosphere(mode: String) -> void:
	var sky := world_environment.sky.sky_material as ProceduralSkyMaterial
	if is_instance_valid(star_field):
		star_field.visible = mode in ["night", "violet"]
	match mode:
		"violet":
			sky.sky_top_color = Color("#33135e")
			sky.sky_horizon_color = Color("#a859bf")
			sun_light.light_color = Color("#cab6ff")
			sun_light.light_energy = 0.25
			world_environment.ambient_light_energy = 0.45
		"dawn":
			sky.sky_top_color = Color("#7299ba")
			sky.sky_horizon_color = Color("#edb49e")
			sun_light.light_color = Color("#ffcfaa")
			sun_light.light_energy = 0.56
			world_environment.ambient_light_energy = 0.55
		"night":
			sky.sky_top_color = Color("#071329")
			sky.sky_horizon_color = Color("#283c58")
			sun_light.light_color = Color("#a5bdff")
			sun_light.light_energy = 0.18
			world_environment.ambient_light_energy = 0.38
		"dusk":
			sky.sky_top_color = Color("#536793")
			sky.sky_horizon_color = Color("#f1ab80")
			sun_light.light_color = Color("#ffc18c")
			sun_light.light_energy = 0.48
			world_environment.ambient_light_energy = 0.55
		_:
			sky.sky_top_color = Color("#6289b5")
			sky.sky_horizon_color = Color("#e0e0d1")
			sun_light.light_color = Color("#fff1da")
			sun_light.light_energy = 0.72
			world_environment.ambient_light_energy = 0.62
	var dark := mode in ["night", "violet"]
	world_environment.ambient_light_color = Color("#7590b5") if dark else Color("#fff0d6")
	world_environment.ambient_light_energy = 0.13 if dark else (0.50 if mode in ["dawn", "dusk"] else 0.52)
	sun_light.light_energy = 0.07 if dark else (0.65 if mode in ["dawn", "dusk"] else 0.85)
	sun_light.rotation_degrees = Vector3(-18, -55, 0) if mode in ["dawn", "dusk"] else Vector3(-55, -25, 0)
	for light in room_lights:
		if is_instance_valid(light):
			light.light_energy = 0.8 if dark else 0.13
	for light in exterior_lights:
		if is_instance_valid(light): light.light_energy = 1.0 if dark else 0.0

func open_or_edit(kind: String, key: String, name_value: String, target: String) -> void:
	if str(prefs.get_value("shortcuts", key, target)).is_empty():
		edit_shortcut(kind, key, name_value, target)
	else:
		open_shortcut(key, target)

func toggle_edit() -> void:
	object_edit = not object_edit
	menu.hide()
	hint.text = "Modalità modifica oggetti" if object_edit else "Modalità esplorazione"

func show_kiosk() -> void:
	start_menu("3DNA / TORRE DI CONTROLLO")
	add_menu_button(menu_body, "Mondi", show_worlds)
	add_menu_button(menu_body, "Cieli e atmosfera", show_atmosphere)
	add_menu_button(menu_body, "Mondo esterno", show_exterior)
	add_menu_button(menu_body, "Meteo e mondo vivo", show_climate)
	add_menu_button(menu_body, "Qualità grafica", show_quality)
	add_menu_button(menu_body, "Elara", show_elara)
	add_menu_button(menu_body, "Browser", show_panel.bind("browser"))
	add_menu_button(menu_body, "Stili appartamento", show_styles)
	add_menu_button(menu_body, "Applicazioni personali", show_panel.bind("quick"))
	add_menu_button(menu_body, "Modifica collegamenti", toggle_edit)
	add_menu_button(menu_body, "Opzioni", show_options)
	add_menu_button(menu_body, "Chiudi", menu.hide)

func show_styles() -> void:
	start_menu("STILI E MATERIALI")
	if current_world.begins_with("earth80"):
		for pair in [["Gotico originale","gothic"],["Pietra antica","stone"],["Grafite industriale","industrial"]]:
			add_menu_button(menu_body, pair[0], set_style.bind(pair[1]))
		add_menu_button(menu_body, "Torna", show_options)
		return
	for pair in [["Classic Brick", "classic"], ["Pietra chiara", "stone"], ["Industrial grafite", "industrial"]]:
		add_menu_button(menu_body, pair[0], set_style.bind(pair[1]))
	add_menu_button(menu_body, "Torna", show_kiosk)

func set_style(style: String) -> void:
	if current_world.begins_with("earth80"):
		prefs.set_value("earth80", "style", style)
		prefs.set_value(current_world, "tint", "")
		prefs.save("user://reborn.cfg")
		apply_tint()
		apply_earth_style(style)
		menu.hide()
		return
	prefs.set_value("loft", "style", style)
	prefs.set_value("loft", "tint", "")
	prefs.save("user://reborn.cfg")
	apply_tint()
	apply_style(style)
	menu.hide()

func apply_style(style: String) -> void:
	for mat in theme_materials:
		if not is_instance_valid(mat):
			continue
		var kind := str(mat.get_meta("theme_texture"))
		mat.albedo_texture = mat.get_meta("original_texture") as Texture2D
		mat.albedo_color = Color.WHITE
		if style == "stone":
			if kind == "brick": mat.albedo_texture = load("res://materials/stone.svg") as Texture2D
			if kind == "wood": mat.albedo_color = Color("#ead6b9")
			if kind == "beam": mat.albedo_color = Color("#d2b69a")
		elif style == "industrial":
			if kind == "brick": mat.albedo_texture = load("res://materials/industrial.svg") as Texture2D
			if kind == "wood": mat.albedo_color = Color("#aeb6bd")
			if kind == "beam": mat.albedo_color = Color("#6f7882")

func read_photo(path: String) -> Image:
	var bytes := PackedByteArray()
	var f := FileAccess.open(path, FileAccess.READ)
	if f != null:
		var length := f.get_length()
		if length > 0 and length <= 52428800:
			bytes = f.get_buffer(length)
		f.close()
	var image := Image.new()
	if not bytes.is_empty():
		if image.load_jpg_from_buffer(bytes) == OK: return image
		if image.load_png_from_buffer(bytes) == OK: return image
		if image.load_webp_from_buffer(bytes) == OK: return image
	if not path.begins_with("content://"):
		return Image.load_from_file(path)
	return null

func create_stars() -> void:
	star_field = Node3D.new()
	world.add_child(star_field)
	var stars := MultiMeshInstance3D.new()
	var mult := MultiMesh.new()
	mult.transform_format = MultiMesh.TRANSFORM_3D
	var star := SphereMesh.new()
	star.radius = 0.14
	star.height = 0.28
	star.radial_segments = 4
	star.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#f3e5ff")
	star.material = mat
	mult.mesh = star
	mult.instance_count = 360
	var rng := RandomNumberGenerator.new()
	rng.seed = 3028
	for i in range(mult.instance_count):
		var a := rng.randf_range(0.0, TAU)
		var e := rng.randf_range(0.08, 1.55)
		var p := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * 100.0
		var size := rng.randf_range(0.45, 1.5)
		mult.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), p))
	stars.multimesh = mult
	star_field.add_child(stars)

func _process(delta: float) -> void:
	scene_clock += delta
	if is_instance_valid(orb):
		orb.position = orb_base + Vector3(0, sin(scene_clock * 1.8) * 0.12, 0)
	if water_material != null:
		water_material.set_shader_parameter("phase", scene_clock)
	if current_world in ["earth80", "earth80_ground", "earth80_upper", "earth80_attic", "earth80_tower"]:
		update_climate(delta)
	elif current_world in ["loft", "colonna"]:
		update_climate(delta)
		update_sanctuary_lights()
		if current_world == "colonna" and is_instance_valid(player): reborn_stream(player.position)

func show_exterior() -> void:
	start_menu("MONDO ESTERNO")
	if current_world.begins_with("earth80"):
		add_menu_button(menu_body, "Giardino / città", choose_world.bind("earth80"))
		if current_world == "earth80":
			add_menu_button(menu_body, "Volo panoramico", visit_point.bind(Vector3(0,25,40),0.0,true))
		add_menu_button(menu_body, "Entra nella villa", choose_world.bind("earth80_ground"))
		add_menu_button(menu_body, "Batcaverna", choose_world.bind("earth80_access"))
		add_menu_button(menu_body, "Tutti i piani", show_earth_levels)
		add_menu_button(menu_body, "Torna", show_options)
		return
	if current_world == "colonna":
		add_menu_button(menu_body, "Giardino", visit_point.bind(Vector3(0,0.12,12), PI, false))
		add_menu_button(menu_body, "Eremo", visit_point.bind(Vector3(162,16.2,-20), 0.0, false))
		add_menu_button(menu_body, "Esplora la nuova valle", visit_point.bind(Vector3(-65,30,65), PI, true))
		add_menu_button(menu_body, "Ponte", visit_point.bind(Vector3(-12,0.25,12), PI/2, false))
		add_menu_button(menu_body, "Terrazza", visit_point.bind(Vector3(-4,3.32,8.5), PI, false))
		add_menu_button(menu_body, "Sorvola le montagne", visit_point.bind(Vector3(0,65,85), PI, true))
		add_menu_button(menu_body, "Rientra nella villa", visit_point.bind(Vector3(0,0.12,5.6), 0.0, false))
		add_menu_button(menu_body, "Torna", show_kiosk)
		return
	add_menu_button(menu_body, "Terrazza panoramica", visit_point.bind(Vector3(3.1, 3.25, 9.3), PI, false))
	add_menu_button(menu_body, "Lato lago", visit_point.bind(Vector3(0, 0.15, 15.0), PI, false))
	add_menu_button(menu_body, "Sorvola le colline", visit_point.bind(Vector3(0, 32, 85), PI, true))
	add_menu_button(menu_body, "Rientra nel Loft", visit_point.bind(Vector3(0, 0.15, 5.6), 0.0, false))
	add_menu_button(menu_body, "Torna", show_kiosk)

func visit_point(point: Vector3, yaw: float, fly: bool) -> void:
	menu.hide()
	player.position = point
	player.rotation.y = yaw
	camera.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	flying = fly
	lift_time = 0.0
	fly_button.text = "ATTERRA" if flying else "VOLO"

func show_elara() -> void:
	start_menu("ELARA / ASSISTENTE")
	var info := Label.new()
	info.text = "Apri ChatGPT e attiva la voce dall'app. L'avvio diretto del vocale non è ancora integrato."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(info)
	add_menu_button(menu_body, "Apri ChatGPT", open_shortcut.bind("elara", "com.openai.chatgpt"))
	add_menu_button(menu_body, "Apri ChatGPT sul web", func(): OS.shell_open("https://chatgpt.com/"))
	add_menu_button(menu_body, "Chiudi", menu.hide)

func create_water() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(365, 365)
	water.mesh = plane
	water.position = Vector3(0, -2.35, 0)
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode cull_disabled; uniform float phase; uniform float roughness_amount=0.36; varying vec2 world_xz; void vertex(){world_xz=VERTEX.xz;} void fragment(){float wave=sin(world_xz.x*1.1+world_xz.y*0.4+phase*0.65)*sin(world_xz.y*1.5-phase*0.45); float ripple=sin(world_xz.x*3.1+world_xz.y*1.8+phase*0.8); ALBEDO=mix(vec3(0.10,0.27,0.34),vec3(0.29,0.48,0.52),0.50+wave*0.18+ripple*0.06); ROUGHNESS=roughness_amount; SPECULAR=0.45;}"
	water_material = ShaderMaterial.new()
	water_material.shader = shader
	water.material_override = water_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(water)

func create_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8328
	var trunks := MultiMeshInstance3D.new()
	var crowns := MultiMeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12
	trunk_mesh.bottom_radius = 0.18
	trunk_mesh.height = 1.6
	trunk_mesh.radial_segments = 6
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("#68543b")
	trunk_mesh.material = bark
	var crown_mesh := create_foliage_mesh()
	var foliage := StandardMaterial3D.new()
	foliage.albedo_color = Color("#426b39")
	foliage.roughness = 1.0
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	crown_mesh.surface_set_material(0, foliage)
	for pair in [[trunks, trunk_mesh, 300], [crowns, crown_mesh, 900]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[1]
		mm.instance_count = pair[2]
		pair[0].multimesh = mm
		world.add_child(pair[0])
		nature_groups.append(pair[0])
	for i in range(300):
		var a := rng.randf_range(0.0, TAU)
		var t := rng.randf_range(0.08, 0.82)
		if current_world == "colonna": t = rng.randf_range(0.045, 0.32)
		var p := mountain_point(a, t)
		var s := rng.randf_range(0.65, 1.55)
		trunks.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), p + Vector3(0, 0.8*s, 0)))
		for j in range(3):
			var k := s * (1.0 - 0.19 * j)
			crowns.multimesh.set_instance_transform(i*3+j, Transform3D(Basis(Vector3.UP, a+j*0.7).scaled(Vector3.ONE*k), p + Vector3(0, (1.9+j*0.8)*s, 0)))
	for p in [Vector3(-11, 1.5, 6), Vector3(11, 1.5, 6), Vector3(-11, 1.5, -12), Vector3(11, 1.5, -12), Vector3(2, 4.8, 9)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color("#ffce88")
		lamp.omni_range = 5.5
		world.add_child(lamp)
		exterior_lights.append(lamp)

func photo_picker_result(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	if ok and not paths.is_empty():
		import_poster.call_deferred(paths[0])

func show_climate() -> void:
	start_menu("MONDO VIVO / METEO")
	var status := Label.new()
	status.text = "Cielo: " + time_mode + " / Meteo: " + weather
	if current_world.begins_with("earth80") and current_world != "earth80": status.text += " (esterno; ambiente interno protetto)"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(status)
	add_menu_button(menu_body, "Ciclo giorno/notte: " + ("AUTO" if auto_day else "MANUALE"), toggle_auto.bind("day"))
	add_menu_button(menu_body, "Meteo casuale: " + ("AUTO" if auto_weather else "MANUALE"), toggle_auto.bind("weather"))
	for item in [["Sereno", "clear"], ["Nuvoloso", "cloudy"], ["Nebbia", "fog"], ["Pioggia", "rain"], ["Temporale", "storm"]]:
		add_menu_button(menu_body, item[0], set_weather.bind(item[1]))
	add_menu_button(menu_body, "Ora del giorno / cieli", show_atmosphere)
	add_menu_button(menu_body, "Chiudi", menu.hide)

func toggle_auto(kind: String) -> void:
	if kind == "day":
		auto_day = not auto_day
		day_left = climate_rng.randf_range(120.0, 240.0)
	else:
		auto_weather = not auto_weather
		weather_left = climate_rng.randf_range(120.0, 240.0)
	prefs.set_value(climate_section(), "auto_day", auto_day)
	prefs.set_value(climate_section(), "auto_weather", auto_weather)
	prefs.save("user://reborn.cfg")
	show_climate()

func set_weather(value: String) -> void:
	weather = value
	auto_weather = false
	prefs.set_value(climate_section(), "weather", weather)
	prefs.set_value(climate_section(), "auto_weather", false)
	prefs.save("user://reborn.cfg")
	if current_world in ["loft", "colonna", "earth80"]: apply_climate(true)
	menu.hide()

func update_climate(delta: float) -> void:
	var changed := false
	if auto_day:
		day_left -= delta
		if day_left <= 0.0:
			var cycle := ["dawn", "day", "dusk", "night"]
			time_mode = cycle[(cycle.find(time_mode) + 1) % cycle.size()]
			day_left = climate_rng.randf_range(150.0, 300.0)
			changed = true
	if auto_weather:
		weather_left -= delta
		if weather_left <= 0.0:
			var choices := ["clear", "clear", "cloudy", "cloudy", "fog", "rain", "rain", "storm"]
			weather = choices[climate_rng.randi_range(0, choices.size()-1)]
			weather_left = climate_rng.randf_range(180.0, 360.0)
			changed = true
	if changed: apply_climate(true)
	if is_instance_valid(rain):
		var inside := (absf(player.position.x) < 8.0 and player.position.z > -11.5 and player.position.z < 7.5 and player.position.y < 6.6) or (absf(player.position.x-162.0) < 5.0 and absf(player.position.z+32.0) < 7.0 and player.position.y < 13.0) or (player.position.x > 145.0 and player.position.y < 5.9)
		if current_world == "colonna":
			inside = (absf(player.position.x) < 8.0 and player.position.z > -9.0 and player.position.z < 7.0 and player.position.y < 6.4) or (player.position.x > 145.0 and player.position.y < 16.0) or (absf(player.position.x-162.0)<6.0 and absf(player.position.z+32.0)<6.5 and player.position.y < 30.0)
		if current_world == "earth80":
			inside = absf(player.position.x) < 14.0 and absf(player.position.z) < 12.0 and player.position.y < 6.0
		rain.position = player.position + Vector3(0, 7.0, 0)
		rain.emitting = not inside and weather in ["rain", "storm"]

func apply_climate(animated: bool) -> void:
	if climate_tween != null and climate_tween.is_valid(): climate_tween.kill()
	var sky := world_environment.sky.sky_material as ProceduralSkyMaterial
	var start_top := sky.sky_top_color
	var start_horizon := sky.sky_horizon_color
	var start_ambient := world_environment.ambient_light_energy
	var start_sun := sun_light.light_energy
	var start_color := sun_light.light_color
	var start_fog := world_environment.fog_density
	apply_atmosphere(time_mode)
	var dark := time_mode in ["night", "violet"]
	if is_instance_valid(bat_signal):
		bat_signal.visible = dark or time_mode == "dusk"
	if current_world == "earth80":
		world_environment.ambient_light_energy = 0.40 if dark else 0.65
		sun_light.light_energy = 0.32 if dark else 0.85
		for light in room_lights:
			if is_instance_valid(light): light.light_energy = float(light.get_meta("earth_base_energy", 1.5)) * (1.0 if dark else 0.6)
		for light in exterior_lights:
			if is_instance_valid(light): light.light_energy = float(light.get_meta("earth_base_energy", 1.5)) if dark else 0.05
	var density := 0.0008 if current_world == "colonna" else 0.0025
	var cloud := 0.0
	match weather:
		"cloudy":
			density = 0.006
			cloud = 0.48
		"fog":
			density = 0.026
			cloud = 0.35
		"rain":
			density = 0.011
			cloud = 0.72
		"storm":
			density = 0.017
			cloud = 0.9
	var grey := Color("#212e44") if dark else Color("#a7b2b8")
	sky.sky_top_color = sky.sky_top_color.lerp(grey, cloud)
	sky.sky_horizon_color = sky.sky_horizon_color.lerp(grey, cloud)
	sun_light.light_energy *= 1.0 - cloud * 0.68
	world_environment.ambient_light_energy *= 1.0 - cloud * 0.3
	world_environment.fog_enabled = true
	world_environment.fog_light_color = sky.sky_horizon_color
	if current_world == "colonna": density *= 0.65
	world_environment.fog_density = density
	if is_instance_valid(star_field):
		star_field.visible = dark and weather in ["clear", "fog"]
	if water_material != null:
		water_material.set_shader_parameter("roughness_amount", 0.35 + cloud * 0.4)
	if not animated: return
	var target_top := sky.sky_top_color
	var target_horizon := sky.sky_horizon_color
	var target_ambient := world_environment.ambient_light_energy
	var target_sun := sun_light.light_energy
	var target_color := sun_light.light_color
	sky.sky_top_color = start_top
	sky.sky_horizon_color = start_horizon
	world_environment.ambient_light_energy = start_ambient
	sun_light.light_energy = start_sun
	sun_light.light_color = start_color
	world_environment.fog_density = start_fog
	climate_tween = create_tween().set_parallel(true)
	climate_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	climate_tween.tween_property(sky, "sky_top_color", target_top, 8.0)
	climate_tween.tween_property(sky, "sky_horizon_color", target_horizon, 8.0)
	climate_tween.tween_property(world_environment, "ambient_light_energy", target_ambient, 8.0)
	climate_tween.tween_property(sun_light, "light_energy", target_sun, 8.0)
	climate_tween.tween_property(sun_light, "light_color", target_color, 8.0)
	climate_tween.tween_property(world_environment, "fog_density", density, 8.0)

func create_rain() -> void:
	rain = CPUParticles3D.new()
	rain.emitting = false
	rain.amount = 180
	rain.lifetime = 1.0
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(7, 0.5, 7)
	rain.direction = Vector3(0.10, -1.0, 0)
	rain.spread = 4.0
	rain.gravity = Vector3(0, -6.0, 0)
	rain.initial_velocity_min = 12.0
	rain.initial_velocity_max = 16.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.018, 0.36, 0.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#a4b9cc")
	drop.material = mat
	rain.mesh = drop
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(rain)

func show_quality() -> void:
	start_menu("QUALITÀ GRAFICA / " + graphics_quality.to_upper())
	for item in [["Leggero", "light"], ["Bilanciato", "balanced"], ["Alto", "high"]]:
		add_menu_button(menu_body, item[0], select_quality.bind(item[1]))
	add_menu_button(menu_body, "Chiudi", menu.hide)

func select_quality(mode: String) -> void:
	prefs.set_value(climate_section(), "quality", mode)
	prefs.save("user://reborn.cfg")
	apply_quality(mode)
	menu.hide()

func apply_quality(mode: String) -> void:
	graphics_quality = mode
	var count := 300 if mode == "high" else (110 if mode == "light" else 210)
	for i in range(nature_groups.size()):
		if is_instance_valid(nature_groups[i]):
			nature_groups[i].multimesh.visible_instance_count = count if i == 0 else count * 3
	sun_light.shadow_enabled = mode != "light"
	sun_light.directional_shadow_max_distance = 85.0 if mode == "high" else 48.0
	if is_instance_valid(rain): rain.amount = 90 if mode == "light" else (320 if mode == "high" else 180)
	if current_world.begins_with("earth80"):
		var shadow_count := 0
		for light in room_lights:
			if is_instance_valid(light):
				light.shadow_enabled = mode == "high" and shadow_count < 2
				shadow_count += 1

func create_foliage_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var b := TAU * float(i+1) / 12.0
		var r := 1.12 + 0.17 * sin(a * 5.0)
		var s := 1.12 + 0.17 * sin(b * 5.0)
		var p := Vector3(cos(a)*r, -0.75 + 0.13*sin(a*7.0), sin(a)*r)
		var q := Vector3(cos(b)*s, -0.75 + 0.13*sin(b*7.0), sin(b)*s)
		var m := Vector3(cos(a)*r*0.57, 0.25, sin(a)*r*0.57)
		var n := Vector3(cos(b)*s*0.57, 0.25, sin(b)*s*0.57)
		for point in [Vector3(0,-1.2,0), q,p,p,q,m,m,q,n,m,n,Vector3(0,1.3,0)]:
			st.add_vertex(point)
	st.generate_normals()
	return st.commit()

func hinterland_height(x: float, z: float) -> float:
	var d := Vector2((x-161.0)/27.0, (z+32.0)/24.0).length()
	var h := 8.0 * maxf(0.0, 1.0-d)
	if absf(x-162.0) < 10.5 and absf(z+32.0) < 10.5:
		return 6.0
	var blend := clampf((maxf(absf(x-162.0),absf(z+32.0))-10.5)/7.0,0.0,1.0)
	return lerpf(6.0, -1.8+h, blend)

func create_hinterland() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(30):
		for iz in range(28):
			var x := 130.0 + ix * 2.0
			var z := -60.0 + iz * 2.0
			# Leave an actual hole for the stairwell through the terrain.
			if x >= 164.0 and x < 166.0 and z >= -44.0 and z < -30.0:
				continue
			var p := Vector3(x,hinterland_height(x,z),z)
			var q := Vector3(x+2,hinterland_height(x+2,z),z)
			var r := Vector3(x,hinterland_height(x,z+2),z+2)
			var s := Vector3(x+2,hinterland_height(x+2,z+2),z+2)
			for vertex in [p,q,r,r,q,s]:
				mountain_vertex(st,vertex)
	st.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = load("res://materials/meadow.svg") as Texture2D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	land.material_override = mat
	world.add_child(land)
	land.create_trimesh_collision()
	for shape_node in land.find_children("*", "CollisionShape3D", true, false):
		if shape_node.shape is ConcavePolygonShape3D: shape_node.shape.backface_collision = true

func create_rockscape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11029
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = surface_texture("rockface")
	mat.albedo_color = Color("#d0c9b3")
	mat.roughness = 1.0
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.7
	rock_mesh.material = mat
	var group := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rock_mesh
	mm.instance_count = 180
	for i in range(180):
		var a := rng.randf_range(0.0, TAU)
		var t := rng.randf_range(0.12, 0.78)
		var p := mountain_point(a,t)
		var size := Vector3(rng.randf_range(0.6,3.8), rng.randf_range(0.5,2.4), rng.randf_range(0.8,3.5))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP,a).scaled(size),p))
	group.multimesh = mm
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(group)

func open_installed_apps(kind: String, key: String, name_value: String, target: String) -> void:
	start_menu("SCEGLI APPLICAZIONE")
	add_menu_button(menu_body, "Inserisci nome o indirizzo manualmente", edit_shortcut.bind(kind,key,name_value,target))
	if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper"):
		var runtime = Engine.get_singleton("AndroidRuntime")
		var activity = runtime.getActivity()
		var wrapper = Engine.get_singleton("JavaClassWrapper")
		var manager = activity.getPackageManager()
		var intent = wrapper.wrap("android.content.Intent").Intent()
		intent.setAction("android.intent.action.MAIN")
		intent.addCategory("android.intent.category.LAUNCHER")
		var entries = manager.queryIntentActivities(intent, 0)
		if entries != null:
			for i in range(mini(int(entries.size()), 250)):
				var entry = entries.get(i)
				if entry == null: continue
				var info = entry.activityInfo
				if info == null: continue
				var package_name := str(info.packageName)
				var app_name := str(entry.loadLabel(manager))
				add_menu_button(menu_body, app_name, assign_installed_app.bind(kind,key,app_name,package_name))
	add_menu_button(menu_body, "Torna", show_panel.bind(kind))

func assign_installed_app(kind: String, key: String, app_name: String, package_name: String) -> void:
	prefs.set_value("shortcut_names",key,app_name)
	prefs.set_value("shortcuts",key,package_name)
	prefs.save("user://reborn.cfg")
	if shortcut_labels.has(key) and is_instance_valid(shortcut_labels[key]):
		shortcut_labels[key].text = app_name
	show_panel(kind)

func pick_local_poster() -> void:
	import_mode = "poster"
	import_dialog.use_native_dialog = false
	import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	import_dialog.filters = PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp;Immagini"])
	import_dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	import_dialog.popup_centered_ratio(0.85)

func create_sanctuary_lights() -> void:
	for p in [Vector3(158.9,8.0,-29.3),Vector3(159.0,8.1,-36.6),Vector3(162.6,8.2,-34.5),Vector3(165,4.1,-35.0),Vector3(165,1.4,-40.0),Vector3(165,0.5,-48),Vector3(154.5,0.5,-60),Vector3(173.5,0.5,-59),Vector3(153,0.5,-50.5),Vector3(174,0.5,-49.5),Vector3(151,0.5,-40.5),Vector3(175,0.5,-40.5),Vector3(160,0.5,-41.0)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color("#ffc18c")
		lamp.light_energy = 1.25
		lamp.omni_range = 6.5
		lamp.omni_attenuation = 1.1
		world.add_child(lamp)
		sanctuary_lights.append(lamp)

func update_sanctuary_lights() -> void:
	var near := player.position.x > 139.0
	for lamp in sanctuary_lights:
		if is_instance_valid(lamp):
			lamp.visible = near and lamp.global_position.distance_squared_to(player.global_position) < 150.0

func surface_texture(key: String) -> Texture2D:
	var photo := "res://materials/photo/" + key + ".jpg"
	if ResourceLoader.exists(photo):
		return load(photo) as Texture2D
	var fallback := "res://materials/" + key + ".svg"
	if ResourceLoader.exists(fallback):
		return load(fallback) as Texture2D
	return null

func create_colonna_hill() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(32):
		for iz in range(36):
			var x := 130.0 + ix * 2.0
			var z := -68.0 + iz * 2.0
			# Foundation opening avoids terrain inside the house and stair shaft.
			if x >= 156.0 and x < 168.0 and z >= -38.0 and z < -26.0:
				continue
			var p := Vector3(x,colonna_hill_height(x,z),z)
			var q := Vector3(x+2,colonna_hill_height(x+2,z),z)
			var r := Vector3(x,colonna_hill_height(x,z+2),z+2)
			var s := Vector3(x+2,colonna_hill_height(x+2,z+2),z+2)
			for vertex in [p,q,r,r,q,s]:
				st.set_color(Color("#a5ae83"))
				st.set_uv(Vector2(vertex.x,vertex.z)*0.20)
				st.add_vertex(vertex)
	st.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = surface_texture("meadow")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	land.material_override = mat
	world.add_child(land)
	land.create_trimesh_collision()
	for shape_node in land.find_children("*","CollisionShape3D",true,false):
		if shape_node.shape is ConcavePolygonShape3D: shape_node.shape.backface_collision = true

func colonna_hill_height(x: float,z: float) -> float:
	var d := maxf(absf(x-162.0)/31.0,absf(z+32.0)/36.0)
	return lerpf(16.0,-0.15,smoothstep(0.66,1.0,d))

func create_garden_water() -> void:
	if water_material == null: return
	var river := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(52):
		var z := -26.0 + i
		var zz := z+1.0
		var x := -16.0 + 1.2*sin(z*0.15)
		var xx := -16.0 + 1.2*sin(zz*0.15)
		for p in [Vector3(x-2,-0.75,z),Vector3(x+2,-0.75,z),Vector3(xx-2,-0.75,zz),Vector3(xx-2,-0.75,zz),Vector3(x+2,-0.75,z),Vector3(xx+2,-0.75,zz)]:
			st.add_vertex(p)
	st.generate_normals()
	river.mesh = st.commit()
	river.material_override = water_material
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(river)
	var pond := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.5,5.0)
	pond.mesh = plane
	pond.position = Vector3(-16,-0.75,-23)
	pond.material_override = water_material
	world.add_child(pond)

func create_colonna_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1226
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.10
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 3.0
	trunk_mesh.radial_segments = 8
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("#66503a")
	trunk_mesh.material = bark
	var leaves := SphereMesh.new()
	leaves.radius = 1.0
	leaves.height = 2.0
	leaves.radial_segments = 9
	leaves.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#52713a")
	mat.roughness = 1.0
	leaves.material = mat
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = 60
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = leaves
	crowns.instance_count = 180
	for i in range(60):
		var a := rng.randf_range(0.0,TAU)
		var p := Vector3(cos(a)*26.5,0.0,sin(a)*26.5)
		if i >= 24:
			var r := rng.randf_range(10.5,19.5)
			p = Vector3(162.0+cos(a)*r,0.0,-32.0+sin(a)*r)
			p.y = colonna_hill_height(p.x,p.z)
		var size := rng.randf_range(0.75,1.45)
		trunks.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p+Vector3(0,1.5*size,0)))
		for j in range(3):
			var shift := Vector3(cos(a+j*2.1)*0.75,2.7+j*0.65,sin(a+j*2.1)*0.75)*size
			crowns.set_instance_transform(i*3+j,Transform3D(Basis.IDENTITY.scaled(Vector3(1.7,1.25,1.55)*size),p+shift))
	for mm in [trunks,crowns]:
		var group := MultiMeshInstance3D.new()
		group.multimesh = mm
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(group)

func load_library_lab() -> void:
	var model_path := "res://models/library_lab.glb"
	if ResourceLoader.exists(model_path):
		var packed := load(model_path) as PackedScene
		if packed != null:
			world.add_child(packed.instantiate())
	else:
		push_warning("Library model missing; generate it with Blender")
	world_environment.background_color = Color("#19232e")
	world_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.ambient_light_color = Color("#b5c3db")
	world_environment.ambient_light_energy = 0.24
	sun_light.light_energy = 0.0
	for p in [Vector3(-3.0,2.85,-3.15),Vector3(3.0,2.85,-3.15),Vector3(0.65,1.35,-0.65),Vector3(0,3.0,2.2)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color("#ffd2a1")
		lamp.light_energy = 1.65
		lamp.omni_range = 7.0
		lamp.shadow_enabled = true
		world.add_child(lamp)

func capture_library() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image != null and not image.is_empty():
		image.save_png("res://library-godot-preview.png")
	get_tree().quit()

var reborn_chunks: Dictionary = {}
var reborn_noise := FastNoiseLite.new()
var reborn_chunk_center := Vector2i(99999,99999)
var reborn_prop_cache: Dictionary = {}
var pending_long_press := false
const REBORN_CHUNK = 100.0
const REBORN_LIMIT = 1000.0

func reborn_height(x: float, z: float) -> float:
	var dist := Vector2(x,z).length()
	var base := reborn_noise.get_noise_2d(x,z)
	var ridge := absf(reborn_noise.get_noise_2d(x+133.0,z-217.0))
	var mountains := maxf(0.0,base+0.22)*83.0 + ridge*ridge*70.0
	var near := smoothstep(40.0,200.0,dist)
	var hill_clear := smoothstep(34.0,90.0,Vector2(x-162.0,z+38.0).length())
	return lerpf(-0.15, mountains-1.0,near*hill_clear)

func reborn_landscape() -> void:
	reborn_chunks.clear()
	reborn_chunk_center = Vector2i(99999,99999)
	reborn_noise.seed = 142026
	reborn_noise.frequency = 0.008
	reborn_noise.fractal_octaves = 5
	camera.far = 650.0
	reborn_stream(Vector3.ZERO)

func reborn_stream(at: Vector3) -> void:
	var center := Vector2i(floori(at.x/REBORN_CHUNK),floori(at.z/REBORN_CHUNK))
	if center == reborn_chunk_center: return
	reborn_chunk_center = center
	for key in reborn_chunks.keys():
		var k: Vector2i = key
		if absi(k.x-center.x)>2 or absi(k.y-center.y)>2:
			if is_instance_valid(reborn_chunks[key]): reborn_chunks[key].queue_free()
			reborn_chunks.erase(key)
	for i in range(-2,3):
		for j in range(-2,3):
			var k := center+Vector2i(i,j)
			if k.x < -10 or k.x >= 10 or k.y < -10 or k.y >= 10 or reborn_chunks.has(k): continue
			reborn_chunks[k] = reborn_make_chunk(k)

func reborn_make_chunk(k: Vector2i) -> Node3D:
	var root := Node3D.new()
	world.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(25):
		for j in range(25):
			var x := float(k.x)*REBORN_CHUNK+i*4.0
			var z := float(k.y)*REBORN_CHUNK+j*4.0
			if x+4.0 > -29.0 and x < 29.0 and z+4.0 > -26.0 and z < 26.0: continue
			if x+4.0 > 130.0 and x < 194.0 and z+4.0 > -68.0 and z < 4.0: continue
			var a := Vector3(x,reborn_height(x,z),z)
			var b := Vector3(x+4,reborn_height(x+4,z),z)
			var c := Vector3(x,reborn_height(x,z+4),z+4)
			var d := Vector3(x+4,reborn_height(x+4,z+4),z+4)
			for p in [a,b,c,b,d,c]:
				st.set_uv(Vector2(p.x,p.z)*0.22)
				var high := smoothstep(35.0,69.0,p.y)
				st.set_color(Color("#80966b").lerp(Color("#e1e4e6"),high))
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = surface_texture("meadow")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	terrain.material_override = mat
	root.add_child(terrain)
	terrain.create_trimesh_collision()
	for sn in terrain.find_children("*","CollisionShape3D",true,false):
		if sn.shape is ConcavePolygonShape3D: sn.shape.backface_collision = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 142026 + k.x*721 + k.y*5731
	var tree_path := "res://models/prop_tree.glb"
	if ResourceLoader.exists(tree_path):
		var tree_scene := load(tree_path) as PackedScene
		if tree_scene != null:
			for n in range(13):
				var x := float(k.x)*REBORN_CHUNK+rng.randf_range(3,97)
				var z := float(k.y)*REBORN_CHUNK+rng.randf_range(3,97)
				if Vector2(x,z).length()<38.0 or Vector2(x-162,z+38).length()<44.0: continue
				var tree := tree_scene.instantiate() as Node3D
				root.add_child(tree)
				tree.position = Vector3(x,reborn_height(x,z),z)
				tree.scale = Vector3.ONE*rng.randf_range(4.0,8.0)
				tree.rotation.y = rng.randf_range(0,TAU)
	return root

func reborn_places() -> void:
	# Hand-built exploration prototypes; coordinates are fixed for future expansion.
	for entry in [[-125.0,80.0,"Chiesa in rovina"],[95.0,150.0,"Circolo rituale"],[-160.0,-105.0,"Torre dimenticata"],[255.0,100.0,"Grotta"]]:
		var x := float(entry[0])
		var z := float(entry[1])
		var y := reborn_height(x,z)
		var label := str(entry[2])
		var base := {"position":[x,y-0.1,z],"size":[8,0.3,8],"texture":"lab_stone","color":"#b9b5a8"}
		make_box(base)
		if label == "Circolo rituale":
			for i in range(10):
				var a := TAU*i/10.0
				make_box({"position":[x+cos(a)*3.2,y+0.9,z+sin(a)*3.2],"size":[0.7,1.8,0.7],"texture":"lab_stone","color":"#c6c1b5","rotation":[0,rad_to_deg(a),0]})
		else:
			var h := 7.0 if label == "Torre dimenticata" else 3.2
			for dx in [-3.6,3.6]:
				make_box({"position":[x+dx,y+h/2,z],"size":[0.55,h,7],"texture":"lab_stone","color":"#ded8c8"})
			make_box({"position":[x,y+h/2,z-3.6],"size":[7.2,h,0.55],"texture":"lab_stone","color":"#ded8c8"})
			if label == "Grotta":
				make_box({"position":[x,y+3.3,z],"size":[8,0.8,8],"texture":"lab_stone","color":"#77776f"})
		make_box({"position":[x,y+0.55,z+2],"size":[0.65,1.1,0.65],"texture":"lab_stone","label":label,"action":{"type":"object_link","key":"poi_"+label},"show_label":true})
		var sign := Label3D.new()
		sign.text = label
		sign.position = Vector3(x,y+2.6,z+3.7)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.pixel_size = 0.008
		world.add_child(sign)

func reborn_model(body: StaticBody3D, item: Dictionary, dimensions: Vector3) -> bool:
	var key := str(item.get("model",""))
	var preferred := str(item.get("preferred_model", ""))
	if not preferred.is_empty() and ResourceLoader.exists("res://models/prop_" + preferred + ".glb"):
		key = preferred
	if key == "private_batmobile_1989" and current_world.begins_with("earth80"):
		key = str(prefs.get_value("earth80", "vehicle", "private_batmobile_1989"))
		if not VEHICLE_PREVIEWS.has(key):
			key = "private_batmobile_1989"
		if place_private_asset(body, key, dimensions):
			return true
		key = str(VEHICLE_PREVIEWS[key])
		if key == "preview_muscle_batmobile" and ResourceLoader.exists("res://models/prop_gotham_muscle.glb"):
			key = "gotham_muscle"
	if key.begins_with("private_"):
		if place_private_asset(body, key, dimensions): return true
		key = str(item.get("fallback_model", ""))
		if key.is_empty(): return false
	var path := "res://models/prop_"+key+".glb"
	if not ResourceLoader.exists(path): return false
	if not reborn_prop_cache.has(key): reborn_prop_cache[key] = load(path)
	var packed := reborn_prop_cache[key] as PackedScene
	if packed == null: return false
	var node := packed.instantiate() as Node3D
	if node == null: return false
	body.add_child(node)
	if key in ["gotham_trex", "gotham_clock", "gotham_chair", "gotham_muscle"]:
		var bounds := AABB()
		var found := false
		for child in node.find_children("*", "MeshInstance3D", true, false):
			var part := child as MeshInstance3D
			if part.mesh == null: continue
			var rel := body.global_transform.affine_inverse() * part.global_transform
			var bb: AABB = rel * part.get_aabb()
			bounds = bounds.merge(bb) if found else bb
			found = true
		if found:
			var f := minf(dimensions.x / maxf(bounds.size.x, 0.001), minf(dimensions.y / maxf(bounds.size.y, 0.001), dimensions.z / maxf(bounds.size.z, 0.001)))
			node.scale = Vector3.ONE * f
			var c := bounds.get_center()
			node.position = Vector3(-c.x*f, -dimensions.y/2.0-bounds.position.y*f, -c.z*f)
	else:
		node.scale = dimensions
		node.position.y = -dimensions.y/2.0
	body.set_meta("rendered_model", key)
	return true

func reborn_edit(key: String, default_name: String, default_target: String = "") -> void:
	start_menu("OGGETTO / COLLEGAMENTO")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Nome oggetto"
	name_edit.text = str(prefs.get_value("shortcut_names",key,default_name))
	menu_body.add_child(name_edit)
	var target_edit := LineEdit.new()
	target_edit.placeholder_text = "https://... oppure com.android.chrome"
	target_edit.text = str(prefs.get_value("shortcuts",key,default_target))
	menu_body.add_child(target_edit)
	var explanation := Label.new()
	explanation.text = "Inserisci un link HTTPS (Notion, documenti, siti) o il pacchetto Android. Tocco breve: apri. Tocco lungo: modifica."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(explanation)
	add_menu_button(menu_body,"Salva",func():
		prefs.set_value("shortcut_names",key,name_edit.text.strip_edges())
		prefs.set_value("shortcuts",key,target_edit.text.strip_edges())
		prefs.save("user://reborn.cfg")
		menu.hide()
	)
	add_menu_button(menu_body,"Annulla",menu.hide)

# Private models are imported on the device; never published in an APK or GitHub.
const VEHICLE_PREVIEWS = {
	"private_batmobile_1989": "preview_turbine_coupe",
	"private_batmobile_retro": "preview_retro_roadster",
	"private_batmobile_armored": "preview_armored_coupe",
	"private_batmobile_animated": "preview_animated_batmobile",
	"private_batmobile_2022": "preview_muscle_batmobile"
}

func select_batmobile(key: String) -> void:
	if not VEHICLE_PREVIEWS.has(key):
		return
	prefs.set_value("earth80", "vehicle", key)
	prefs.save("user://reborn.cfg")
	menu.hide()
	refresh_vehicle.call_deferred()

func show_batmobile_selector() -> void:
	start_menu("GARAGE / SCEGLI VEICOLO")
	var note := Label.new()
	note.text = "Scegli una ricostruzione inclusa o sostituiscila con un GLB personale. Il modello resta sul piedistallo."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(note)
	for key in VEHICLE_PREVIEWS:
		var suffix := " (GLB personale)" if FileAccess.file_exists("user://private_assets/" + str(key) + ".glb") else " (ricostruzione inclusa)"
		if str(key) == str(prefs.get_value("earth80", "vehicle", "private_batmobile_1989")):
			suffix += " · ATTUALE"
		add_menu_button(menu_body, str(PRIVATE_ASSETS[key]) + suffix, select_batmobile.bind(str(key)))
	add_menu_button(menu_body, "Importa modelli GLB", show_private_assets)
	add_menu_button(menu_body, "Batmobile 1989 gratuita — itch.io", open_asset_source.bind("https://danielbeltrans2.itch.io/bat-mobile-1989"))
	add_menu_button(menu_body, "Serie animata 1992 — modello gratuito", open_asset_source.bind("https://sketchfab.com/3d-models/1992-btas-batmobile-03aaa027e7404efd909689c428ac7744"))
	add_menu_button(menu_body, "Chiudi", menu.hide)

const PRIVATE_ASSETS = {
	"private_batmobile_1989": "Batmobile 1989",
	"private_batmobile_retro": "Batmobile 1966 · stile TV",
	"private_batmobile_animated": "Batmobile 1992 · serie animata",
	"private_batmobile_2022": "Batmobile 2022 · stile muscle car",
	"private_batmobile_armored": "Batmobile corazzata · stile Tumbler",
	"private_batwing_1989": "Batwing 1989",
	"private_batsuit_1989": "Costume / armatura 1989",
	"private_batsuit_classic": "Costume classico",
	"private_batsuit_1992": "Costume 1992",
	"private_batsuit_animated": "Costume animato",
	"private_batsuit_begins": "Costume Begins",
	"private_batsuit_modern": "Costume moderno",
	"private_batsuit_arkham": "Costume Arkham",
	"private_batsuit_robin": "Costume Robin · Jason Todd",
	"private_red_hood_helmet": "Casco Red Hood · Jason Todd"
}

func show_private_assets() -> void:
	start_menu("ASSET PERSONALI / GLB")
	var note := Label.new()
	note.text = "Importa un GLB scaricato legittimamente. Il file resta in user:// e non viene caricato online. Riapri la Batcaverna dopo l'importazione. " + status_text
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(note)
	for key in PRIVATE_ASSETS:
		var suffix := " (presente)" if FileAccess.file_exists("user://private_assets/" + str(key) + ".glb") else " (non importato)"
		add_menu_button(menu_body, str(PRIVATE_ASSETS[key]) + suffix, pick_original.bind(str(key)))
	add_menu_button(menu_body, "Scarica Batmobile — Sketchfab", open_asset_source.bind("https://sketchfab.com/3d-models/1989-batmobile-b447586dab194f688a99ac3ed8bd41c8"))
	add_menu_button(menu_body, "Scarica Batwing — Sketchfab", open_asset_source.bind("https://sketchfab.com/3d-models/bat-wing-1989-b47259f8904f43c8892f30aa784831cc"))
	add_menu_button(menu_body, "Costume Keaton — Sketchfab", open_asset_source.bind("https://sketchfab.com/models/23336e8c3d3d4ab89e4a27a5836c3601"))
	add_menu_button(menu_body, "Torna ai mondi", show_worlds)

func open_asset_source(url: String) -> void:
	OS.shell_open(url)

func import_private_asset(path: String) -> void:
	if not PRIVATE_ASSETS.has(import_mode):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 12 or f.get_length() > 52428800:
		status_text = "File non leggibile o oltre 50 MB."
		show_private_assets()
		return
	var bytes := f.get_buffer(f.get_length())
	f.close()
	if bytes.decode_u32(0) != 0x46546C67:
		status_text = "Seleziona un GLB autonomo, non un file ZIP o glTF."
		show_private_assets()
		return
	# Require a self-contained GLB: no external buffer or image references.
	var json_size := bytes.decode_u32(12) if bytes.size() >= 20 else 0
	if json_size == 0 or json_size > bytes.size() - 20:
		status_text = "GLB non valido."
		show_private_assets()
		return
	var metadata = JSON.parse_string(bytes.slice(20, 20 + json_size).get_string_from_utf8())
	if not metadata is Dictionary:
		status_text = "GLB non valido."
		show_private_assets()
		return
	for entry in metadata.get("buffers", []) + metadata.get("images", []):
		if entry.has("uri") and not str(entry["uri"]).begins_with("data:"):
			status_text = "Il GLB deve contenere tutte le risorse."
			show_private_assets()
			return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		status_text = "GLB non valido o non supportato."
		show_private_assets()
		return
	DirAccess.make_dir_recursive_absolute("user://private_assets")
	var output := FileAccess.open("user://private_assets/" + import_mode + ".glb", FileAccess.WRITE)
	if output == null:
		status_text = "Salvataggio non riuscito."
	else:
		output.store_buffer(bytes)
		output.close()
		status_text = "Modello salvato localmente. Riapri il mondo."
	show_private_assets()

func place_private_asset(body: StaticBody3D, key: String, dimensions: Vector3) -> bool:
	if not PRIVATE_ASSETS.has(key):
		return false
	var path := "user://private_assets/" + key + ".glb"
	if not FileAccess.file_exists(path):
		return false
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return false
	var node := doc.generate_scene(state) as Node3D
	if node == null:
		return false
	var holder := Node3D.new()
	body.add_child(holder)
	holder.add_child(node)
	var bounds := AABB()
	var found := false
	for child in holder.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if part.mesh == null:
			continue
		var relative := holder.global_transform.affine_inverse() * part.global_transform
		var box: AABB = relative * part.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if not found or bounds.size.length_squared() < 0.000001:
		holder.queue_free()
		return false
	var scale_factor := minf(dimensions.x / maxf(bounds.size.x, 0.001), minf(dimensions.y / maxf(bounds.size.y, 0.001), dimensions.z / maxf(bounds.size.z, 0.001)))
	holder.scale = Vector3.ONE * scale_factor
	var center := bounds.get_center()
	holder.position = Vector3(-center.x * scale_factor, -dimensions.y / 2.0 - bounds.position.y * scale_factor, -center.z * scale_factor)
	return true

func capture_earth80(id: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image != null and not image.is_empty():
		image.save_png("res://" + id + "-godot-preview.png")
	get_tree().quit()

# Shared Earth-80 navigation and climate settings. Scenes are streamed individually.
const EARTH_AREAS = ["earth80","earth80_ground","earth80_upper","earth80_attic","earth80_tower","earth80_access","earth80_cave","earth80_workshop","earth80_garage","earth80_deep","earth80_dock"]

func climate_section() -> String:
	return "earth80" if current_world.begins_with("earth80") else "loft"

func show_earth_levels() -> void:
	start_menu("EARTH-80 / PIANI E ASCENSORE")
	for id in EARTH_AREAS:
		var name_value := str(world_names.get(id, id))
		add_menu_button(menu_body, ("• " if id == current_world else "") + name_value, choose_world.bind(id))
	add_menu_button(menu_body, "Asset personali GLB", show_private_assets)
	add_menu_button(menu_body, "Chiudi", menu.hide)

func nearest_earth_portal() -> StaticBody3D:
	var best: StaticBody3D = null
	var distance := 3.2
	for portal in earth_portals:
		if not is_instance_valid(portal): continue
		var d := player.global_position.distance_to(portal.global_position)
		if d < distance:
			distance = d
			best = portal
	return best

func apply_earth_style(style: String) -> void:
	for mat in theme_materials:
		if not is_instance_valid(mat): continue
		mat.albedo_texture = mat.get_meta("original_texture") as Texture2D
		var original: Color = mat.get_meta("earth_original_color", Color.WHITE)
		match style:
			"stone":
				mat.albedo_color = original.lerp(Color("#b3a493"), 0.45)
			"industrial":
				mat.albedo_color = original.lerp(Color("#677482"), 0.60)
			_:
				mat.albedo_color = original

func earth_water_material(fall: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode cull_disabled; uniform bool falling=false; void fragment(){vec2 p=UV; float t=TIME; float a=sin(p.x*42.0+p.y*19.0-t*2.0); float b=sin(p.x*71.0-p.y*29.0+t*1.6); if(falling){a=sin(p.x*120.0+sin(p.y*25.0-t*7.0)); b=sin(p.y*60.0+t*12.0+p.x*25.0);} float m=clamp(0.5+0.20*a+0.12*b,0.0,1.0); ALBEDO=mix(vec3(0.04,0.13,0.20),vec3(0.39,0.63,0.72),m); ROUGHNESS=0.22; METALLIC=0.16; EMISSION=ALBEDO*(falling?0.25:0.07);}"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("falling", fall)
	earth_water.append(mat)
	return mat

func run_earth80_suite() -> void:
	prefs.set_value("earth80", "vehicle", "private_batmobile_1989")
	# Assert every area loads, has a floor and valid portal targets.
	for id in EARTH_AREAS:
		load_world(id)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if current_world != id or earth_portals.is_empty():
			push_error("EARTH80_TEST_FAILED: missing area/portals " + id)
			get_tree().quit(1)
			return
		for portal in earth_portals:
			var action: Dictionary = portal.get_meta("action")
			if not str(action.get("target", "")) in EARTH_AREAS:
				push_error("EARTH80_TEST_FAILED: invalid portal " + id)
				get_tree().quit(1)
				return
		print("EARTH80_AREA_OK ", id, " portals=", earth_portals.size())
	load_world("earth80")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var entrance := Transform3D(Basis.IDENTITY, Vector3(0,0.10,24.0))
	if player.test_move(entrance, Vector3(0,0,-7.0)):
		push_error("EARTH80_TEST_FAILED: entrance collision")
		get_tree().quit(1)
		return
	print("EARTH80_ENTRANCE_OK")
	var stair_ray := PhysicsRayQueryParameters3D.create(Vector3(0, 3.0, 10.5), Vector3(0, 0.2, 10.5), 1)
	stair_ray.exclude = [player.get_rid()]
	var stair_hit := get_world_3d().direct_space_state.intersect_ray(stair_ray)
	if stair_hit.is_empty() or stair_hit.position.y < 0.6:
		push_error("EARTH80_TEST_FAILED: missing stair collision ramp")
		get_tree().quit(1)
		return
	print("GOTHAM_STAIR_RAMP_OK")
	for mode in ["day","dusk","night","violet","dawn"]:
		time_mode = mode
		for condition in ["clear","cloudy","fog","rain","storm"]:
			weather = condition
			apply_climate(false)
			update_climate(0.0)
			if not is_instance_valid(rain) or not world_environment.fog_enabled:
				push_error("EARTH80_TEST_FAILED: climate")
				get_tree().quit(1)
				return
	print("EARTH80_CLIMATE_OK")
	load_world("earth80_deep")
	await get_tree().physics_frame
	var required := ["gotham_trex", "preview_theropod_trophy"]
	var dinosaur_ok := false
	var vehicle_ok := false
	var suit_count := 0
	for child in world.get_children():
		var model_key := str(child.get_meta("rendered_model", ""))
		if model_key in required: dinosaur_ok = true
		if model_key.begins_with("preview_suit_"): suit_count += 1
		if model_key.begins_with("preview_turbine_coupe"): vehicle_ok = true
	if not dinosaur_ok or not vehicle_ok or suit_count < 8:
		push_error("EARTH80_TEST_FAILED: missing visible model: dinosaur=" + str(dinosaur_ok) + " vehicle=" + str(vehicle_ok) + " suits=" + str(suit_count))
		get_tree().quit(1)
		return
	print("GOTHAM_VISIBLE_MODELS_OK")
	toggle_flight()
	if not flying or not fly_button.visible:
		push_error("EARTH80_TEST_FAILED: cave flight")
		get_tree().quit(1)
		return
	toggle_flight()
	var models_seen: Dictionary = {}
	for vehicle in VEHICLE_PREVIEWS:
		prefs.set_value("earth80", "vehicle", vehicle)
		load_world("earth80_garage")
		await get_tree().physics_frame
		for child in world.get_children():
			var model_key := str(child.get_meta("rendered_model", ""))
			if model_key in VEHICLE_PREVIEWS.values() or model_key == "gotham_muscle":
				models_seen[model_key] = true
	if models_seen.size() != VEHICLE_PREVIEWS.size():
		push_error("EARTH80_TEST_FAILED: vehicle variants " + str(models_seen))
		get_tree().quit(1)
		return
	prefs.set_value("earth80", "vehicle", "private_batmobile_1989")
	print("GOTHAM_FLIGHT_AND_VEHICLES_OK")
	get_tree().quit()

# Stylized sky projection: emissive disc with silhouette and translucent beam.
func create_bat_signal() -> void:
	bat_signal = Node3D.new()
	world.add_child(bat_signal)
	var screen := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(14.0, 9.0)
	screen.mesh = disc
	screen.position = Vector3(25, 42, -48)
	screen.rotation_degrees = Vector3(-18, -12, 0)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
void fragment(){
 vec2 p=(UV-vec2(0.5))*2.0;
 float r=length(p);
 float a=1.0-smoothstep(0.82,1.0,r);
 float x=abs(p.x);
 float top=0.25+0.24*smoothstep(0.15,0.8,x);
 if(x<0.16) top=0.38-0.9*x;
 float bottom=-0.30+0.18*cos(x*19.0);
 float bat=step(x,0.82)*step(bottom,p.y)*step(p.y,top);
 ALBEDO=mix(vec3(0.86,0.84,0.69),vec3(0.035,0.045,0.07),bat);
 ALPHA=a*0.87;
}"""
	var projection := ShaderMaterial.new()
	projection.shader = shader
	screen.material_override = projection
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bat_signal.add_child(screen)
	var origin := Vector3(32, 20, -34)
	var axis := screen.position - origin
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.35
	cone.top_radius = 5.0
	cone.height = axis.length()
	cone.radial_segments = 24
	beam.mesh = cone
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(0.72, 0.78, 0.88, 0.055)
	beam.material_override = haze
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bat_signal.add_child(beam)
	beam.position = origin + axis * 0.5
	beam.quaternion = Quaternion(Vector3.UP, axis.normalized())

func show_batcomputer_menu() -> void:
	start_menu("BATCOMPUTER / GOTHAM LEGACY")
	add_menu_button(menu_body, "Elara", show_elara)
	add_menu_button(menu_body, "Notion", open_shortcut.bind("gotham_notion", "https://www.notion.so/"))
	add_menu_button(menu_body, "Applicazioni personali", show_panel.bind("quick"))
	add_menu_button(menu_body, "Archivio / collegamento", reborn_edit.bind("gotham_archive", "Archivio", ""))
	add_menu_button(menu_body, "Mappa dei livelli", show_earth_levels)
	add_menu_button(menu_body, "Chiudi", menu.hide)

# Continuous irregular limestone cavern. Cross-section varies at each height.
func create_gotham_cavern() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 1989
	noise.frequency = 0.18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	for j in range(13):
		var t := float(j)/12.0
		var row := PackedVector3Array()
		for i in range(97):
			var a := TAU*float(i%96)/96.0
			var radius := 1.0 + 0.075*sin(a*7.0+t*9.0) + 0.035*cos(a*19.0-t*7.0)
			var roof := 1.0 if t < 0.65 else maxf(0.025, cos((t-0.65)/0.35*PI/2.0))
			var x := cos(a)*47.0*radius*roof
			var z := sin(a)*43.0*radius*roof
			var y := -1.0 + t*31.0 + noise.get_noise_3d(x,t*15.0,z)*2.8
			row.append(Vector3(x,y,z))
		rows.append(row)
	for j in range(12):
		for i in range(96):
			for p in [rows[j][i],rows[j+1][i],rows[j][i+1],rows[j][i+1],rows[j+1][i],rows[j+1][i+1]]:
				st.set_uv(Vector2(p.x+p.z,p.y)*0.27)
				st.add_vertex(p)
	st.generate_normals()
	var shell := MeshInstance3D.new()
	shell.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#555e66")
	mat.albedo_texture = surface_texture("lab_stone")
	mat.roughness = 0.94
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*0.36
	shell.material_override = mat
	world.add_child(shell)
	shell.create_trimesh_collision()
	for sn in shell.find_children("*", "CollisionShape3D", true, false):
		if sn.shape is ConcavePolygonShape3D: sn.shape.backface_collision = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1989
	for i in range(42):
		var a := rng.randf_range(0.0,TAU)
		var r := rng.randf_range(13.0,36.0)
		var x := cos(a)*r
		var z := sin(a)*r
		var h := rng.randf_range(2.0,7.5)
		make_box({"position":[x,25.0-h/2.0,z],"size":[rng.randf_range(1.0,3.2),h,2.0],"shape":"cone","rotation":[180,0,0],"texture":"lab_stone","color":"#424a51","solid":false})

func refresh_vehicle() -> void:
	var p := player.position
	var r := player.rotation
	var tilt := camera.rotation
	var flight := flying
	load_world(current_world)
	player.position = p
	player.rotation = r
	camera.rotation = tilt
	flying = flight
	fly_button.text = "ATTERRA" if flying else "VOLO"
