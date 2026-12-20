extends Node3D

# SKYBOUND: Lost Isles — mobile-first landscape rebuild.
const TOTAL_CRYSTALS := 8
const MOVE_SPEED := 8.0
const JUMP_SPEED := 9.0
const GRAVITY := 24.0
const JOYSTICK_RADIUS := 66.0

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var hud_label: Label
var progress_label: Label
var joystick_base: Control
var joystick_knob: Control
var jump_button: Button
var joystick_vector := Vector2.ZERO
var joystick_touch_id := -1
var look_touch_id := -1
var look_last_position := Vector2.ZERO
var collected := 0
var camera_yaw := 0.0
var camera_pitch := -0.22
var jump_requested := false
var crystals: Array[Node3D] = []
var crystal_start_positions: Array[Vector3] = []
var elapsed := 0.0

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
    _add_key("move_forward", KEY_W)
    _add_key("move_forward", KEY_UP)
    _add_key("move_back", KEY_S)
    _add_key("move_back", KEY_DOWN)
    _add_key("move_left", KEY_A)
    _add_key("move_left", KEY_LEFT)
    _add_key("move_right", KEY_D)
    _add_key("move_right", KEY_RIGHT)
    _add_key("jump", KEY_SPACE)

func _add_key(action: String, keycode: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    if not InputMap.action_has_event(action, event):
        InputMap.action_add_event(action, event)

func _create_environment() -> void:
    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.025, 0.075, 0.19)
    sky_material.sky_horizon_color = Color(0.38, 0.70, 0.96)
    sky_material.sky_curve = 0.18
    sky.sky_material = sky_material
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.70, 0.92)
    environment.ambient_light_energy = 0.72
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.52, 0.72, 0.91)
    environment.fog_density = 0.006
    world_env.environment = environment
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 55.0
    add_child(sun)

func _create_world() -> void:
    # Main island: layered rock underside, lush top and a clear play area.
    _make_island(Vector3.ZERO, 12.5, 2.4, Color("#43a66f"), true)
    _make_island(Vector3(23, -2.0, -15), 6.0, 2.0, Color("#4baf7b"), false)
    _make_island(Vector3(-23, -1.6, -17), 6.3, 2.2, Color("#59b77b"), false)
    _make_island(Vector3(24, -2.4, 17), 6.5, 2.1, Color("#4cae78"), false)
    _make_island(Vector3(-23, -2.0, 18), 6.0, 2.0, Color("#58b47b"), false)

    _make_bridge(Vector3(16.0, -0.10, -9.0), Vector3(9.0, 0.65, 2.5), -0.58)
    _make_bridge(Vector3(-15.8, 0.0, -10.0), Vector3(9.5, 0.65, 2.4), 0.48)
    _make_bridge(Vector3(16.8, -0.15, 10.0), Vector3(9.0, 0.65, 2.4), 0.50)
    _make_bridge(Vector3(-16.5, -0.10, 11.0), Vector3(9.0, 0.65, 2.4), -0.52)

    # Natural details around the island edges, leaving the center readable.
    for i in range(18):
        var angle := TAU * float(i) / 18.0
        var radius := randf_range(8.1, 10.8)
        var at := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
        if i % 3 == 0:
            _make_tree(at, randf_range(0.85, 1.2))
        elif i % 3 == 1:
            _make_rock(at, randf_range(0.55, 1.0))
        else:
            _make_bush(at, randf_range(0.65, 1.0))

    # Distant floating rock silhouettes add scale and depth.
    for i in range(13):
        var angle := TAU * float(i) / 13.0
        var distance := randf_range(34.0, 49.0)
        var distant := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = randf_range(2.2, 4.0)
        mesh.height = mesh.radius * 1.4
        distant.mesh = mesh
        distant.position = Vector3(cos(angle) * distance, randf_range(-8.0, 1.0), sin(angle) * distance)
        distant.scale = Vector3(1.0, 0.55, 1.0)
        distant.material_override = _material(Color("#425a83"), 0.95)
        add_child(distant)

    var crystal_positions := [
        Vector3(4.0, 1.35, 2.0), Vector3(-5.0, 1.35, -3.0),
        Vector3(23.0, 0.7, -15.0), Vector3(25.0, 0.7, -17.0),
        Vector3(-23.0, 0.9, -17.0), Vector3(24.0, 0.6, 17.0),
        Vector3(-23.0, 0.7, 18.0), Vector3(0.0, 1.35, -7.0)
    ]
    for pos in crystal_positions:
        _add_crystal(pos)

func _make_island(at: Vector3, radius: float, depth: float, grass_color: Color, main_island: bool) -> void:
    var rock := MeshInstance3D.new()
    var rock_mesh := CylinderMesh.new()
    rock_mesh.top_radius = radius * 0.92
    rock_mesh.bottom_radius = radius * 0.56
    rock_mesh.height = depth
    rock.mesh = rock_mesh
    rock.position = at + Vector3(0, -depth * 0.5, 0)
    rock.material_override = _material(Color("#596985"), 0.94)
    add_child(rock)

    var grass := MeshInstance3D.new()
    var grass_mesh := CylinderMesh.new()
    grass_mesh.top_radius = radius
    grass_mesh.bottom_radius = radius * 0.92
    grass_mesh.height = 0.34
    grass.mesh = grass_mesh
    grass.position = at + Vector3(0, -0.05, 0)
    grass.material_override = _material(grass_color, 0.88)
    add_child(grass)

    var body := StaticBody3D.new()
    body.position = at + Vector3(0, -0.25, 0)
    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = radius * 0.92
    shape.height = 0.65
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

    if main_island:
        # A low-poly stone ridge and glowing ancient gateway.
        _make_peak(Vector3(-3.2, 0.0, -7.2), 3.2, 5.2, Color("#6f829b"))
        _make_peak(Vector3(5.2, 0.0, -8.0), 2.0, 3.2, Color("#7d91a6"))
        _make_arch(Vector3(0.0, 0.0, -9.0))

func _make_peak(at: Vector3, radius: float, height: float, color: Color) -> void:
    var peak := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.12
    mesh.bottom_radius = radius
    mesh.height = height
    peak.mesh = mesh
    peak.position = at + Vector3(0, height * 0.5, 0)
    peak.material_override = _material(color, 0.95)
    add_child(peak)

func _make_arch(at: Vector3) -> void:
    var glow := _material(Color("#52d9ed"), 0.28, true)
    for side in [-1.0, 1.0]:
        var pillar := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(0.38, 3.4, 0.42)
        pillar.mesh = box
        pillar.position = at + Vector3(side * 1.35, 1.7, 0)
        pillar.material_override = glow
        add_child(pillar)
    var top := MeshInstance3D.new()
    var top_mesh := BoxMesh.new()
    top_mesh.size = Vector3(3.1, 0.38, 0.42)
    top.mesh = top_mesh
    top.position = at + Vector3(0, 3.35, 0)
    top.material_override = glow
    add_child(top)

func _make_bridge(at: Vector3, dimensions: Vector3, yaw: float) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.rotation.y = yaw
    var deck := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    deck.mesh = mesh
    deck.material_override = _material(Color("#8bc9bd"), 0.72)
    body.add_child(deck)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    for side in [-1.0, 1.0]:
        var rail := MeshInstance3D.new()
        var rail_mesh := BoxMesh.new()
        rail_mesh.size = Vector3(dimensions.x, 0.16, 0.16)
        rail.mesh = rail_mesh
        rail.position = Vector3(0, 0.46, side * dimensions.z * 0.48)
        rail.material_override = _material(Color("#b8e4d7"), 0.65)
        body.add_child(rail)

func _make_tree(at: Vector3, scale_value: float) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.16 * scale_value
    trunk_mesh.bottom_radius = 0.24 * scale_value
    trunk_mesh.height = 1.55 * scale_value
    trunk.mesh = trunk_mesh
    trunk.position = at + Vector3(0, 0.76 * scale_value, 0)
    trunk.material_override = _material(Color("#79553f"), 0.95)
    add_child(trunk)
    for tier in range(3):
        var leaves := MeshInstance3D.new()
        var leaf_mesh := PrismMesh.new()
        leaf_mesh.size = Vector3(1.65, 1.35, 1.55) * scale_value * (1.0 - tier * 0.12)
        leaves.mesh = leaf_mesh
        leaves.position = at + Vector3(0, (1.55 + tier * 0.62) * scale_value, 0)
        leaves.material_override = _material([Color("#2b8c68"), Color("#35a979"), Color("#55bd83")][tier], 0.9)
        add_child(leaves)

func _make_rock(at: Vector3, scale_value: float) -> void:
    var rock := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.75
    mesh.height = 1.0
    rock.mesh = mesh
    rock.position = at + Vector3(0, 0.35 * scale_value, 0)
    rock.scale = Vector3(1.25, 0.75, 0.95) * scale_value
    rock.material_override = _material(Color("#7c91a5"), 0.96)
    add_child(rock)

func _make_bush(at: Vector3, scale_value: float) -> void:
    for i in range(3):
        var bush := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = 0.55
        mesh.height = 0.8
        bush.mesh = mesh
        bush.position = at + Vector3((i - 1) * 0.38, 0.38 * scale_value, 0)
        bush.scale = Vector3.ONE * scale_value
        bush.material_override = _material(Color("#43a875"), 0.9)
        add_child(bush)

func _material(color: Color, roughness: float = 0.8, emissive: bool = false) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    if emissive:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = 1.5
    return material

func _add_crystal(at: Vector3) -> void:
    var crystal := Area3D.new()
    crystal.position = at
    crystal.set_meta("collected", false)
    var mesh_instance := MeshInstance3D.new()
    var mesh := PrismMesh.new()
    mesh.size = Vector3(0.72, 1.25, 0.72)
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _material(Color("#54eaff"), 0.2, true)
    crystal.add_child(mesh_instance)
    var halo := MeshInstance3D.new()
    var halo_mesh := TorusMesh.new()
    halo_mesh.inner_radius = 0.55
    halo_mesh.outer_radius = 0.62
    halo.mesh = halo_mesh
    halo.rotation.x = deg_to_rad(90)
    halo.material_override = _material(Color("#b2f7ff"), 0.25, true)
    crystal.add_child(halo)
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.15
    collision.shape = sphere
    crystal.add_child(collision)
    crystal.body_entered.connect(func(body: Node3D) -> void:
        if body == player and not bool(crystal.get_meta("collected")):
            crystal.set_meta("collected", true)
            collected += 1
            crystal.queue_free()
            _update_hud()
    )
    crystals.append(crystal)
    crystal_start_positions.append(at)
    add_child(crystal)

func _create_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Explorer"
    player.position = Vector3(0, 1.0, 2.0)
    var capsule := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.38
    capsule_shape.height = 1.65
    capsule.shape = capsule_shape
    capsule.position.y = 0.83
    player.add_child(capsule)

    var body_mesh := MeshInstance3D.new()
    var body_shape := CapsuleMesh.new()
    body_shape.radius = 0.38
    body_shape.height = 1.65
    body_mesh.mesh = body_shape
    body_mesh.position.y = 0.83
    body_mesh.material_override = _material(Color("#20c5d5"), 0.38)
    player.add_child(body_mesh)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.31
    head_mesh.height = 0.62
    head.mesh = head_mesh
    head.position = Vector3(0, 1.82, -0.02)
    head.material_override = _material(Color("#f4d7b6"), 0.6)
    player.add_child(head)

    var pack := MeshInstance3D.new()
    var pack_mesh := BoxMesh.new()
    pack_mesh.size = Vector3(0.48, 0.62, 0.24)
    pack.mesh = pack_mesh
    pack.position = Vector3(0, 0.98, 0.34)
    pack.material_override = _material(Color("#f3a64a"), 0.65)
    player.add_child(pack)
    add_child(player)

    camera_pivot = Node3D.new()
    camera_pivot.position = player.position + Vector3(0, 1.0, 0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 4.4, 8.6)
    camera.rotation.x = -0.34
    camera.fov = 68.0
    camera.current = true
    camera_pivot.add_child(camera)

func _physics_process(delta: float) -> void:
    if player == null:
        return
    var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var input_vector := joystick_vector
    if keyboard.length() > 0.12:
        input_vector = keyboard
    if input_vector.length() > 1.0:
        input_vector = input_vector.normalized()

    var direction := Vector3(input_vector.x, 0.0, input_vector.y)
    direction = direction.rotated(Vector3.UP, camera_yaw)
    if direction.length() > 0.04:
        direction = direction.normalized()
        player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), delta * 11.0)

    player.velocity.x = direction.x * MOVE_SPEED
    player.velocity.z = direction.z * MOVE_SPEED
    if not player.is_on_floor():
        player.velocity.y -= GRAVITY * delta
    elif jump_requested or Input.is_action_just_pressed("jump"):
        player.velocity.y = JUMP_SPEED
    jump_requested = false
    player.move_and_slide()

func _process(delta: float) -> void:
    elapsed += delta
    if camera_pivot and player:
        camera_pivot.global_position = camera_pivot.global_position.lerp(player.global_position + Vector3(0, 1.0, 0), min(delta * 9.0, 1.0))
    for i in range(crystals.size()):
        var crystal := crystals[i]
        if is_instance_valid(crystal):
            crystal.rotation.y += delta * 1.25
            crystal.position.y = crystal_start_positions[i].y + sin(elapsed * 2.1 + float(i)) * 0.16

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if joystick_base and joystick_base.get_global_rect().has_point(event.position) and joystick_touch_id == -1:
                joystick_touch_id = event.index
                _update_joystick(event.position)
                get_viewport().set_input_as_handled()
            elif event.position.x > get_viewport().get_visible_rect().size.x * 0.48 and look_touch_id == -1:
                look_touch_id = event.index
                look_last_position = event.position
        else:
            if event.index == joystick_touch_id:
                joystick_touch_id = -1
                joystick_vector = Vector2.ZERO
                _move_joystick_knob(Vector2.ZERO)
                get_viewport().set_input_as_handled()
            if event.index == look_touch_id:
                look_touch_id = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_touch_id:
            _update_joystick(event.position)
            get_viewport().set_input_as_handled()
        elif event.index == look_touch_id:
            var delta: Vector2 = event.position - look_last_position
            _rotate_camera(delta)
            look_last_position = event.position
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        if event.pressed:
            look_last_position = event.position
        else:
            look_touch_id = -1
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        _rotate_camera(event.relative)

func _update_joystick(screen_position: Vector2) -> void:
    var center := joystick_base.global_position + joystick_base.size * 0.5
    var offset := screen_position - center
    var limited := offset.limit_length(JOYSTICK_RADIUS)
    joystick_vector = Vector2(limited.x / JOYSTICK_RADIUS, limited.y / JOYSTICK_RADIUS)
    _move_joystick_knob(limited)

func _move_joystick_knob(offset: Vector2) -> void:
    if joystick_knob:
        joystick_knob.position = joystick_base.size * 0.5 + offset - joystick_knob.size * 0.5

func _rotate_camera(relative: Vector2) -> void:
    camera_yaw -= relative.x * 0.004
    camera_pitch = clamp(camera_pitch - relative.y * 0.0025, -0.62, 0.08)
    camera_pivot.rotation.y = camera_yaw
    camera.rotation.x = camera_pitch

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(root)

    var top_panel := Panel.new()
    top_panel.anchor_left = 0.5
    top_panel.anchor_right = 0.5
    top_panel.offset_left = -170
    top_panel.offset_right = 170
    top_panel.offset_top = 22
    top_panel.offset_bottom = 82
    top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.09, 0.16, 0.76), 22))
    root.add_child(top_panel)

    hud_label = Label.new()
    hud_label.text = "SKYBOUND  /  LOST ISLES"
    hud_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hud_label.add_theme_font_size_override("font_size", 19)
    hud_label.add_theme_color_override("font_color", Color("#e8faff"))
    top_panel.add_child(hud_label)

    progress_label = Label.new()
    progress_label.text = "✦  0 / 8"
    progress_label.anchor_left = 1.0
    progress_label.anchor_right = 1.0
    progress_label.offset_left = -132
    progress_label.offset_right = -28
    progress_label.offset_top = 30
    progress_label.offset_bottom = 72
    progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    progress_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    progress_label.add_theme_font_size_override("font_size", 20)
    progress_label.add_theme_color_override("font_color", Color("#f4f8ff"))
    root.add_child(progress_label)

    _create_joystick(root)
    _create_jump_button(root)

    var hint := Label.new()
    hint.text = "DRAG RIGHT SIDE TO LOOK AROUND"
    hint.anchor_left = 0.5
    hint.anchor_right = 0.5
    hint.anchor_top = 1.0
    hint.anchor_bottom = 1.0
    hint.offset_left = -155
    hint.offset_right = 155
    hint.offset_top = -34
    hint.offset_bottom = -12
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 11)
    hint.add_theme_color_override("font_color", Color(0.83, 0.92, 1.0, 0.68))
    root.add_child(hint)

func _create_joystick(root: Control) -> void:
    joystick_base = Panel.new()
    joystick_base.anchor_left = 0.0
    joystick_base.anchor_top = 1.0
    joystick_base.anchor_bottom = 1.0
    joystick_base.offset_left = 34
    joystick_base.offset_top = -210
    joystick_base.offset_right = 214
    joystick_base.offset_bottom = -30
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    joystick_base.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.12, 0.20, 0.40), 90, Color(0.70, 0.91, 1.0, 0.58)))
    root.add_child(joystick_base)

    joystick_knob = Panel.new()
    joystick_knob.size = Vector2(76, 76)
    joystick_knob.position = Vector2(52, 52)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    joystick_knob.add_theme_stylebox_override("panel", _panel_style(Color(0.25, 0.83, 0.91, 0.88), 50, Color(0.90, 1.0, 1.0, 0.8)))
    joystick_base.add_child(joystick_knob)

func _create_jump_button(root: Control) -> void:
    jump_button = Button.new()
    jump_button.text = "JUMP\n↑"
    jump_button.anchor_left = 1.0
    jump_button.anchor_top = 1.0
    jump_button.anchor_right = 1.0
    jump_button.anchor_bottom = 1.0
    jump_button.offset_left = -154
    jump_button.offset_top = -146
    jump_button.offset_right = -30
    jump_button.offset_bottom = -30
    jump_button.add_theme_font_size_override("font_size", 21)
    jump_button.add_theme_color_override("font_color", Color.WHITE)
    jump_button.add_theme_stylebox_override("normal", _panel_style(Color(0.04, 0.42, 0.62, 0.88), 30, Color(0.55, 0.92, 1.0, 0.75)))
    jump_button.add_theme_stylebox_override("hover", _panel_style(Color(0.05, 0.52, 0.72, 0.95), 30, Color(0.65, 0.96, 1.0, 0.9)))
    jump_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.02, 0.28, 0.43, 1.0), 30, Color(0.65, 0.96, 1.0, 0.9)))
    jump_button.button_down.connect(func() -> void: jump_requested = true)
    jump_button.button_up.connect(func() -> void: pass)
    root.add_child(jump_button)

func _panel_style(color: Color, radius: int, border: Color = Color(0.55, 0.82, 0.95, 0.25)) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = radius
    style.corner_radius_top_right = radius
    style.corner_radius_bottom_left = radius
    style.corner_radius_bottom_right = radius
    style.border_width_left = 2
    style.border_width_top = 2
    style.border_width_right = 2
    style.border_width_bottom = 2
    style.border_color = border
    style.shadow_color = Color(0.0, 0.04, 0.12, 0.32)
    style.shadow_size = 8
    return style

func _update_hud() -> void:
    if progress_label:
        progress_label.text = "✦  %d / %d" % [collected, TOTAL_CRYSTALS]
    if collected >= TOTAL_CRYSTALS and hud_label:
        hud_label.text = "THE ISLES ARE RESTORED!"
