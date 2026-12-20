extends Node3D

const TOTAL_CRYSTALS := 8
const MOVE_SPEED := 7.0
const JUMP_SPEED := 8.5
const GRAVITY := 22.0

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var hud_label: Label
var collected := 0
var camera_yaw := 0.0
var camera_pitch := -0.28
var look_touch_id := -1
var mouse_looking := false

func _ready() -> void:
	_setup_input()
	_create_environment()
	_create_world()
	_create_player()
	_create_hud()

func _setup_input() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)

func _create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055, 0.12, 0.30)
	sky_material.sky_horizon_color = Color(0.42, 0.67, 0.91)
	sky_material.ground_bottom_color = Color(0.035, 0.045, 0.10)
	sky_material.ground_horizon_color = Color(0.22, 0.32, 0.48)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.68, 0.95)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _create_world() -> void:
	_add_platform(Vector3(0, -0.55, 0), Vector3(18, 1.1, 18), Color(0.12, 0.28, 0.34))
	_add_platform(Vector3(12, -1.2, -10), Vector3(8, 1.0, 8), Color(0.14, 0.34, 0.39))
	_add_platform(Vector3(-12, -0.8, -13), Vector3(8, 1.0, 8), Color(0.16, 0.31, 0.43))
	_add_platform(Vector3(13, -1.0, 11), Vector3(9, 1.0, 8), Color(0.20, 0.30, 0.43))
	_add_platform(Vector3(-13, -1.4, 10), Vector3(8, 1.0, 8), Color(0.16, 0.34, 0.35))

	_add_platform(Vector3(7.0, -0.15, -5.0), Vector3(5.5, 0.55, 2.2), Color(0.22, 0.39, 0.46))
	_add_platform(Vector3(-7.0, 0.0, -6.0), Vector3(2.2, 0.6, 5.0), Color(0.22, 0.39, 0.46))
	_add_platform(Vector3(7.0, -0.1, 6.0), Vector3(5.0, 0.6, 2.2), Color(0.22, 0.39, 0.46))
	_add_platform(Vector3(-7.0, -0.1, 6.0), Vector3(2.2, 0.6, 5.0), Color(0.22, 0.39, 0.46))

	var crystal_positions := [
		Vector3(3.0, 1.0, 2.0), Vector3(-4.0, 1.0, -3.0),
		Vector3(12.0, 0.0, -10.0), Vector3(10.0, 0.0, -12.0),
		Vector3(-12.0, 0.35, -13.0), Vector3(13.0, 0.1, 11.0),
		Vector3(-13.0, -0.3, 10.0), Vector3(0.0, 1.0, -7.0)
	]
	for crystal_position in crystal_positions:
		_add_crystal(crystal_position)

	for i in range(24):
		var cloud := MeshInstance3D.new()
		var cloud_mesh := SphereMesh.new()
		cloud_mesh.radius = randf_range(0.7, 1.8)
		cloud_mesh.height = cloud_mesh.radius * 1.2
		cloud.mesh = cloud_mesh
		var cloud_mat := StandardMaterial3D.new()
		cloud_mat.albedo_color = Color(0.72, 0.84, 0.96, 0.34)
		cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cloud.material_override = cloud_mat
		cloud.position = Vector3(randf_range(-32, 32), randf_range(-1, 7), randf_range(-32, 32))
		cloud.scale = Vector3(1.7, 0.42, 1.0)
		add_child(cloud)

func _add_platform(at: Vector3, dimensions: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_crystal(at: Vector3) -> void:
	var crystal := Area3D.new()
	crystal.position = at
	crystal.set_meta("collected", false)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.84
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.10, 0.92, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.04, 0.62, 1.0)
	material.emission_energy_multiplier = 2.2
	mesh_instance.material_override = material
	crystal.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	collision.shape = sphere
	crystal.add_child(collision)
	crystal.body_entered.connect(func(body: Node3D) -> void:
		if body == player and not bool(crystal.get_meta("collected")):
			crystal.set_meta("collected", true)
			collected += 1
			crystal.queue_free()
			_update_hud()
	)
	add_child(crystal)

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Explorer"
	player.position = Vector3(0, 1.5, 0)
	var capsule := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 1.8
	capsule.shape = capsule_shape
	capsule.position.y = 0.9
	player.add_child(capsule)

	var visual := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.42
	capsule_mesh.height = 1.8
	visual.mesh = capsule_mesh
	visual.position.y = 0.9
	var explorer_material := StandardMaterial3D.new()
	explorer_material.albedo_color = Color(0.12, 0.82, 0.92)
	explorer_material.metallic = 0.12
	explorer_material.roughness = 0.35
	visual.material_override = explorer_material
	player.add_child(visual)
	add_child(player)

	camera_pivot = Node3D.new()
	camera_pivot.position = player.position + Vector3(0, 0.9, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 3.8, 8.0)
	camera.rotation.x = -0.34
	camera.current = true
	camera.fov = 72.0
	camera_pivot.add_child(camera)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var input_vector := Vector2.ZERO
	input_vector.x = float(Input.is_action_pressed("move_right")) - float(Input.is_action_pressed("move_left"))
	input_vector.y = float(Input.is_action_pressed("move_back")) - float(Input.is_action_pressed("move_forward"))
	if input_vector.length() > 1.0:
		input_vector = input_vector.normalized()

	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	direction = direction.rotated(Vector3.UP, camera_yaw)
	if direction.length() > 0.01:
		direction = direction.normalized()
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)

	player.velocity.x = direction.x * MOVE_SPEED
	player.velocity.z = direction.z * MOVE_SPEED
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		player.velocity.y = JUMP_SPEED
	player.move_and_slide()

func _process(delta: float) -> void:
	if camera_pivot and player:
		camera_pivot.global_position = camera_pivot.global_position.lerp(player.global_position + Vector3(0, 0.9, 0), min(delta * 12.0, 1.0))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			look_touch_id = event.index
		elif not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		_rotate_camera(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		mouse_looking = event.pressed
	elif event is InputEventMouseMotion and mouse_looking:
		_rotate_camera(event.relative)

func _rotate_camera(relative: Vector2) -> void:
	camera_yaw -= relative.x * 0.004
	camera_pitch = clamp(camera_pitch - relative.y * 0.003, -0.72, -0.12)
	camera_pivot.rotation.y = camera_yaw
	camera.rotation.x = camera_pitch

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	hud_label = Label.new()
	hud_label.text = "SKYBOUND   •   CRYSTALS  0 / %d" % TOTAL_CRYSTALS
	hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_label.add_theme_font_size_override("font_size", 26)
	hud_label.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0))
	hud_label.position = Vector2(0, 22)
	hud_label.size = Vector2(1280, 48)
	root.add_child(hud_label)

	_add_hold_button(root, "◀", Vector2(34, 570), "move_left")
	_add_hold_button(root, "▶", Vector2(174, 570), "move_right")
	_add_hold_button(root, "▲", Vector2(104, 500), "move_forward")
	_add_hold_button(root, "▼", Vector2(104, 640), "move_back")
	var jump_button := Button.new()
	jump_button.text = "JUMP"
	jump_button.position = Vector2(1090, 555)
	jump_button.size = Vector2(150, 112)
	jump_button.add_theme_font_size_override("font_size", 24)
	jump_button.add_theme_color_override("font_color", Color.WHITE)
	jump_button.add_theme_stylebox_override("normal", _button_style(Color(0.12, 0.48, 0.72, 0.92)))
	jump_button.add_theme_stylebox_override("pressed", _button_style(Color(0.08, 0.68, 0.82, 1.0)))
	jump_button.button_down.connect(func() -> void: Input.action_press("jump"))
	jump_button.button_up.connect(func() -> void: Input.action_release("jump"))
	root.add_child(jump_button)

	var hint := Label.new()
	hint.text = "DRAG RIGHT SIDE TO LOOK AROUND"
	hint.position = Vector2(0, 676)
	hint.size = Vector2(1280, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.72, 0.85, 0.96, 0.82))
	root.add_child(hint)

func _add_hold_button(parent: Control, text_value: String, at: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = text_value
	button.position = at
	button.size = Vector2(68, 68)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.08, 0.19, 0.32, 0.78)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.08, 0.52, 0.68, 0.96)))
	button.button_down.connect(func() -> void: Input.action_press(action))
	button.button_up.connect(func() -> void: Input.action_release(action))
	parent.add_child(button)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.35, 0.82, 1.0, 0.65)
	return style

func _update_hud() -> void:
	if collected >= TOTAL_CRYSTALS:
		hud_label.text = "ISLES RESTORED  •  ALL CRYSTALS FOUND!"
	else:
		hud_label.text = "SKYBOUND   •   CRYSTALS  %d / %d" % [collected, TOTAL_CRYSTALS]
