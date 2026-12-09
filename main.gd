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
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 0.75
	add_child(sun)
	create_player()
	create_hud()
	load_world("loft")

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
	up_button.pressed.connect(func(): camera.rotation.x = clampf(camera.rotation.x + 0.22, -1.35, 1.35))
	down_button.pressed.connect(func(): camera.rotation.x = clampf(camera.rotation.x - 0.22, -1.35, 1.35))
	tower_button = view_button(root, "TORRE", -326, -228, -95)
	tower_button.pressed.connect(toggle_tower)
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
	menu_body = VBoxContainer.new()
	margin.add_child(menu_body)
	menu.hide()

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
	world = Node3D.new()
	add_child(world)
	current_world = id
	tower = Node3D.new()
	tower.name = "NavigatorTower"
	world.add_child(tower)
	tower_visible = true
	tower_button.visible = id == "loft"
	world_environment.background_mode = Environment.BG_SKY if id == "loft" else Environment.BG_COLOR
	heading.text = "3DNA REBORN / " + str(data.get("name", id)).to_upper()
	for item in data["boxes"]:
		make_box(item)
	apply_tint()
	player.position = vector3_of(data["spawn"])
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
		sphere.radius = dimensions.x / 2.0
		sphere.height = dimensions.y
		mesh.mesh = sphere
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
	mat.roughness = 0.82
	if item.has("texture"):
		var tex_name := str(item["texture"])
		if not textures.has(tex_name):
			textures[tex_name] = load("res://materials/" + tex_name + ".svg")
		if textures[tex_name] is Texture2D:
			mat.albedo_texture = textures[tex_name]
			if item.get("tile", true):
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				var scale_value := float(item.get("tile_scale", 0.65))
				mat.uv1_scale = Vector3.ONE * scale_value
			else:
				mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
				mat.uv1_offset = Vector3(0, 0, 0)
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
	if item.get("visible", true):
		body.add_child(mesh)
	else:
		mesh.free()
	if item.get("solid", true):
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collision.shape = shape
		body.add_child(collision)
	if item.has("action"):
		body.set_meta("action", item["action"])
		body.set_meta("label", item.get("label", "Oggetto"))
		var label := Label3D.new()
		label.text = str(item.get("label", "Oggetto"))
		if item.has("caption"):
			label.text = str(item["caption"])
		label.position.y = dimensions.y / 2.0 + 0.12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 42
		label.pixel_size = float(item.get("label_size", 0.005))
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
	if current_world != "loft" or not is_instance_valid(tower):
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
	if not is_instance_valid(menu) or menu.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if action_button.get_global_rect().has_point(event.position) or menu_button.get_global_rect().has_point(event.position) or options_button.get_global_rect().has_point(event.position) or up_button.get_global_rect().has_point(event.position) or down_button.get_global_rect().has_point(event.position) or (tower_button.visible and tower_button.get_global_rect().has_point(event.position)):
				return
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.5 and move_finger == -1:
				move_finger = event.index
				move_start = event.position
			elif look_finger == -1:
				look_finger = event.index
		else:
			if event.index == move_finger:
				move_finger = -1
				movement = Vector2.ZERO
			if event.index == look_finger:
				look_finger = -1
	elif event is InputEventScreenDrag:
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
	var axis := movement
	if Input.is_physical_key_pressed(KEY_W): axis.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): axis.y += 1.0
	if Input.is_physical_key_pressed(KEY_A): axis.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): axis.x += 1.0
	axis = axis.limit_length()
	var direction := player.transform.basis * Vector3(axis.x, 0, axis.y)
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if not player.is_on_floor():
		player.velocity.y -= 9.8 * delta
	else:
		player.velocity.y = 0
	player.move_and_slide()
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_transform.basis.z * 5.0)
	query.exclude = [player.get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	selected = null
	if not result.is_empty():
		var hit = result.get("collider")
		if hit is StaticBody3D and hit.has_meta("action"):
			selected = hit
	if is_instance_valid(selected):
		hint.text = str(selected.get_meta("label")) + " / INTERAGISCI"
	else:
		hint.text = "Esplora il mondo e inquadra un oggetto luminoso."

func interact() -> void:
	if not is_instance_valid(selected):
		return
	var action: Dictionary = selected.get_meta("action")
	match action.get("type", ""):
		"world":
			load_world.call_deferred(str(action.get("target", "hub")))
		"menu":
			show_worlds()
		"options":
			show_options()
		"panel":
			show_panel(str(action.get("target", "apps")))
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
	"apps": [["ChatGPT", "com.openai.chatgpt"], ["Notion", "notion.id"], ["Gmail", "com.google.android.gm"], ["Chrome", "com.android.chrome"], ["Maps", "com.google.android.apps.maps"], ["Calendario", "com.google.android.calendar"]],
	"media": [["Spotify", "com.spotify.music"], ["YouTube", "com.google.android.youtube"], ["VLC", "org.videolan.vlc"]],
	"browser": [["Google", "https://www.google.com/"], ["Wikipedia", "https://it.wikipedia.org/"], ["GitHub", "https://github.com/"]]
}

func show_panel(kind: String) -> void:
	start_menu({"apps":"APPLICATIONS", "media":"MEDIA", "browser":"BROWSER"}.get(kind, "PANNELLO"))
	var entries: Array = PANEL_DEFAULTS.get(kind, [])
	for i in range(entries.size()):
		var pair: Array = entries[i]
		var key := kind + "_" + str(i)
		var row := HBoxContainer.new()
		menu_body.add_child(row)
		add_menu_button(row, str(prefs.get_value("shortcut_names", key, pair[0])), open_shortcut.bind(key, str(pair[1])))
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
		show_panel(kind)
	)
	add_menu_button(menu_body, "Annulla", show_panel.bind(kind))

func open_shortcut(key: String, fallback: String) -> void:
	var target := str(prefs.get_value("shortcuts", key, fallback))
	if target.begins_with("https://"):
		if OS.shell_open(target) == OK:
			menu.hide()
		return
	if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper"):
		var runtime = Engine.get_singleton("AndroidRuntime")
		var wrapper = Engine.get_singleton("JavaClassWrapper")
		var intent_class = wrapper.wrap("android.content.Intent")
		var activity = runtime.getActivity()
		var launch_intent = intent_class.new("android.intent.action.MAIN")
		launch_intent.addCategory("android.intent.category.LAUNCHER")
		launch_intent.setPackage(target)
		activity.startActivity(launch_intent)
		if wrapper.get_exception() == null:
			menu.hide()
			return
	var notice := Label.new()
	notice.text = "Impossibile aprire " + target + ". Verifica che l'app sia installata."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_child(notice)
