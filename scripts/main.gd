extends Node3D

# OCEAN EGG ADVENTURE 0.5.4
# Mountain and Cave Update

var ship: CharacterBody3D
var player: CharacterBody3D
var chest: Node3D
var camera: Camera3D

var ui: Control
var status_label: Label
var inventory_label: Label
var speed_label: Label
var board_button: Button
var chest_button: Button
var run_button: Button

var bag_button: Button
var bag_panel: Panel
var bag_content: Label
var close_bag_button: Button

var bag_open = false
var on_island = false
var chest_opened = false
var egg_count = 0
var running = false

var character_model: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D

var walk_time = 0.0
var joystick = Vector2.ZERO
var joy_touch = -1
var joy_center = Vector2.ZERO
var joy_radius = 75.0

var camera_touches = {}
var camera_yaw = 0.0
var camera_pitch = -0.25

var zoom_distance = 6.0
var target_zoom = 6.0
var ship_speed = 0.0

const MAX_SPEED = 12.0
const REVERSE_SPEED = 4.0
const ACCELERATION = 5.0
const BRAKING = 7.0
const SHIP_TURN_SPEED = 1.8
const CAMERA_RETURN_SPEED = 3.5

const ISLAND_CENTER = Vector3(0, 0, -25)
const MOUNTAIN_CENTER = Vector3(38, 0, -55)
const DOCK_POINT = Vector3(7, 0.4, 60)
const PLAYER_SPAWN = Vector3(0, 1.8, 55)

const MIN_ZOOM = 2.5
const MAX_ZOOM = 12.0


func _ready() -> void:
    _make_world()
    _make_island()
    _make_village()
    _make_mountain()
    _make_ship()
    _make_player()
    _make_chest()
    _make_camera()
    _make_ui()
    _make_bag()
    _status("Berlayarlah menuju pulau desa!")


func _physics_process(delta: float) -> void:
    if bag_open:
        return

    if on_island:
        _move_player(delta)
    else:
        _move_ship(delta)


func _process(delta: float) -> void:
    _camera_follow(delta)
    _interactions()
    ui.queue_redraw()


func _material(color: Color) -> StandardMaterial3D:
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.85
    return mat


func _box(
    parent: Node3D,
    pos: Vector3,
    dimensions: Vector3,
    color: Color
) -> MeshInstance3D:
    var node = MeshInstance3D.new()
    var mesh = BoxMesh.new()

    mesh.size = dimensions
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color)

    parent.add_child(node)
    return node


func _collision_box(
    parent: Node3D,
    pos: Vector3,
    dimensions: Vector3
) -> void:
    var body = StaticBody3D.new()
    body.position = pos
    parent.add_child(body)

    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()

    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)


func _cylinder(
    parent: Node3D,
    radius: float,
    height: float,
    color: Color
) -> MeshInstance3D:
    var node = MeshInstance3D.new()
    var mesh = CylinderMesh.new()

    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height

    node.mesh = mesh
    node.material_override = _material(color)

    parent.add_child(node)
    return node


func _make_world() -> void:
    var env = WorldEnvironment.new()
    var e = Environment.new()

    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.48, 0.72, 0.95)

    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.75, 0.85, 1.0)
    e.ambient_light_energy = 0.9

    env.environment = e
    add_child(env)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -25, 0)
    sun.light_energy = 1.4
    add_child(sun)

    var ocean = MeshInstance3D.new()
    var plane = PlaneMesh.new()

    plane.size = Vector2(500, 500)
    ocean.mesh = plane
    ocean.position.y = -0.4

    var water = _material(
        Color(0.025, 0.32, 0.53)
    )

    water.roughness = 0.25
    water.metallic = 0.15

    ocean.material_override = water
    add_child(ocean)


func _make_island() -> void:
    var island = StaticBody3D.new()
    island.name = "Pulau_Besar"
    island.position = ISLAND_CENTER
    add_child(island)

    _cylinder(
        island,
        80.0,
        1.0,
        Color(0.76, 0.66, 0.39)
    )

    var collision = CollisionShape3D.new()
    var shape = CylinderShape3D.new()

    shape.radius = 80.0
    shape.height = 1.0

    collision.shape = shape
    island.add_child(collision)

    var grass = _cylinder(
        island,
        72.0,
        0.08,
        Color(0.22, 0.48, 0.18)
    )

    grass.position.y = 0.54

    for i in range(48):
        var angle = i * TAU / 48.0
        var distance = 54.0 + (i % 5) * 5.0

        var tree_pos = Vector3(
            cos(angle) * distance,
            0.58,
            sin(angle) * distance
        )

        var world_pos = ISLAND_CENTER + tree_pos

        if world_pos.distance_to(MOUNTAIN_CENTER) < 23.0:
            continue

        var tree = Node3D.new()
        tree.position = tree_pos
        island.add_child(tree)

        _tree(tree)


func _tree(parent: Node3D) -> void:
    _box(
        parent,
        Vector3(0, 2.5, 0),
        Vector3(0.9, 5, 0.9),
        Color(0.34, 0.19, 0.08)
    )

    _collision_box(
        parent,
        Vector3(0, 2.5, 0),
        Vector3(0.9, 5, 0.9)
    )

    for i in range(8):
        var leaf = _box(
            parent,
            Vector3(0, 5, 0),
            Vector3(0.8, 0.25, 5.5),
            Color(0.08, 0.42, 0.14)
        )

        leaf.rotation.y = i * TAU / 8.0
        leaf.rotation.x = -0.22


# =====================================
# GUNUNG DAN GUA
# =====================================

func _mountain_point(
    radius: float,
    height: float,
    angle: float
) -> Vector3:
    var variation = 1.0 + sin(angle * 7.0) * 0.07
    variation += cos(angle * 11.0) * 0.035

    return Vector3(
        sin(angle) * radius * variation,
        height,
        cos(angle) * radius * variation
    )


func _mountain_triangle(
    surface: SurfaceTool,
    a: Vector3,
    b: Vector3,
    c: Vector3
) -> void:
    surface.add_vertex(a)
    surface.add_vertex(b)
    surface.add_vertex(c)


func _mountain_quad(
    surface: SurfaceTool,
    a: Vector3,
    b: Vector3,
    c: Vector3,
    d: Vector3
) -> void:
    _mountain_triangle(surface, a, b, c)
    _mountain_triangle(surface, a, c, d)


func _make_mountain() -> void:
    var mountain = Node3D.new()
    mountain.name = "Gunung_dan_Gua"
    mountain.position = MOUNTAIN_CENTER
    add_child(mountain)

    var rock_color = Color(0.34, 0.35, 0.30)
    var dark_rock = Color(0.16, 0.17, 0.15)
    var floor_color = Color(0.30, 0.27, 0.21)

    # Jalan dari desa menuju gua
    var path_start = Vector3(22, 0.58, -28)
    var path_end = Vector3(38, 0.58, -37)

    var path_center = (
        path_start + path_end
    ) * 0.5

    var path_length = path_start.distance_to(
        path_end
    )

    var path = _box(
        self,
        path_center,
        Vector3(3.5, 0.08, path_length),
        Color(0.48, 0.39, 0.25)
    )

    var path_direction = path_end - path_start

    path.rotation.y = atan2(
        path_direction.x,
        path_direction.z
    )

    # Gunung dibuat menggunakan mesh
    # dengan lubang pada bagian depan.
    var surface = SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)

    var heights = [
        0.0, 4.5, 9.0, 14.0, 19.0
    ]

    var radii = [
        19.0, 14.5, 9.5, 5.0, 1.0
    ]

    var segments = 48

    for level in range(heights.size() - 1):
        for i in range(segments):
            var angle_a = -PI + TAU * float(i) / segments
            var angle_b = -PI + TAU * float(i + 1) / segments
            var middle_angle = (
                angle_a + angle_b
            ) * 0.5

            # Membuka bagian bawah gunung
            # untuk pintu masuk gua.
            if level == 0 and abs(middle_angle) < 0.40:
                continue

            var a = _mountain_point(
                radii[level],
                heights[level],
                angle_a
            )

            var b = _mountain_point(
                radii[level],
                heights[level],
                angle_b
            )

            var c = _mountain_point(
                radii[level + 1],
                heights[level + 1],
                angle_b
            )

            var d = _mountain_point(
                radii[level + 1],
                heights[level + 1],
                angle_a
            )

            _mountain_quad(surface, a, b, c, d)

    # Puncak gunung
    var peak = Vector3(0, 22, 0)

    for i in range(segments):
        var angle_a = TAU * float(i) / segments
        var angle_b = TAU * float(i + 1) / segments

        var a = _mountain_point(
            1.0, 19.0, angle_a
        )

        var b = _mountain_point(
            1.0, 19.0, angle_b
        )

        _mountain_triangle(
            surface,
            a,
            b,
            peak
        )

    surface.generate_normals()

    var mountain_mesh = surface.commit()

    var mountain_visual = MeshInstance3D.new()
    mountain_visual.mesh = mountain_mesh

    var mountain_material = _material(rock_color)

    # Kedua sisi material terlihat.
    mountain_material.cull_mode = BaseMaterial3D.CULL_DISABLED

    mountain_visual.material_override = mountain_material
    mountain.add_child(mountain_visual)

    # Collision mengikuti bentuk gunung,
    # termasuk lubang masuk gua.
    var mountain_body = StaticBody3D.new()
    mountain.add_child(mountain_body)

    var mountain_collision = CollisionShape3D.new()
    mountain_collision.shape = mountain_mesh.create_trimesh_shape()

    mountain_body.add_child(mountain_collision)

    # Dekorasi batu di lereng
    for i in range(26):
        var angle = i * TAU / 26.0
        var distance = 15.0 + (i % 3) * 1.2

        if abs(wrapf(angle, -PI, PI)) < 0.55:
            continue

        var rock = _box(
            mountain,
            Vector3(
                sin(angle) * distance,
                1.0,
                cos(angle) * distance
            ),
            Vector3(
                2.2 + (i % 3),
                2.0 + (i % 4),
                2.4
            ),
            Color(0.38, 0.39, 0.34)
        )

        rock.rotation.y = angle

    # Lantai gua
    _box(
        mountain,
        Vector3(0, 0.58, 9),
        Vector3(4.6, 0.10, 24),
        floor_color
    )

    # Dinding kiri gua
    _box(
        mountain,
        Vector3(-2.35, 2.6, 8),
        Vector3(0.55, 4.2, 22),
        dark_rock
    )

    _collision_box(
        mountain,
        Vector3(-2.35, 2.6, 8),
        Vector3(0.55, 4.2, 22)
    )

    # Dinding kanan gua
    _box(
        mountain,
        Vector3(2.35, 2.6, 8),
        Vector3(0.55, 4.2, 22),
        dark_rock
    )

    _collision_box(
        mountain,
        Vector3(2.35, 2.6, 8),
        Vector3(0.55, 4.2, 22)
    )

    # Langit-langit gua
    _box(
        mountain,
        Vector3(0, 4.75, 8),
        Vector3(5.25, 0.55, 22),
        dark_rock
    )

    _collision_box(
        mountain,
        Vector3(0, 4.75, 8),
        Vector3(5.25, 0.55, 22)
    )

    # Dinding belakang gua
    _box(
        mountain,
        Vector3(0, 2.6, -3),
        Vector3(5.2, 4.5, 0.55),
        dark_rock
    )

    _collision_box(
        mountain,
        Vector3(0, 2.6, -3),
        Vector3(5.2, 4.5, 0.55)
    )

    # Bingkai pintu masuk gua
    for side in [-1, 1]:
        _box(
            mountain,
            Vector3(side * 4.7, 2.8, 18.2),
            Vector3(4.5, 4.6, 1.2),
            rock_color
        )

        _collision_box(
            mountain,
            Vector3(side * 4.7, 2.8, 18.2),
            Vector3(4.5, 4.6, 1.2)
        )

    # Batu besar di atas pintu gua
    _box(
        mountain,
        Vector3(0, 5.0, 18.2),
        Vector3(9.5, 1.0, 1.5),
        rock_color
    )

    _collision_box(
        mountain,
        Vector3(0, 5.0, 18.2),
        Vector3(9.5, 1.0, 1.5)
    )

    # Batu dekorasi pintu masuk
    for i in range(5):
        var stone = _box(
            mountain,
            Vector3(
                -3.0 + i * 1.5,
                5.7 + sin(i * 0.7) * 0.5,
                18.0
            ),
            Vector3(1.6, 1.4, 1.5),
            Color(0.42, 0.42, 0.37)
        )

        stone.rotation.z = sin(i * 0.8) * 0.2

    # Penerangan gua
    for z in [14.0, 4.0, -1.0]:
        var lamp = OmniLight3D.new()

        lamp.position = Vector3(0, 3.8, z)
        lamp.light_color = Color(1.0, 0.67, 0.30)
        lamp.light_energy = 0.8
        lamp.omni_range = 9.0

        mountain.add_child(lamp)

        _box(
            mountain,
            Vector3(0, 4.3, z),
            Vector3(0.25, 0.25, 0.25),
            Color(1.0, 0.65, 0.15)
        )


# =====================================
# DESA DAN RUMAH
# =====================================

func _make_village() -> void:
    var village = Node3D.new()
    village.name = "Desa_Nelayan"
    add_child(village)

    var locations = [
        Vector3(-12, 0.58, -20),
        Vector3(12, 0.58, -20),
        Vector3(-12, 0.58, -36),
        Vector3(12, 0.58, -36),
        Vector3(-25, 0.58, -28),
        Vector3(25, 0.58, -28)
    ]

    for i in range(locations.size()):
        var house = Node3D.new()
        house.name = "Rumah_" + str(i + 1)
        house.position = locations[i]
        village.add_child(house)

        var wall_color = Color(0.78, 0.68, 0.48)

        if i % 3 == 1:
            wall_color = Color(0.72, 0.79, 0.76)

        elif i % 3 == 2:
            wall_color = Color(0.82, 0.72, 0.58)

        var wood = Color(0.32, 0.16, 0.07)
        var roof_color = Color(0.42, 0.16, 0.09)
        var glass = Color(0.28, 0.68, 0.82)

        _box(
            house,
            Vector3(0, 0.35, 0),
            Vector3(8, 0.7, 7),
            Color(0.38, 0.39, 0.40)
        )

        _box(
            house,
            Vector3(0, 2.6, 0),
            Vector3(7.5, 4, 6.5),
            wall_color
        )

        _collision_box(
            house,
            Vector3(0, 2.6, 0),
            Vector3(7.5, 4, 6.5)
        )

        var roof_left = _box(
            house,
            Vector3(-1.9, 5.2, 0),
            Vector3(4.8, 0.35, 8),
            roof_color
        )

        roof_left.rotation.z = 0.55

        var roof_right = _box(
            house,
            Vector3(1.9, 5.2, 0),
            Vector3(4.8, 0.35, 8),
            roof_color
        )

        roof_right.rotation.z = -0.55

        # Menutup sisi segitiga atap
        for side in [-1, 1]:
            for j in range(20):
                var x = -3.8 + j * 0.4

                var height = 2.1 * (
                    1.0 - abs(x) / 4.0
                )

                if height > 0.0:
                    _box(
                        house,
                        Vector3(
                            x,
                            4.55 + height * 0.5,
                            side * 3.28
                        ),
                        Vector3(
                            0.42,
                            height,
                            0.22
                        ),
                        wall_color
                    )

        # Cerobong
        _box(
            house,
            Vector3(-2.4, 5.8, -1.5),
            Vector3(0.8, 2.2, 0.8),
            Color(0.43, 0.42, 0.40)
        )

        # Pintu
        _box(
            house,
            Vector3(0, 2, 3.31),
            Vector3(1.6, 2.8, 0.15),
            wood
        )

        for x in [-0.9, 0.9]:
            _box(
                house,
                Vector3(x, 2, 3.4),
                Vector3(0.18, 3, 0.2),
                Color(0.88, 0.78, 0.57)
            )

        _box(
            house,
            Vector3(0.55, 2, 3.43),
            Vector3(0.13, 0.13, 0.13),
            Color(0.95, 0.75, 0.15)
        )

        # Jendela depan
        for x in [-2.5, 2.5]:
            _box(
                house,
                Vector3(x, 2.8, 3.31),
                Vector3(1.5, 1.5, 0.15),
                wood
            )

            _box(
                house,
                Vector3(x, 2.8, 3.4),
                Vector3(1.2, 1.2, 0.12),
                glass
            )

            _box(
                house,
                Vector3(x, 2.8, 3.5),
                Vector3(0.08, 1.2, 0.1),
                wood
            )

            _box(
                house,
                Vector3(x, 2.8, 3.5),
                Vector3(1.2, 0.08, 0.1),
                wood
            )

        # Jendela samping
        for side in [-1, 1]:
            _box(
                house,
                Vector3(side * 3.81, 2.8, 0),
                Vector3(0.15, 1.5, 1.6),
                wood
            )

            _box(
                house,
                Vector3(side * 3.9, 2.8, 0),
                Vector3(0.12, 1.2, 1.3),
                glass
            )

        # Teras rumah
        _box(
            house,
            Vector3(0, 0.6, 4.5),
            Vector3(7.5, 0.3, 3),
            Color(0.58, 0.34, 0.17)
        )

        _collision_box(
            house,
            Vector3(0, 0.6, 4.5),
            Vector3(7.5, 0.3, 3)
        )

        _box(
            house,
            Vector3(0, 3.7, 4.6),
            Vector3(8, 0.25, 3.2),
            roof_color
        )

        for x in [-3.3, 3.3]:
            _box(
                house,
                Vector3(x, 2.1, 5.8),
                Vector3(0.25, 3, 0.25),
                wood
            )

        # Tangga
        for step in range(3):
            var p = Vector3(
                0,
                0.15 + step * 0.15,
                6.5 - step * 0.4
            )

            _box(
                house,
                p,
                Vector3(3, 0.3, 0.8),
                Color(0.52, 0.51, 0.49)
            )

            _collision_box(
                house,
                p,
                Vector3(3, 0.3, 0.8)
            )

    # Jalan desa
    _box(
        village,
        Vector3(0, 0.56, -25),
        Vector3(5, 0.08, 85),
        Color(0.67, 0.52, 0.29)
    )

    _box(
        village,
        Vector3(0, 0.56, -28),
        Vector3(55, 0.08, 4),
        Color(0.67, 0.52, 0.29)
    )

    # Sumur
    _box(
        village,
        Vector3(4, 1, -25),
        Vector3(2.5, 1, 2.5),
        Color(0.45, 0.45, 0.45)
    )

    _collision_box(
        village,
        Vector3(4, 1, -25),
        Vector3(2.5, 1, 2.5)
    )

    # Dermaga
    var dock_wood = Color(0.52, 0.30, 0.14)
    var dark_wood = Color(0.30, 0.16, 0.07)

    _box(
        village,
        Vector3(0, 0.3, 54),
        Vector3(4.5, 0.2, 18),
        dock_wood
    )

    _collision_box(
        village,
        Vector3(0, 0.3, 54),
        Vector3(4.5, 0.2, 18)
    )

    _box(
        village,
        Vector3(0, 0.3, 60),
        Vector3(9, 0.2, 4.5),
        dock_wood
    )

    _collision_box(
        village,
        Vector3(0, 0.3, 60),
        Vector3(9, 0.2, 4.5)
    )

    for z in range(46, 63):
        _box(
            village,
            Vector3(0, 0.42, z),
            Vector3(4.4, 0.08, 0.12),
            dark_wood
        )

    for z in [47, 51, 55, 59, 62]:
        for x in [-1.9, 1.9]:
            _box(
                village,
                Vector3(x, -0.1, z),
                Vector3(0.35, 1.2, 0.35),
                dark_wood
            )


# =====================================
# KAPAL
# =====================================

func _make_ship() -> void:
    ship = CharacterBody3D.new()
    ship.name = "Kapal"
    ship.position = Vector3(7, -0.35, 60)

    ship.motion_mode = (
        CharacterBody3D.MOTION_MODE_FLOATING
    )

    add_child(ship)

    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()

    shape.size = Vector3(2.2, 0.8, 4.2)
    collision.shape = shape
    collision.position.y = 0.4

    ship.add_child(collision)

    _box(
        ship,
        Vector3(0, 0.4, 0),
        Vector3(2.2, 0.65, 4.2),
        Color(0.36, 0.16, 0.07)
    )

    _box(
        ship,
        Vector3(0, 0.78, 0),
        Vector3(1.85, 0.12, 3.7),
        Color(0.55, 0.31, 0.13)
    )

    _box(
        ship,
        Vector3(0, 1.9, -0.3),
        Vector3(0.18, 3.2, 0.18),
        Color(0.25, 0.12, 0.05)
    )

    _box(
        ship,
        Vector3(0, 2, -0.3),
        Vector3(1.8, 1.8, 0.1),
        Color(0.93, 0.88, 0.69)
    )


# =====================================
# KARAKTER MANUSIA
# =====================================

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Karakter"
    player.position = PLAYER_SPAWN

    add_child(player)

    var collision = CollisionShape3D.new()
    var shape = CapsuleShape3D.new()

    shape.radius = 0.35
    shape.height = 1.6

    collision.shape = shape
    player.add_child(collision)

    character_model = Node3D.new()
    character_model.name = "Model_Manusia"

    player.add_child(character_model)

    var skin = Color(0.86, 0.64, 0.44)
    var shirt = Color(0.18, 0.42, 0.85)
    var pants = Color(0.12, 0.20, 0.35)
    var shoes = Color(0.10, 0.10, 0.12)
    var hair = Color(0.15, 0.09, 0.05)

    # Badan
    _box(
        character_model,
        Vector3(0, 0.05, 0),
        Vector3(0.65, 0.65, 0.32),
        shirt
    )

    # Leher
    _box(
        character_model,
        Vector3(0, 0.45, 0),
        Vector3(0.18, 0.18, 0.18),
        skin
    )

    # Kepala
    var head = MeshInstance3D.new()
    var head_mesh = SphereMesh.new()

    head_mesh.radius = 0.25
    head_mesh.height = 0.5

    head.mesh = head_mesh
    head.position = Vector3(0, 0.65, 0)
    head.material_override = _material(skin)

    character_model.add_child(head)

    # Rambut
    _box(
        character_model,
        Vector3(0, 0.86, 0),
        Vector3(0.45, 0.15, 0.38),
        hair
    )

    # Mata
    for x in [-0.10, 0.10]:
        var eye = MeshInstance3D.new()
        var eye_mesh = SphereMesh.new()

        eye_mesh.radius = 0.035
        eye_mesh.height = 0.07

        eye.mesh = eye_mesh
        eye.position = Vector3(x, 0.68, -0.235)
        eye.material_override = _material(Color.BLACK)

        character_model.add_child(eye)

    # Tangan kiri
    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.42, 0.32, 0)
    character_model.add_child(left_arm)

    _box(
        left_arm,
        Vector3(0, -0.20, 0),
        Vector3(0.20, 0.40, 0.22),
        shirt
    )

    _box(
        left_arm,
        Vector3(0, -0.48, 0),
        Vector3(0.18, 0.20, 0.20),
        skin
    )

    # Tangan kanan
    right_arm = Node3D.new()
    right_arm.position = Vector3(0.42, 0.32, 0)
    character_model.add_child(right_arm)

    _box(
        right_arm,
        Vector3(0, -0.20, 0),
        Vector3(0.20, 0.40, 0.22),
        shirt
    )

    _box(
        right_arm,
        Vector3(0, -0.48, 0),
        Vector3(0.18, 0.20, 0.20),
        skin
    )

    # Kaki kiri
    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.17, -0.25, 0)
    character_model.add_child(left_leg)

    _box(
        left_leg,
        Vector3(0, -0.23, 0),
        Vector3(0.28, 0.50, 0.30),
        pants
    )

    _box(
        left_leg,
        Vector3(0, -0.52, -0.06),
        Vector3(0.30, 0.14, 0.42),
        shoes
    )

    # Kaki kanan
    right_leg = Node3D.new()
    right_leg.position = Vector3(0.17, -0.25, 0)
    character_model.add_child(right_leg)

    _box(
        right_leg,
        Vector3(0, -0.23, 0),
        Vector3(0.28, 0.50, 0.30),
        pants
    )

    _box(
        right_leg,
        Vector3(0, -0.52, -0.06),
        Vector3(0.30, 0.14, 0.42),
        shoes
    )

    player.visible = false


# =====================================
# PETI TELUR
# =====================================

func _make_chest() -> void:
    chest = Node3D.new()
    chest.position = Vector3(12, 0.5, -25)

    add_child(chest)

    _box(
        chest,
        Vector3(0, 0.4, 0),
        Vector3(1.8, 0.8, 1.2),
        Color(0.35, 0.17, 0.06)
    )

    _box(
        chest,
        Vector3(0, 0.9, 0),
        Vector3(1.9, 0.25, 1.3),
        Color(0.58, 0.32, 0.08)
    )

    _box(
        chest,
        Vector3(0, 0.6, 0.65),
        Vector3(0.25, 0.35, 0.1),
        Color(0.95, 0.72, 0.12)
    )

    _collision_box(
        chest,
        Vector3(0, 0.4, 0),
        Vector3(1.8, 0.8, 1.2)
    )


# =====================================
# KAMERA
# =====================================

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(7, 5, 72)
    camera.far = 600

    add_child(camera)
    camera.current = true


func _camera_follow(delta: float) -> void:
    var target: Node3D = ship
    var distance = 13.0

    if on_island:
        target = player

        zoom_distance = lerp(
            zoom_distance,
            target_zoom,
            min(delta * 10.0, 1.0)
        )

        distance = zoom_distance

    if joystick.length() > 0.1 and camera_touches.is_empty():
        camera_yaw = lerp_angle(
            camera_yaw,
            target.rotation.y,
            min(delta * CAMERA_RETURN_SPEED, 1.0)
        )

    var offset = Vector3(0, 0, distance)

    offset = offset.rotated(
        Vector3.RIGHT,
        camera_pitch
    )

    offset = offset.rotated(
        Vector3.UP,
        camera_yaw
    )

    var focus = (
        target.global_position
        + Vector3(0, 1, 0)
    )

    var desired = camera.global_position.lerp(
        focus + offset,
        min(delta * 7.0, 1.0)
    )

    var space = get_world_3d().direct_space_state

    var query = PhysicsRayQueryParameters3D.create(
        focus,
        desired
    )

    query.collision_mask = 1

    query.exclude = [
        player.get_rid(),
        ship.get_rid()
    ]

    var hit = space.intersect_ray(query)

    if not hit.is_empty():
        var safe_position = (
            hit.position + hit.normal * 0.4
        )

        if safe_position.distance_to(focus) > 0.1:
            desired = safe_position
        else:
            desired = focus

    camera.global_position = desired

    if camera.global_position.distance_to(focus) > 0.1:
        camera.look_at(focus, Vector3.UP)


# =====================================
# PERGERAKAN
# =====================================

func _move_player(delta: float) -> void:
    var direction = Vector3(
        joystick.x,
        0,
        joystick.y
    ).rotated(Vector3.UP, camera_yaw)

    var move_speed = 5.0

    if running:
        move_speed = 9.0

    player.velocity.x = direction.x * move_speed
    player.velocity.z = direction.z * move_speed

    if not player.is_on_floor():
        player.velocity.y -= 20.0 * delta
    else:
        player.velocity.y = -0.1

    if direction.length() > 0.1:
        player.rotation.y = lerp_angle(
            player.rotation.y,
            atan2(-direction.x, -direction.z),
            min(delta * 10.0, 1.0)
        )

        walk_time += delta * move_speed

        var swing = sin(
            walk_time * 2.0
        ) * 0.65

        left_arm.rotation.x = swing
        right_arm.rotation.x = -swing

        left_leg.rotation.x = -swing
        right_leg.rotation.x = swing

    else:
        left_arm.rotation.x = lerp(
            left_arm.rotation.x,
            0.0,
            delta * 8.0
        )

        right_arm.rotation.x = lerp(
            right_arm.rotation.x,
            0.0,
            delta * 8.0
        )

        left_leg.rotation.x = lerp(
            left_leg.rotation.x,
            0.0,
            delta * 8.0
        )

        right_leg.rotation.x = lerp(
            right_leg.rotation.x,
            0.0,
            delta * 8.0
        )

    player.move_and_slide()

    if player.global_position.y < -2.0:
        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO

        _status("Kembali ke dermaga.")


func _move_ship(delta: float) -> void:
    var throttle = -joystick.y

    if throttle > 0.05:
        ship_speed = move_toward(
            ship_speed,
            throttle * MAX_SPEED,
            ACCELERATION * delta
        )

    elif throttle < -0.05:
        ship_speed = move_toward(
            ship_speed,
            throttle * REVERSE_SPEED,
            BRAKING * delta
        )

    else:
        ship_speed = move_toward(
            ship_speed,
            0.0,
            3.0 * delta
        )

    if abs(ship_speed) > 0.2:
        var turn = (
            -joystick.x
            * SHIP_TURN_SPEED
            * delta
        )

        if ship_speed < 0:
            turn *= -1.0

        ship.rotate_y(turn)

    var direction = -ship.global_basis.z

    ship.velocity = direction * ship_speed
    ship.velocity.y = 0

    ship.move_and_slide()

    if ship.get_slide_collision_count() > 0:
        ship_speed = 0.0

    ship.position.y = -0.35 + sin(
        Time.get_ticks_msec() * 0.0018
    ) * 0.12

    ship.position.x = clamp(
        ship.position.x,
        -240.0,
        240.0
    )

    ship.position.z = clamp(
        ship.position.z,
        -240.0,
        240.0
    )

    speed_label.text = "Kecepatan: %d" % int(
        abs(ship_speed) * 10.0
    )


# =====================================
# KONTROL SENTUH
# =====================================

func _input(event: InputEvent) -> void:
    if bag_open:
        return

    var screen = (
        get_viewport().get_visible_rect().size
    )

    if event is InputEventScreenTouch:
        if event.pressed:
            if _touch_on_button(event.position):
                return

            if event.position.x < screen.x * 0.45:
                if joy_touch == -1:
                    joy_touch = event.index
                    joy_center = event.position

            else:
                camera_touches[event.index] = (
                    event.position
                )

        else:
            if event.index == joy_touch:
                joy_touch = -1
                joystick = Vector2.ZERO

            if camera_touches.has(event.index):
                camera_touches.erase(event.index)

    elif event is InputEventScreenDrag:
        if event.index == joy_touch:
            joystick = (
                event.position - joy_center
            ).limit_length(joy_radius) / joy_radius

        elif camera_touches.has(event.index):
            if camera_touches.size() >= 2 and on_island:
                var keys = camera_touches.keys()

                var old_distance = camera_touches[
                    keys[0]
                ].distance_to(
                    camera_touches[keys[1]]
                )

                camera_touches[event.index] = (
                    event.position
                )

                var new_distance = camera_touches[
                    keys[0]
                ].distance_to(
                    camera_touches[keys[1]]
                )

                target_zoom -= (
                    new_distance - old_distance
                ) * 0.025

                target_zoom = clamp(
                    target_zoom,
                    MIN_ZOOM,
                    MAX_ZOOM
                )

            else:
                camera_touches[event.index] = (
                    event.position
                )

                camera_yaw -= event.relative.x * 0.005
                camera_pitch += event.relative.y * 0.004

                camera_pitch = clamp(
                    camera_pitch,
                    -0.9,
                    0.25
                )


func _touch_on_button(pos: Vector2) -> bool:
    for b in [
        board_button,
        chest_button,
        bag_button,
        run_button
    ]:
        if b.visible and b.get_global_rect().has_point(pos):
            return true

    return false


func _reset_controls() -> void:
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()


# =====================================
# USER INTERFACE
# =====================================

func _make_ui() -> void:
    var layer = CanvasLayer.new()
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
    status_label.size = Vector2(1000, 45)

    status_label.add_theme_font_size_override(
        "font_size", 23
    )

    ui.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(20, 75)
    inventory_label.text = "Tas telur: 0"

    inventory_label.add_theme_font_size_override(
        "font_size", 20
    )

    ui.add_child(inventory_label)

    speed_label = Label.new()
    speed_label.position = Vector2(20, 110)
    speed_label.text = "Kecepatan: 0"

    speed_label.add_theme_font_size_override(
        "font_size", 20
    )

    ui.add_child(speed_label)

    board_button = Button.new()
    board_button.pressed.connect(_toggle_player)

    ui.add_child(board_button)

    chest_button = Button.new()
    chest_button.text = "BUKA PETI"
    chest_button.pressed.connect(_open_chest)

    ui.add_child(chest_button)

    run_button = Button.new()
    run_button.text = "LARI"
    run_button.pressed.connect(_toggle_run)

    ui.add_child(run_button)

    _button_position(board_button, 0)
    _button_position(chest_button, 1)
    _button_position(run_button, 2)


func _button_position(
    b: Button,
    index: int
) -> void:
    b.anchor_left = 1
    b.anchor_right = 1
    b.anchor_top = 1
    b.anchor_bottom = 1

    b.offset_left = -205
    b.offset_right = -25

    b.offset_top = -255 + index * 80
    b.offset_bottom = -185 + index * 80

    b.add_theme_font_size_override(
        "font_size", 20
    )

    b.add_theme_color_override(
        "font_color",
        Color.WHITE
    )

    var normal = StyleBoxFlat.new()

    normal.bg_color = Color(
        0.06, 0.25, 0.35, 0.85
    )

    normal.border_color = Color(
        0.4, 0.85, 1.0
    )

    normal.set_border_width_all(2)
    normal.set_corner_radius_all(18)

    var pressed: StyleBoxFlat = (
        normal.duplicate() as StyleBoxFlat
    )

    pressed.bg_color = Color(
        0.1, 0.6, 0.8, 0.95
    )

    b.add_theme_stylebox_override(
        "normal", normal
    )

    b.add_theme_stylebox_override(
        "hover", normal
    )

    b.add_theme_stylebox_override(
        "pressed", pressed
    )

    b.add_theme_stylebox_override(
        "focus",
        StyleBoxEmpty.new()
    )


func _toggle_run() -> void:
    if not on_island:
        return

    running = not running

    if running:
        run_button.text = "JALAN"
        _status("Mode lari aktif!")
    else:
        run_button.text = "LARI"
        _status("Mode jalan aktif!")


# =====================================
# TAS INVENTORY
# =====================================

func _make_bag() -> void:
    bag_button = Button.new()
    bag_button.text = "TAS"

    bag_button.anchor_left = 1
    bag_button.anchor_right = 1

    bag_button.offset_left = -180
    bag_button.offset_right = -25

    bag_button.offset_top = 20
    bag_button.offset_bottom = 75

    bag_button.add_theme_font_size_override(
        "font_size", 22
    )

    bag_button.pressed.connect(_toggle_bag)

    ui.add_child(bag_button)

    bag_panel = Panel.new()

    bag_panel.anchor_left = 0.5
    bag_panel.anchor_right = 0.5

    bag_panel.anchor_top = 0.5
    bag_panel.anchor_bottom = 0.5

    bag_panel.offset_left = -300
    bag_panel.offset_right = 300

    bag_panel.offset_top = -180
    bag_panel.offset_bottom = 180

    var style = StyleBoxFlat.new()

    style.bg_color = Color(
        0.04, 0.16, 0.23, 0.97
    )

    style.border_color = Color(
        0.3, 0.8, 1.0
    )

    style.set_border_width_all(3)
    style.set_corner_radius_all(22)

    bag_panel.add_theme_stylebox_override(
        "panel", style
    )

    ui.add_child(bag_panel)

    var heading = Label.new()
    heading.text = "TAS INVENTORY"
    heading.position = Vector2(25, 20)

    heading.add_theme_font_size_override(
        "font_size", 30
    )

    bag_panel.add_child(heading)

    bag_content = Label.new()
    bag_content.position = Vector2(30, 90)
    bag_content.size = Vector2(540, 160)

    bag_content.add_theme_font_size_override(
        "font_size", 22
    )

    bag_panel.add_child(bag_content)

    close_bag_button = Button.new()
    close_bag_button.text = "TUTUP TAS"
    close_bag_button.position = Vector2(180, 270)
    close_bag_button.size = Vector2(240, 60)

    close_bag_button.pressed.connect(
        _toggle_bag
    )

    bag_panel.add_child(close_bag_button)

    bag_panel.visible = false

    _update_bag()


func _toggle_bag() -> void:
    bag_open = not bag_open
    bag_panel.visible = bag_open

    _reset_controls()

    if bag_open:
        _update_bag()


func _update_bag() -> void:
    if egg_count == 0:
        bag_content.text = (
            "Tas masih kosong.\n\n"
            + "Cari peti telur di pulau!"
        )

    else:
        bag_content.text = (
            "TELUR COMMON\n\n"
            + "Jumlah: %d\n"
            + "Kekuatan: Angin\n"
            + "Status: Sudah ditemukan"
        ) % egg_count


func _draw_joystick() -> void:
    if bag_open:
        return

    var screen = (
        get_viewport().get_visible_rect().size
    )

    var center = Vector2(
        120,
        screen.y - 120
    )

    if joy_touch != -1:
        center = joy_center

    ui.draw_circle(
        center,
        joy_radius,
        Color(0.02, 0.15, 0.22, 0.45)
    )

    ui.draw_arc(
        center,
        joy_radius,
        0,
        TAU,
        48,
        Color(0.5, 0.85, 1.0, 0.8),
        3.0
    )

    ui.draw_circle(
        center + joystick * joy_radius,
        30,
        Color(0.25, 0.75, 1.0, 0.85)
    )

    ui.draw_arc(
        center + joystick * joy_radius,
        30,
        0,
        TAU,
        32,
        Color(0.75, 0.95, 1.0, 0.9),
        2.0
    )


# =====================================
# INTERAKSI
# =====================================

func _horizontal_distance(
    a: Vector3,
    b: Vector3
) -> float:
    return Vector2(a.x, a.z).distance_to(
        Vector2(b.x, b.z)
    )


func _interactions() -> void:
    var near_dock = _horizontal_distance(
        ship.global_position,
        DOCK_POINT
    ) < 8.0

    var near_ship = _horizontal_distance(
        player.global_position,
        ship.global_position
    ) < 7.0

    if on_island:
        board_button.text = "NAIK KAPAL"
        board_button.visible = near_ship
        run_button.visible = true

    else:
        board_button.text = "TURUN KAPAL"
        board_button.visible = near_dock
        run_button.visible = false

    chest_button.visible = (
        on_island
        and not chest_opened
        and _horizontal_distance(
            player.global_position,
            chest.global_position
        ) < 3.0
    )

    speed_label.visible = not on_island


func _toggle_player() -> void:
    _reset_controls()

    if not on_island:
        on_island = true
        player.visible = true

        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO

        target_zoom = 6.0
        zoom_distance = 6.0

        _status("Kamu turun di desa nelayan!")

    else:
        on_island = false
        player.visible = false
        player.velocity = Vector3.ZERO

        ship_speed = 0.0

        _status("Kamu kembali ke kapal.")


func _open_chest() -> void:
    if chest_opened or not on_island:
        return

    if _horizontal_distance(
        player.global_position,
        chest.global_position
    ) > 3.0:
        return

    chest_opened = true
    egg_count += 1

    inventory_label.text = (
        "Tas telur: %d | Telur: Common"
    ) % egg_count

    chest.scale.y = 0.75

    _update_bag()

    _status(
        "Kamu mendapatkan Telur Common: Kekuatan Angin!"
    )


func _status(message: String) -> void:
    status_label.text = message
