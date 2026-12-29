extends Node3D

var ship: Node3D
var player: CharacterBody3D
var chest: Node3D
var camera: Camera3D
var ui: Control
var status_label: Label
var inventory_label: Label
var board_button: Button
var chest_button: Button

var on_island := false
var chest_opened := false
var egg_count := 0

var joystick := Vector2.ZERO
var joy_touch := -1
var camera_touch := -1
var joy_center := Vector2(130, 590)
var joy_radius := 80.0

var camera_yaw := 0.0
var camera_pitch := 0.0
var ship_speed := 0.0

const MAX_SPEED := 8.0
const ISLAND_CENTER := Vector3(0, 0, -19)
const DOCK_POINT := Vector3(0, 0, 7)

func _ready() -> void:
    _make_world()
    _make_island()
    _make_village()
    _make_ship()
    _make_player()
    _make_chest()
    _make_camera()
    _make_ui()
    _status("Berlayarlah menuju pulau desa!")


func _process(delta: float) -> void:
    _movement(delta)
    _camera_follow(delta)
    _interactions()
    ui.queue_redraw()


func _material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    return m


func _box(
    parent: Node3D,
    pos: Vector3,
    size: Vector3,
    color: Color
) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color)
    parent.add_child(node)
    return node


func _collision_box(
    parent: Node3D,
    pos: Vector3,
    size: Vector3
) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)


func _make_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.7, 0.8, 1.0)
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -25, 0)
    sun.light_energy = 1.4
    add_child(sun)

    var ocean := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(500, 500)
    ocean.mesh = plane
    ocean.position.y = -0.4

    var water := _material(Color(0.025, 0.32, 0.53))
    water.roughness = 0.25
    water.metallic = 0.15
    ocean.material_override = water
    add_child(ocean)


func _make_island() -> void:
    var island := StaticBody3D.new()
    island.name = "Pulau_Besar"
    island.position = ISLAND_CENTER
    add_child(island)

    var ground := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 30
    cylinder.bottom_radius = 30
    cylinder.height = 1
    ground.mesh = cylinder
    ground.material_override = _material(
        Color(0.76, 0.66, 0.39)
    )
    island.add_child(ground)

    # Tanah padat yang bisa diinjak.
    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 30
    shape.height = 1
    collision.shape = shape
    island.add_child(collision)

    var grass := MeshInstance3D.new()
    var grass_mesh := CylinderMesh.new()
    grass_mesh.top_radius = 25
    grass_mesh.bottom_radius = 25
    grass_mesh.height = 0.08
    grass.mesh = grass_mesh
    grass.position.y = 0.54
    grass.material_override = _material(
        Color(0.22, 0.48, 0.18)
    )
    island.add_child(grass)

    _collision_box(
        island,
        Vector3(0, 0.54, 0),
        Vector3(35, 0.08, 35)
    )

    for i in range(12):
        var angle := i * TAU / 12.0
        var distance := 19.0 + (i % 3) * 3.0
        var tree := Node3D.new()
        tree.position = Vector3(
            cos(angle) * distance,
            0.58,
            sin(angle) * distance
        )
        island.add_child(tree)
        _tree(tree)


func _tree(parent: Node3D) -> void:
    _box(
        parent, Vector3(0, 1.5, 0),
        Vector3(0.35, 3, 0.35),
        Color(0.34, 0.19, 0.08)
    )

    for i in range(6):
        var leaf := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.5, 0.12, 3.5)
        leaf.mesh = mesh
        leaf.position.y = 3
        leaf.rotation.y = i * TAU / 6.0
        leaf.rotation.x = -0.25
        leaf.material_override = _material(
            Color(0.08, 0.42, 0.14)
        )
        parent.add_child(leaf)


func _make_village() -> void:
    var village := Node3D.new()
    village.name = "Desa_Nelayan"
    add_child(village)

    var locations := [
        Vector3(-8, 0.6, -18),
        Vector3(8, 0.6, -18),
        Vector3(-8, 0.6, -28),
        Vector3(8, 0.6, -28)
    ]

    for pos in locations:
        var house := StaticBody3D.new()
        house.position = pos
        village.add_child(house)

        _box(
            house, Vector3(0, 1.5, 0),
            Vector3(5, 3, 4),
            Color(0.55, 0.34, 0.17)
        )

        _box(
            house, Vector3(0, 3.3, 0),
            Vector3(5.7, 0.6, 4.8),
            Color(0.28, 0.13, 0.06)
        )

        _box(
            house, Vector3(0, 1, 2.05),
            Vector3(1.1, 2, 0.12),
            Color(0.24, 0.12, 0.05)
        )

        _collision_box(
            house, Vector3(0, 1.5, 0),
            Vector3(5, 3, 4)
        )

    # Jalan desa.
    _box(
        village, Vector3(0, 0.59, -23),
        Vector3(3, 0.03, 18),
        Color(0.67, 0.52, 0.29)
    )

    # Sumur.
    _box(
        village, Vector3(4, 0.9, -23),
        Vector3(2, 0.8, 2),
        Color(0.45, 0.45, 0.45)
    )

    # Dermaga.
    _box(
        village, Vector3(0, 0.5, 5),
        Vector3(4, 0.2, 22),
        Color(0.52, 0.30, 0.14)
    )

    _collision_box(
        village, Vector3(0, 0.5, 5),
        Vector3(4, 0.2, 22)
    )

    for z in [-4, 2, 8, 14]:
        for x in [-1.5, 1.5]:
            _box(
                village, Vector3(x, 0, z),
                Vector3(0.25, 1, 0.25),
                Color(0.3, 0.16, 0.07)
            )


func _make_ship() -> void:
    ship = Node3D.new()
    ship.position = Vector3(0, 0, 9)
    add_child(ship)

    _box(
        ship, Vector3.ZERO,
        Vector3(2.2, 0.65, 4.2),
        Color(0.36, 0.16, 0.07)
    )

    _box(
        ship, Vector3(0, 0.38, 0),
        Vector3(1.85, 0.12, 3.7),
        Color(0.55, 0.31, 0.13)
    )

    _box(
        ship, Vector3(0, 1.55, -0.3),
        Vector3(0.16, 2.5, 0.16),
        Color(0.25, 0.12, 0.05)
    )

    _box(
        ship, Vector3(0, 1.65, -0.3),
        Vector3(1.55, 1.55, 0.08),
        Color(0.93, 0.88, 0.69)
    )


func _make_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(0, 1, 5)
    add_child(player)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.35
    shape.height = 1.6
    collision.shape = shape
    player.add_child(collision)

    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.35
    capsule.height = 1.6
    body.mesh = capsule
    body.material_override = _material(
        Color(0.18, 0.42, 0.85)
    )
    player.add_child(body)

    player.visible = false
    player.process_mode = Node.PROCESS_MODE_DISABLED


func _make_chest() -> void:
    chest = Node3D.new()
    chest.position = Vector3(10, 0.6, -24)
    add_child(chest)

    _box(
        chest, Vector3(0, 0.35, 0),
        Vector3(1.5, 0.7, 1),
        Color(0.35, 0.17, 0.06)
    )

    _box(
        chest, Vector3(0, 0.78, 0),
        Vector3(1.58, 0.22, 1.08),
        Color(0.58, 0.32, 0.08)
    )

    _box(
        chest, Vector3(0, 0.48, 0.55),
        Vector3(0.22, 0.3, 0.08),
        Color(0.95, 0.72, 0.12)
    )


func _make_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0, 8, 19)
    add_child(camera)
    camera.current = true


func _movement(delta: float) -> void:
    if on_island:
        var direction := Vector3(
            joystick.x, 0, joystick.y
        ).rotated(Vector3.UP, camera_yaw)

        player.velocity.x = direction.x * 5
        player.velocity.z = direction.z * 5

        if not player.is_on_floor():
            player.velocity.y -= 20 * delta
        else:
            player.velocity.y = 0

        if direction.length() > 0.1:
            player.rotation.y = lerp_angle(
                player.rotation.y,
                atan2(-direction.x, -direction.z),
                min(delta * 10, 1.0)
            )

        player.move_and_slide()
        return

    ship_speed = -joystick.y * MAX_SPEED

    ship.rotate_y(-joystick.x * 1.8 * delta)
    ship.translate(Vector3(
        0, 0, -ship_speed * delta
    ))

    ship.position.y = sin(
        Time.get_ticks_msec() * 0.0018
    ) * 0.12


func _camera_follow(delta: float) -> void:
    var target: Node3D = ship

    if on_island:
        target = player

    var offset := Vector3(0, 8, 13)
    offset = offset.rotated(
        Vector3.RIGHT, camera_pitch
    )
    offset = offset.rotated(
        Vector3.UP, camera_yaw
    )

    camera.global_position = camera.global_position.lerp(
        target.global_position + offset,
        min(delta * 5, 1.0)
    )

    camera.look_at(
        target.global_position + Vector3(0, 1, 0),
        Vector3.UP
    )


func _input(event: InputEvent) -> void:
    var screen := get_viewport().get_visible_rect().size

    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < screen.x * 0.45:
                if joy_touch == -1:
                    joy_touch = event.index
                    joy_center = event.position

            elif event.position.x < screen.x * 0.8:
                if camera_touch == -1:
                    camera_touch = event.index
        else:
            if event.index == joy_touch:
                joy_touch = -1
                joystick = Vector2.ZERO

            if event.index == camera_touch:
                camera_touch = -1

    if event is InputEventScreenDrag:
        if event.index == joy_touch:
            joystick = (
                event.position - joy_center
            ).limit_length(joy_radius) / joy_radius

        elif event.index == camera_touch:
            camera_yaw -= event.relative.x * 0.005
            camera_pitch += event.relative.y * 0.004
            camera_pitch = clamp(
                camera_pitch, -0.6, 0.7
            )


func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    ui = Control.new()
    ui.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)
    ui.draw.connect(_draw_joystick)

    status_label = Label.new()
    status_label.position = Vector2(20, 18)
    status_label.size = Vector2(950, 45)
    status_label.add_theme_font_size_override(
        "font_size", 23
    )
    ui.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(20, 75)
    inventory_label.text = "Tas telur: 0"
    ui.add_child(inventory_label)

    board_button = Button.new()
    board_button.pressed.connect(_toggle_player)
    ui.add_child(board_button)

    chest_button = Button.new()
    chest_button.text = "BUKA PETI"
    chest_button.pressed.connect(_open_chest)
    ui.add_child(chest_button)

    _button_position(board_button, 0)
    _button_position(chest_button, 1)


func _button_position(b: Button, index: int) -> void:
    b.anchor_left = 1
    b.anchor_right = 1
    b.anchor_top = 1
    b.anchor_bottom = 1

    b.offset_left = -200
    b.offset_right = -20
    b.offset_top = -160 + index * 75
    b.offset_bottom = -95 + index * 75

    b.add_theme_font_size_override("font_size", 20)


func _draw_joystick() -> void:
    var screen := get_viewport().get_visible_rect().size
    var center := Vector2(130, screen.y - 130)

    if joy_touch != -1:
        center = joy_center

    ui.draw_circle(
        center, joy_radius,
        Color(0, 0, 0, 0.3)
    )

    ui.draw_circle(
        center + joystick * joy_radius,
        35, Color(0.2, 0.7, 1, 0.65)
    )


func _interactions() -> void:
    var near_dock := ship.global_position.distance_to(
        DOCK_POINT
    ) < 12

    var near_ship := player.global_position.distance_to(
        ship.global_position
    ) < 8

    if on_island:
        board_button.text = "NAIK KAPAL"
        board_button.visible = near_ship
    else:
        board_button.text = "TURUN KAPAL"
        board_button.visible = near_dock

    chest_button.visible = (
        on_island
        and not chest_opened
        and player.global_position.distance_to(
            chest.global_position
        ) < 3
    )


func _toggle_player() -> void:
    if not on_island:
        on_island = true
        player.visible = true
        player.process_mode = Node.PROCESS_MODE_INHERIT
        player.global_position = Vector3(0, 1.5, 3)
        player.velocity = Vector3.ZERO
        _status("Kamu turun di desa nelayan!")
    else:
        on_island = false
        player.visible = false
        player.process_mode = Node.PROCESS_MODE_DISABLED
        ship_speed = 0
        _status("Kamu kembali ke kapal.")


func _open_chest() -> void:
    if chest_opened:
        return

    if not on_island:
        return

    if player.global_position.distance_to(
        chest.global_position
    ) > 3:
        return

    chest_opened = true
    egg_count += 1
    inventory_label.text = (
        "Tas telur: %d | Telur: Common" % egg_count
    )
    chest.scale.y = 0.65
    _status("Kamu mendapatkan Telur Common: Kekuatan Angin!")


func _status(message: String) -> void:
    status_label.text = message