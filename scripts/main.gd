extends Node3D

# OCEAN EGG ADVENTURE 0.6.1
# Pendakian gunung dan peti puncak

var ship: CharacterBody3D
var player: CharacterBody3D
var camera: Camera3D
var chest: Node3D
var summit_chest: Node3D

var ui: Control
var status_label: Label
var inventory_label: Label
var speed_label: Label

var board_button: Button
var chest_button: Button
var run_button: Button
var walk_button: Button
var jump_button: Button
var bag_button: Button
var bag_panel: Panel
var bag_content: Label

var profile_button: Button
var profile_panel: Panel
var profile_name_input: LineEdit
var profile_info: Label
var profile_open := false

var player_name := "Petualang"
var player_level := 1
var player_exp := 0

const SAVE_PATH = "user://ocean_egg_save.cfg"

var on_island = false
var chest_opened = false
var summit_chest_opened = false
var bag_open = false
var running = false
var egg_count = 0
var jump_requested = false
var jump_buffer = 0.0

var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var walk_time = 0.0

var joystick = Vector2.ZERO
var joy_center = Vector2.ZERO
var joy_touch = -1
var camera_touches = {}
var camera_yaw = 0.0
var camera_pitch = -0.25
var zoom_distance = 6.0
var target_zoom = 6.0
var ship_speed = 0.0
var last_screen = Vector2.ZERO

const ISLAND_CENTER = Vector3(0, 0, -25)
const MOUNTAIN_CENTER = Vector3(60, 0, -65)
const PLAYER_SPAWN = Vector3(0, 1.8, 95)
const DOCK_POINT = Vector3(7, 0, 104)

const MOUNTAIN_RADIUS = 50.0
const MOUNTAIN_HEIGHT = 38.0
const JUMP_POWER = 8.0
const GRAVITY = 20.0

# Sistem jalur pendakian
const ROUTE_SEGMENTS = 96
const ROUTE_WIDTH = 5.0

var route_points: Array[Vector3] = []
var route_active = false
var route_progress = 0
var route_highest = 0
var route_checkpoint = 0


func _ready() -> void:
    _world()
    _island()
    _village()
    _mountain()
    _dock()
    _ship()
    _player()
    _chest()
    _camera()
    _load_progress()
    _ui()

    _status("Selamat datang di Ocean Egg Adventure 0.6.1!")


func _physics_process(delta: float) -> void:
    if bag_open or profile_open:
        return

    if on_island:
        _move_player(delta)
        _check_mountain_route()
    else:
        _move_ship(delta)


func _process(delta: float) -> void:
    _camera_follow(delta)
    _interactions()

    if ui != null:
        var screen = get_viewport().get_visible_rect().size

        if screen != last_screen:
            last_screen = screen
            _layout_ui()

        ui.queue_redraw()


func _mat(color: Color) -> StandardMaterial3D:
    var m = StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    return m


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var n = MeshInstance3D.new()
    var mesh = BoxMesh.new()

    mesh.size = size
    n.mesh = mesh
    n.position = pos
    n.material_override = _mat(color)

    parent.add_child(n)

    return n


func _solid(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var n = _box(parent, pos, size, color)

    var body = StaticBody3D.new()
    body.position = pos
    parent.add_child(body)

    var cs = CollisionShape3D.new()
    var shape = BoxShape3D.new()

    shape.size = size
    cs.shape = shape
    body.add_child(cs)

    return n


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var n = MeshInstance3D.new()
    var mesh = CylinderMesh.new()

    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height

    n.mesh = mesh
    n.position = pos
    n.material_override = _mat(color)

    parent.add_child(n)

    return n


func _ground(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
    _cylinder(parent, pos, radius, height, color)

    var body = StaticBody3D.new()
    body.position = pos
    parent.add_child(body)

    var cs = CollisionShape3D.new()
    var shape = CylinderShape3D.new()

    shape.radius = radius
    shape.height = height
    cs.shape = shape
    body.add_child(cs)


func _world() -> void:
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

    plane.size = Vector2(700, 700)
    ocean.mesh = plane
    ocean.position.y = -0.4

    var water = _mat(Color(0.025, 0.32, 0.53))
    water.roughness = 0.25
    water.metallic = 0.15

    ocean.material_override = water
    add_child(ocean)


func _island() -> void:
    var island = Node3D.new()
    island.name = "Pulau_Besar"
    add_child(island)

    _ground(island, ISLAND_CENTER, 155, 1, Color(0.76, 0.66, 0.39))

    _cylinder(
        island,
        ISLAND_CENTER + Vector3(0, 0.54, 0),
        145,
        0.08,
        Color(0.25, 0.48, 0.18)
    )

    for i in range(120):
        var angle = TAU * i / 120.0
        var distance = 125.0 + (i % 5) * 3.0

        var p = ISLAND_CENTER + Vector3(
            cos(angle) * distance,
            0.55,
            sin(angle) * distance
        )

        if p.distance_to(MOUNTAIN_CENTER) < 56:
            continue

        if p.z > 75 and abs(p.x) < 10:
            continue

        _tree(island, p, 0.8 + (i % 4) * 0.12)


func _tree(parent: Node3D, p: Vector3, scale_value: float) -> void:
    var tree = Node3D.new()
    tree.position = p
    tree.scale = Vector3.ONE * scale_value
    parent.add_child(tree)

    _solid(
        tree,
        Vector3(0, 2.2, 0),
        Vector3(0.55, 4.4, 0.55),
        Color(0.32, 0.17, 0.07)
    )

    var colors = [
        Color(0.07, 0.30, 0.09),
        Color(0.10, 0.39, 0.12),
        Color(0.16, 0.48, 0.14)
    ]

    for i in range(3):
        _cylinder(
            tree,
            Vector3(0, 3.5 + i * 0.85, 0),
            1.65 - i * 0.32,
            1.6,
            colors[i]
        )


func _village() -> void:
    var village = Node3D.new()
    village.name = "Desa_Nelayan"
    add_child(village)

    var road = Color(0.65, 0.50, 0.28)

    _box(
        village,
        Vector3(0, 0.59, -22),
        Vector3(5, 0.06, 100),
        road
    )

    for z in [-12, -28, -44]:
        for x in [-9, 9]:
            _house(
                village,
                Vector3(x, 0.6, z),
                x > 0
            )


func _house(parent: Node3D, p: Vector3, face_left: bool) -> void:
    var h = Node3D.new()
    h.name = "Rumah"
    h.position = p

    if face_left:
        h.rotation.y = -PI / 2.0
    else:
        h.rotation.y = PI / 2.0

    parent.add_child(h)

    var wall = Color(0.79, 0.69, 0.49)
    var wood = Color(0.32, 0.17, 0.08)
    var roof = Color(0.43, 0.18, 0.10)
    var glass = Color(0.30, 0.69, 0.82)

    _solid(
        h,
        Vector3(0, 0.3, 0),
        Vector3(7, 0.6, 6),
        Color(0.43, 0.42, 0.39)
    )

    _solid(
        h,
        Vector3(0, 2.5, 0),
        Vector3(6.6, 3.8, 5.6),
        wall
    )

    var a = _box(
        h,
        Vector3(-1.7, 4.8, 0),
        Vector3(4.2, 0.3, 7),
        roof
    )

    a.rotation.z = 0.6

    var b = _box(
        h,
        Vector3(1.7, 4.8, 0),
        Vector3(4.2, 0.3, 7),
        roof
    )

    b.rotation.z = -0.6

    for side in [-1, 1]:
        for i in range(18):
            var x = -3.2 + i * 0.38
            var height = 1.85 * (1.0 - abs(x) / 3.5)

            if height > 0:
                _box(
                    h,
                    Vector3(x, 4.4 + height / 2.0, side * 2.82),
                    Vector3(0.4, height, 0.2),
                    wall
                )

    _box(
        h,
        Vector3(0, 1.9, 2.86),
        Vector3(1.3, 2.5, 0.15),
        wood
    )

    for x in [-2.1, 2.1]:
        _box(
            h,
            Vector3(x, 2.5, 2.86),
            Vector3(1.1, 1.1, 0.15),
            glass
        )

        _box(
            h,
            Vector3(x, 2.5, 2.96),
            Vector3(0.08, 1.1, 0.1),
            wood
        )

        _box(
            h,
            Vector3(x, 2.5, 2.96),
            Vector3(1.1, 0.08, 0.1),
            wood
        )

    _solid(
        h,
        Vector3(0, 0.45, 3.7),
        Vector3(6.6, 0.3, 1.8),
        Color(0.55, 0.34, 0.17)
    )

    _box(
        h,
        Vector3(0, 3.7, 3.8),
        Vector3(7, 0.2, 2),
        roof
    )


func _trail_angle(radius: float) -> float:
    var t = (MOUNTAIN_RADIUS - radius) / (MOUNTAIN_RADIUS - 3.0)

    return 0.5 + t * TAU * 1.9


func _trail_distance(radius: float, angle: float) -> float:
    var t = (MOUNTAIN_RADIUS - radius) / (MOUNTAIN_RADIUS - 3.0)
    var best = 100.0

    for turn in range(3):
        var center_angle = 0.5 + t * TAU * 1.9 - TAU * turn
        var diff = abs(wrapf(angle - center_angle, -PI, PI))

        best = min(best, diff)

    return best * max(radius, 3.0)


func _mountain_height(r: float, angle: float = 0.0) -> float:
    var t = clamp(1.0 - r / MOUNTAIN_RADIUS, 0.0, 1.0)
    var base = 0.5 + MOUNTAIN_HEIGHT * pow(t, 1.3)

    var noise = (
        sin(angle * 5.0 + r * 0.4) * 0.8
        + cos(angle * 9.0 - r * 0.3) * 0.45
        + sin(angle * 13.0 + r * 0.7) * 0.2
    )

    var trail = 1.0 - smoothstep(
        2.0,
        4.5,
        _trail_distance(r, angle)
    )

    var edge = smoothstep(
        0.0,
        5.0,
        MOUNTAIN_RADIUS - r
    )

    return base + noise * edge * (1.0 - trail * 0.8)


func _mountain_point(r: float, angle: float) -> Vector3:
    return Vector3(
        sin(angle) * r,
        _mountain_height(r, angle),
        cos(angle) * r
    )


func _mountain_color(r: float, angle: float) -> Color:
    var dirt = Color(0.49, 0.36, 0.20)
    var grass = Color(0.25, 0.43, 0.17)
    var rock = Color(0.39, 0.40, 0.32)

    var trail = 1.0 - smoothstep(
        2.0,
        3.8,
        _trail_distance(r, angle)
    )

    var height_mix = smoothstep(
        15.0,
        30.0,
        _mountain_height(r, angle)
    )

    return grass.lerp(rock, height_mix).lerp(dirt, trail)


func _mountain_vertex(st: SurfaceTool, r: float, angle: float) -> void:
    st.set_color(_mountain_color(r, angle))
    st.add_vertex(_mountain_point(r, angle))


func _cave_cut(p: Vector3) -> bool:
    return abs(p.x) < 4.6 and p.z > 27.0 and p.y < 5.6


func _mountain_triangle(
    st: SurfaceTool,
    p0: Vector3,
    p1: Vector3,
    p2: Vector3,
    r0: float,
    a0: float,
    r1: float,
    a1: float,
    r2: float,
    a2: float
) -> void:
    if _cave_cut(p0) or _cave_cut(p1) or _cave_cut(p2):
        return

    _mountain_vertex(st, r0, a0)
    _mountain_vertex(st, r1, a1)
    _mountain_vertex(st, r2, a2)


func _mountain() -> void:
    var mountain = Node3D.new()
    mountain.name = "Gunung_Hutan"
    mountain.position = MOUNTAIN_CENTER

    add_child(mountain)

    var st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    var rings = 64
    var segments = 128

    for ring in range(rings):
        var r0 = MOUNTAIN_RADIUS * ring / rings
        var r1 = MOUNTAIN_RADIUS * (ring + 1) / rings

        for i in range(segments):
            var a0 = -PI + TAU * i / segments
            var a1 = -PI + TAU * (i + 1) / segments

            var p00 = _mountain_point(r0, a0)
            var p01 = _mountain_point(r0, a1)
            var p10 = _mountain_point(r1, a0)
            var p11 = _mountain_point(r1, a1)

            _mountain_triangle(
                st,
                p00, p11, p01,
                r0, a0,
                r1, a1,
                r0, a1
            )

            _mountain_triangle(
                st,
                p00, p10, p11,
                r0, a0,
                r1, a0,
                r1, a1
            )

    st.generate_normals()

    var mesh = st.commit()
    var visual = MeshInstance3D.new()

    visual.mesh = mesh

    var material = StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED

    visual.material_override = material
    mountain.add_child(visual)

    var body = StaticBody3D.new()
    body.name = "Collision_Gunung"
    mountain.add_child(body)

    var terrain_shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
    terrain_shape.backface_collision = true

    var cs = CollisionShape3D.new()
    cs.shape = terrain_shape
    body.add_child(cs)

    var entrance = _trail_angle(49.0)
    var entrance_pos = _mountain_point(49.0, entrance)

    _box(
        mountain,
        Vector3(entrance_pos.x, 0.59, entrance_pos.z),
        Vector3(5, 0.08, 4),
        Color(0.49, 0.36, 0.20)
    )

    var rng = RandomNumberGenerator.new()
    rng.seed = 5056

    for i in range(190):
        var r = rng.randf_range(6.0, 49.0)
        var angle = rng.randf_range(-PI, PI)
        var p = _mountain_point(r, angle)

        if _trail_distance(r, angle) < 4.0:
            continue

        if _cave_cut(p):
            continue

        if abs(p.x) < 7 and p.z > 27:
            continue

        _tree(
            mountain,
            p,
            rng.randf_range(0.55, 0.9)
        )

    for i in range(55):
        var r = rng.randf_range(8.0, 49.0)
        var angle = rng.randf_range(-PI, PI)
        var p = _mountain_point(r, angle)

        if _trail_distance(r, angle) < 4.5:
            continue

        if abs(p.x) < 7 and p.z > 27:
            continue

        var size_value = rng.randf_range(0.3, 0.9)

        var stone = MeshInstance3D.new()
        var stone_mesh = SphereMesh.new()

        stone_mesh.radius = size_value
        stone_mesh.height = size_value * 1.2

        stone.mesh = stone_mesh
        stone.position = p + Vector3.UP * size_value * 0.4
        stone.scale = Vector3(1.3, 0.8, 1.0)
        stone.material_override = _mat(Color(0.36, 0.37, 0.32))

        mountain.add_child(stone)

    var summit = Vector3(
        0,
        MOUNTAIN_HEIGHT + 0.5,
        0
    )

    _solid(
        mountain,
        summit,
        Vector3(5, 0.2, 5),
        Color(0.45, 0.46, 0.38)
    )

    _box(
        mountain,
        summit + Vector3(0, 2.1, 0),
        Vector3(0.15, 4, 0.15),
        Color(0.85, 0.85, 0.85)
    )

    _box(
        mountain,
        summit + Vector3(0.8, 3.7, 0),
        Vector3(1.5, 0.8, 0.12),
        Color(0.95, 0.18, 0.15)
    )

    _cave(mountain)

    # Jalur baru tanpa mengubah bentuk gunung dan gua.
    _create_mountain_route(mountain)


func _cave(parent: Node3D) -> void:
    var dark = Color(0.18, 0.18, 0.16)
    var stone = Color(0.35, 0.35, 0.30)

    _solid(
        parent,
        Vector3(0, 0.55, 41),
        Vector3(8, 0.12, 26),
        dark
    )

    for x in [-4.0, 4.0]:
        _solid(
            parent,
            Vector3(x, 2.8, 41),
            Vector3(0.5, 4.6, 26),
            dark
        )

    _solid(
        parent,
        Vector3(0, 5.1, 41),
        Vector3(8.5, 0.6, 26),
        dark
    )

    _solid(
        parent,
        Vector3(0, 2.8, 28),
        Vector3(8, 4.6, 0.5),
        dark
    )

    for x in [-5.5, 5.5]:
        _solid(
            parent,
            Vector3(x, 3.5, 50),
            Vector3(3.0, 7.0, 12.0),
            stone
        )

    _solid(
        parent,
        Vector3(0, 6.2, 50),
        Vector3(14.0, 1.6, 12.0),
        stone
    )

    for x in [-5.5, 5.5]:
        _solid(
            parent,
            Vector3(x, 2.8, 49),
            Vector3(3, 4.6, 2),
            stone
        )

    _solid(
        parent,
        Vector3(0, 5.5, 49),
        Vector3(14, 1.2, 3),
        stone
    )

    for z in [31, 39, 47]:
        var light = OmniLight3D.new()
        light.position = Vector3(0, 4.3, z)
        light.light_color = Color(1.0, 0.65, 0.28)
        light.light_energy = 0.8
        light.omni_range = 9

        parent.add_child(light)


# ======================================
# JALUR PENDAKIAN GUNUNG
# ======================================

func _create_mountain_route(parent: Node3D) -> void:
    route_points.clear()

    var dirt = Color(0.49, 0.36, 0.20)

    # Jalur mengikuti warna tanah pada gunung.
    for i in range(ROUTE_SEGMENTS + 1):
        var t = float(i) / float(ROUTE_SEGMENTS)
        var radius = lerp(49.0, 3.0, t)
        var angle = _trail_angle(radius)
        var p = _mountain_point(radius, angle)

        route_points.append(p)

    # Bagian terakhir menuju puncak.
    route_points.append(
        Vector3(0, MOUNTAIN_HEIGHT + 0.6, 0)
    )

    # Membuat pijakan tanah yang mempunyai collision.
    for i in range(route_points.size() - 1):
        _route_piece(
            parent,
            route_points[i],
            route_points[i + 1],
            dirt
        )

    # Papan petunjuk awal pendakian.
    var start = route_points[0]

    _box(
        parent,
        start + Vector3(3.8, 1.5, 0),
        Vector3(0.2, 3, 0.2),
        Color(0.30, 0.17, 0.08)
    )

    _box(
        parent,
        start + Vector3(3.8, 2.8, 0),
        Vector3(2.2, 0.9, 0.2),
        Color(0.68, 0.45, 0.20)
    )

    # Tanda checkpoint setiap seperempat perjalanan.
    for index in [24, 48, 72, 96]:
        var p = route_points[index]

        _cylinder(
            parent,
            p + Vector3.UP * 0.25,
            0.35,
            0.15,
            Color(0.95, 0.75, 0.25)
        )


func _route_piece(
    parent: Node3D,
    a: Vector3,
    b: Vector3,
    color: Color
) -> void:
    var pivot = Node3D.new()

    pivot.position = (a + b) * 0.5
    parent.add_child(pivot)

    var length = a.distance_to(b)

    if length < 0.01:
        return

    # Mengikuti kemiringan gunung.
    pivot.look_at(
        pivot.global_position + (b - a),
        Vector3.UP
    )

    _solid(
        pivot,
        Vector3(0, -0.12, 0),
        Vector3(
            ROUTE_WIDTH,
            0.3,
            length + 0.3
        ),
        color
    )


func _check_mountain_route() -> void:
    if not on_island:
        return

    if route_points.is_empty():
        return

    if summit_chest_opened:
        return

    var local = player.global_position - MOUNTAIN_CENTER

    var radius = Vector2(
        local.x,
        local.z
    ).length()

    # Pemain bebas menjelajahi desa dan pulau.
    if radius > 53.0:
        if route_active:
            route_active = false
            route_progress = 0
            route_highest = 0
            route_checkpoint = 0

        return

    # Bagian bawah gua tetap dapat dijelajahi.
    if (
        abs(local.x) < 4.0
        and local.z > 27.0
        and local.y < 5.5
    ):
        return

    var nearest = -1
    var nearest_distance = 9999.0

    var start_index = max(
        0,
        route_progress - 8
    )

    var end_index = min(
        route_points.size() - 1,
        route_progress + 10
    )

    # Hanya memeriksa bagian jalur terdekat.
    for i in range(start_index, end_index + 1):
        var p = route_points[i]

        var horizontal = Vector2(
            local.x - p.x,
            local.z - p.z
        ).length()

        if horizontal < nearest_distance:
            nearest_distance = horizontal
            nearest = i

    if not route_active:
        # Memulai dari kaki gunung.
        if (
            nearest == 0
            and nearest_distance < 6.0
        ):
            route_active = true
            route_progress = 0
            route_highest = 0
            route_checkpoint = 0

            _status("Ikuti jalur tanah menuju puncak gunung!")

        # Mencegah naik dari sisi gunung lain.
        elif local.y > 4.0:
            route_active = true
            _return_to_checkpoint()

        return

    # Jika pemain terlalu jauh dari jalur,
    # kembalikan ke checkpoint terakhir.
    if (
        nearest_distance > 7.0
        and local.y > 3.5
    ):
        _return_to_checkpoint()
        return

    # Mencegah pemain melompati bagian jalur.
    if nearest >= 0 and nearest_distance < 4.0:
        route_progress = nearest
        route_highest = max(
            route_highest,
            route_progress
        )

        var new_checkpoint = int(
            route_highest / 24
        ) * 24

        new_checkpoint = min(
            new_checkpoint,
            96
        )

        if new_checkpoint > route_checkpoint:
            route_checkpoint = new_checkpoint

            if route_checkpoint < 96:
                _status(
                    "Checkpoint pendakian %d / 4" %
                    int(route_checkpoint / 24)
                )


func _return_to_checkpoint() -> void:
    if route_points.is_empty():
        return

    var index = clamp(
        route_checkpoint,
        0,
        route_points.size() - 1
    )

    player.global_position = (
        MOUNTAIN_CENTER
        + route_points[index]
        + Vector3.UP * 1.2
    )

    player.velocity = Vector3.ZERO
    route_progress = index

    _status("Ikuti jalur tanah! Kembali ke checkpoint.")


func _mountain_route_complete() -> bool:
    return route_highest >= 96


# ======================================
# DERMAGA DAN KAPAL
# ======================================

func _dock() -> void:
    var wood = Color(0.52, 0.30, 0.14)

    _solid(
        self,
        Vector3(0, 0.3, 99),
        Vector3(4.5, 0.2, 18),
        wood
    )

    _solid(
        self,
        Vector3(0, 0.3, 104),
        Vector3(9, 0.2, 4.5),
        wood
    )

    for z in [92, 96, 100, 104, 106]:
        for x in [-1.9, 1.9]:
            _box(
                self,
                Vector3(x, -0.1, z),
                Vector3(0.35, 1.2, 0.35),
                Color(0.3, 0.16, 0.07)
            )


func _ship() -> void:
    ship = CharacterBody3D.new()
    ship.position = Vector3(8, -0.35, 111)

    ship.motion_mode = (
        CharacterBody3D.MOTION_MODE_FLOATING
    )

    add_child(ship)

    var cs = CollisionShape3D.new()
    var shape = BoxShape3D.new()

    shape.size = Vector3(2.2, 0.8, 4.2)
    cs.shape = shape
    cs.position.y = 0.4

    ship.add_child(cs)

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


# ======================================
# PEMAIN
# ======================================

func _player() -> void:
    player = CharacterBody3D.new()
    player.position = PLAYER_SPAWN
    player.floor_max_angle = deg_to_rad(65.0)
    player.floor_snap_length = 0.4

    add_child(player)

    var cs = CollisionShape3D.new()
    var shape = CapsuleShape3D.new()

    shape.radius = 0.35
    shape.height = 1.6

    cs.shape = shape
    player.add_child(cs)

    var model = Node3D.new()
    player.add_child(model)

    var skin = Color(0.86, 0.64, 0.44)
    var shirt = Color(0.18, 0.42, 0.85)
    var pants = Color(0.12, 0.20, 0.35)

    _box(
        model,
        Vector3(0, 0.05, 0),
        Vector3(0.65, 0.65, 0.32),
        shirt
    )

    _box(
        model,
        Vector3(0, 0.45, 0),
        Vector3(0.18, 0.18, 0.18),
        skin
    )

    var head = MeshInstance3D.new()
    var sphere = SphereMesh.new()

    sphere.radius = 0.25
    sphere.height = 0.5

    head.mesh = sphere
    head.position = Vector3(0, 0.65, 0)
    head.material_override = _mat(skin)

    model.add_child(head)

    _box(
        model,
        Vector3(0, 0.86, 0),
        Vector3(0.45, 0.15, 0.38),
        Color(0.15, 0.09, 0.05)
    )

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.42, 0.32, 0)
    model.add_child(left_arm)

    right_arm = Node3D.new()
    right_arm.position = Vector3(0.42, 0.32, 0)
    model.add_child(right_arm)

    for arm in [left_arm, right_arm]:
        _box(
            arm,
            Vector3(0, -0.2, 0),
            Vector3(0.2, 0.4, 0.22),
            shirt
        )

        _box(
            arm,
            Vector3(0, -0.48, 0),
            Vector3(0.18, 0.2, 0.2),
            skin
        )

    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.17, -0.25, 0)
    model.add_child(left_leg)

    right_leg = Node3D.new()
    right_leg.position = Vector3(0.17, -0.25, 0)
    model.add_child(right_leg)

    for leg in [left_leg, right_leg]:
        _box(
            leg,
            Vector3(0, -0.23, 0),
            Vector3(0.28, 0.5, 0.3),
            pants
        )

        _box(
            leg,
            Vector3(0, -0.52, -0.06),
            Vector3(0.3, 0.14, 0.42),
            Color(0.1, 0.1, 0.12)
        )

    player.visible = false


func _move_player(delta: float) -> void:
    var direction = Vector3(
        joystick.x,
        0,
        joystick.y
    )

    direction = direction.rotated(
        Vector3.UP,
        camera_yaw
    )

    var speed = 9.0 if running else 5.0

    player.velocity.x = direction.x * speed
    player.velocity.z = direction.z * speed

    jump_buffer = max(
        0.0,
        jump_buffer - delta
    )

    if player.is_on_floor():
        if jump_buffer > 0.0:
            player.velocity.y = JUMP_POWER
            jump_buffer = 0.0
        else:
            player.velocity.y = -0.1
    else:
        player.velocity.y -= GRAVITY * delta

    jump_requested = false

    if direction.length() > 0.1:
        player.rotation.y = lerp_angle(
            player.rotation.y,
            atan2(-direction.x, -direction.z),
            min(delta * 10, 1.0)
        )

        walk_time += delta * speed

        var swing = sin(walk_time * 2.0) * 0.65

        left_arm.rotation.x = swing
        right_arm.rotation.x = -swing
        left_leg.rotation.x = -swing
        right_leg.rotation.x = swing

    else:
        for limb in [
            left_arm,
            right_arm,
            left_leg,
            right_leg
        ]:
            limb.rotation.x = lerp(
                limb.rotation.x,
                0.0,
                min(delta * 8, 1.0)
            )

    player.move_and_slide()

    if player.global_position.y < -3:
        if route_active:
            _return_to_checkpoint()
        else:
            player.global_position = PLAYER_SPAWN
            player.velocity = Vector3.ZERO


func _jump() -> void:
    if (
        on_island
        and not bag_open
        and not profile_open
    ):
        jump_requested = true
        jump_buffer = 0.18


func _set_run() -> void:
    running = true
    _update_mode_buttons()


func _set_walk() -> void:
    running = false
    _update_mode_buttons()


func _update_mode_buttons() -> void:
    if run_button == null or walk_button == null:
        return

    if running:
        run_button.modulate = Color(0.6, 1.0, 0.7)
        walk_button.modulate = Color.WHITE
    else:
        run_button.modulate = Color.WHITE
        walk_button.modulate = Color(0.6, 1.0, 0.7)


func _move_ship(delta: float) -> void:
    var throttle = -joystick.y

    if throttle > 0.05:
        ship_speed = move_toward(
            ship_speed,
            throttle * 12.0,
            5.0 * delta
        )

    elif throttle < -0.05:
        ship_speed = move_toward(
            ship_speed,
            throttle * 4.0,
            7.0 * delta
        )

    else:
        ship_speed = move_toward(
            ship_speed,
            0.0,
            3.0 * delta
        )

    if abs(ship_speed) > 0.2:
        ship.rotate_y(
            -joystick.x * 1.8 * delta
        )

    ship.velocity = (
        -ship.global_basis.z * ship_speed
    )

    ship.velocity.y = 0
    ship.move_and_slide()

    if ship.get_slide_collision_count() > 0:
        ship_speed = 0.0

    ship.position.y = (
        -0.35
        + sin(
            Time.get_ticks_msec() * 0.0018
        ) * 0.12
    )

    ship.position.x = clamp(
        ship.position.x,
        -340.0,
        340.0
    )

    ship.position.z = clamp(
        ship.position.z,
        -340.0,
        340.0
    )

    speed_label.text = "Kecepatan: %d" % int(
        abs(ship_speed) * 10
    )


# ======================================
# KAMERA
# ======================================

func _camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(8, 5, 124)
    camera.far = 800

    add_child(camera)
    camera.current = true


func _camera_follow(delta: float) -> void:
    if camera == null:
        return

    var target: Node3D = ship
    var distance = 13.0

    if on_island:
        target = player

        zoom_distance = lerp(
            zoom_distance,
            target_zoom,
            min(delta * 10, 1.0)
        )

        distance = zoom_distance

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
        + Vector3.UP
    )

    var desired = camera.global_position.lerp(
        focus + offset,
        min(delta * 7, 1.0)
    )

    var query = PhysicsRayQueryParameters3D.create(
        focus,
        desired
    )

    query.exclude = [
        player.get_rid(),
        ship.get_rid()
    ]

    var hit = (
        get_world_3d()
        .direct_space_state
        .intersect_ray(query)
    )

    if not hit.is_empty():
        desired = (
            hit.position
            + hit.normal * 0.35
        )

    if (
        on_island
        and player.global_position.y < 2.0
    ):
        desired.y = max(
            desired.y,
            0.85
        )

    camera.global_position = desired

    if desired.distance_to(focus) > 0.1:
        camera.look_at(
            focus,
            Vector3.UP
        )


# ======================================
# PETI
# ======================================

func _chest() -> void:
    # Peti pertama di desa.
    chest = _make_chest(
        Vector3(-4, 0.5, -20),
        Color(0.58, 0.32, 0.08)
    )

    # Peti kedua di puncak gunung.
    summit_chest = _make_chest(
        MOUNTAIN_CENTER
        + Vector3(1.8, MOUNTAIN_HEIGHT + 0.6, 0),
        Color(0.85, 0.62, 0.12)
    )


func _make_chest(
    position_value: Vector3,
    lid_color: Color
) -> Node3D:
    var c = Node3D.new()
    c.position = position_value

    add_child(c)

    _box(
        c,
        Vector3(0, 0.4, 0),
        Vector3(1.8, 0.8, 1.2),
        Color(0.35, 0.17, 0.06)
    )

    _box(
        c,
        Vector3(0, 0.9, 0),
        Vector3(1.9, 0.25, 1.3),
        lid_color
    )

    _box(
        c,
        Vector3(0, 0.6, 0.65),
        Vector3(0.25, 0.35, 0.1),
        Color(0.95, 0.72, 0.12)
    )

    return c


func _open_chest() -> void:
    if not on_island:
        return

    if (
        not chest_opened
        and _distance(
            player.global_position,
            chest.global_position
        ) < 3.0
    ):
        chest_opened = true
        egg_count += 1
        chest.scale.y = 0.75

        _add_exp(50)
        _update_bag()
        _update_inventory()

        _status(
            "Kamu mendapatkan Telur Common! +50 EXP"
        )

        return

    if (
        not summit_chest_opened
        and _distance(
            player.global_position,
            summit_chest.global_position
        ) < 3.5
    ):
        if not _mountain_route_complete():
            _status(
                "Selesaikan jalur pendakian dahulu!"
            )
            return

        summit_chest_opened = true
        egg_count += 1
        summit_chest.scale.y = 0.75

        _add_exp(100)
        _update_bag()
        _update_inventory()

        _status(
            "Peti puncak ditemukan! Telur Common +100 EXP"
        )


# ======================================
# INPUT SENTUH
# ======================================

func _input(event: InputEvent) -> void:
    if bag_open or profile_open:
        return

    var screen = (
        get_viewport()
        .get_visible_rect()
        .size
    )

    if event is InputEventScreenTouch:
        if event.pressed:
            if on_island:
                if (
                    run_button.visible
                    and run_button.get_global_rect().has_point(
                        event.position
                    )
                ):
                    _set_run()
                    get_viewport().set_input_as_handled()
                    return

                if (
                    walk_button.visible
                    and walk_button.get_global_rect().has_point(
                        event.position
                    )
                ):
                    _set_walk()
                    get_viewport().set_input_as_handled()
                    return

                if (
                    jump_button.visible
                    and jump_button.get_global_rect().has_point(
                        event.position
                    )
                ):
                    _jump()
                    get_viewport().set_input_as_handled()
                    return

            if _touch_button(event.position):
                return

            if event.position.x < screen.x * 0.45:
                if joy_touch == -1:
                    joy_touch = event.index
                    joy_center = event.position
            else:
                camera_touches[event.index] = event.position

        else:
            if event.index == joy_touch:
                joy_touch = -1
                joystick = Vector2.ZERO

            camera_touches.erase(event.index)

    elif event is InputEventMouseButton:
        if (
            event.button_index == MOUSE_BUTTON_LEFT
            and event.pressed
            and on_island
        ):
            if run_button.get_global_rect().has_point(
                event.position
            ):
                _set_run()
                get_viewport().set_input_as_handled()

            elif walk_button.get_global_rect().has_point(
                event.position
            ):
                _set_walk()
                get_viewport().set_input_as_handled()

            elif jump_button.get_global_rect().has_point(
                event.position
            ):
                _jump()
                get_viewport().set_input_as_handled()

    elif event is InputEventScreenDrag:
        if event.index == joy_touch:
            joystick = (
                event.position - joy_center
            ).limit_length(75.0) / 75.0

        elif camera_touches.has(event.index):
            if (
                camera_touches.size() >= 2
                and on_island
            ):
                var keys = camera_touches.keys()

                var old_distance = (
                    camera_touches[keys[0]]
                    .distance_to(
                        camera_touches[keys[1]]
                    )
                )

                camera_touches[event.index] = event.position

                var new_distance = (
                    camera_touches[keys[0]]
                    .distance_to(
                        camera_touches[keys[1]]
                    )
                )

                target_zoom = clamp(
                    target_zoom
                    - (new_distance - old_distance) * 0.025,
                    2.5,
                    12.0
                )

            else:
                camera_touches[event.index] = event.position

                camera_yaw -= event.relative.x * 0.005

                camera_pitch = clamp(
                    camera_pitch
                    - event.relative.y * 0.004,
                    -0.9,
                    0.65
                )


# ======================================
# TAMPILAN UI
# ======================================

func _ui() -> void:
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
    status_label.size = Vector2(650, 45)

    status_label.add_theme_font_size_override(
        "font_size",
        23
    )

    ui.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(20, 75)
    inventory_label.text = "Tas telur: 0"

    ui.add_child(inventory_label)

    speed_label = Label.new()
    speed_label.position = Vector2(20, 110)
    speed_label.text = "Kecepatan: 0"

    ui.add_child(speed_label)

    board_button = _button(
        "TURUN KAPAL",
        Vector2(180, 65)
    )

    board_button.pressed.connect(
        _toggle_player
    )

    chest_button = _button(
        "BUKA PETI",
        Vector2(160, 65)
    )

    chest_button.pressed.connect(
        _open_chest
    )

    run_button = _round_button(
        "»",
        Color(0.15, 0.55, 0.35, 0.82),
        64
    )

    run_button.mouse_filter = (
        Control.MOUSE_FILTER_IGNORE
    )

    walk_button = _round_button(
        "♟",
        Color(0.20, 0.40, 0.60, 0.82),
        60
    )

    walk_button.mouse_filter = (
        Control.MOUSE_FILTER_IGNORE
    )

    jump_button = _round_button(
        "↑",
        Color(0.12, 0.40, 0.65, 0.85),
        78
    )

    jump_button.mouse_filter = (
        Control.MOUSE_FILTER_IGNORE
    )

    run_button.visible = false
    walk_button.visible = false
    jump_button.visible = false

    bag_button = _button(
        "TAS",
        Vector2(110, 55)
    )

    bag_button.pressed.connect(
        _toggle_bag
    )

    _create_profile()

    bag_panel = Panel.new()
    bag_panel.size = Vector2(520, 340)

    ui.add_child(bag_panel)

    var panel_style = StyleBoxFlat.new()

    panel_style.bg_color = Color(
        0.06,
        0.16,
        0.24,
        0.96
    )

    panel_style.set_corner_radius_all(20)
    panel_style.set_border_width_all(2)
    panel_style.border_color = Color(
        0.35,
        0.75,
        0.95
    )

    bag_panel.add_theme_stylebox_override(
        "panel",
        panel_style
    )

    var heading = Label.new()
    heading.text = "TAS INVENTORY"
    heading.position = Vector2(25, 20)

    heading.add_theme_font_size_override(
        "font_size",
        30
    )

    bag_panel.add_child(heading)

    bag_content = Label.new()
    bag_content.position = Vector2(30, 90)
    bag_content.size = Vector2(460, 140)

    bag_panel.add_child(bag_content)

    var close_button = Button.new()
    close_button.text = "TUTUP TAS"
    close_button.position = Vector2(140, 260)
    close_button.size = Vector2(240, 55)

    close_button.pressed.connect(
        _toggle_bag
    )

    bag_panel.add_child(close_button)

    bag_panel.visible = false

    if chest_opened:
        chest.scale.y = 0.75

    if summit_chest_opened:
        summit_chest.scale.y = 0.75

    _update_inventory()
    _update_bag()
    _update_mode_buttons()

    last_screen = (
        get_viewport()
        .get_visible_rect()
        .size
    )

    _layout_ui()


func _button(
    label_text: String,
    button_size: Vector2
) -> Button:
    var b = Button.new()
    b.text = label_text
    b.size = button_size

    b.add_theme_font_size_override(
        "font_size",
        18
    )

    var normal = StyleBoxFlat.new()

    normal.bg_color = Color(
        0.06,
        0.25,
        0.35,
        0.85
    )

    normal.border_color = Color(
        0.4,
        0.85,
        1.0
    )

    normal.set_border_width_all(2)
    normal.set_corner_radius_all(16)

    var pressed: StyleBoxFlat = (
        normal.duplicate() as StyleBoxFlat
    )

    pressed.bg_color = Color(
        0.1,
        0.6,
        0.8,
        0.95
    )

    b.add_theme_stylebox_override(
        "normal",
        normal
    )

    b.add_theme_stylebox_override(
        "hover",
        normal
    )

    b.add_theme_stylebox_override(
        "pressed",
        pressed
    )

    b.add_theme_stylebox_override(
        "focus",
        StyleBoxEmpty.new()
    )

    ui.add_child(b)

    return b


func _round_button(
    symbol: String,
    color: Color,
    diameter: float
) -> Button:
    var b = Button.new()

    b.text = symbol
    b.size = Vector2(
        diameter,
        diameter
    )

    b.add_theme_font_size_override(
        "font_size",
        30
    )

    b.add_theme_color_override(
        "font_color",
        Color.WHITE
    )

    var normal = StyleBoxFlat.new()

    normal.bg_color = color
    normal.border_color = Color(
        1,
        1,
        1,
        0.75
    )

    normal.set_border_width_all(2)

    normal.set_corner_radius_all(
        int(diameter / 2.0)
    )

    var pressed: StyleBoxFlat = (
        normal.duplicate() as StyleBoxFlat
    )

    pressed.bg_color = color.lightened(0.2)
    pressed.border_color = Color.WHITE
    pressed.set_border_width_all(4)

    b.add_theme_stylebox_override(
        "normal",
        normal
    )

    b.add_theme_stylebox_override(
        "hover",
        normal
    )

    b.add_theme_stylebox_override(
        "pressed",
        pressed
    )

    b.add_theme_stylebox_override(
        "focus",
        StyleBoxEmpty.new()
    )

    ui.add_child(b)

    return b


func _layout_ui() -> void:
    var screen = (
        get_viewport()
        .get_visible_rect()
        .size
    )

    var w = screen.x
    var h = screen.y

    bag_button.position = Vector2(
        w - 125,
        20
    )

    profile_button.position = Vector2(
        w - 245,
        20
    )

    jump_button.position = Vector2(
        w - 92,
        h - 92
    )

    run_button.position = Vector2(
        w - 172,
        h - 88
    )

    walk_button.position = Vector2(
        w - 170,
        h - 160
    )

    board_button.position = Vector2(
        w - 310,
        h - 245
    )

    chest_button.position = Vector2(
        w - 300,
        h - 245
    )

    bag_panel.position = (
        screen - bag_panel.size
    ) * 0.5

    profile_panel.position = (
        screen - profile_panel.size
    ) * 0.5


func _draw_joystick() -> void:
    if bag_open or profile_open:
        return

    var center = Vector2(
        120,
        ui.size.y - 120
    )

    if joy_touch != -1:
        center = joy_center

    ui.draw_circle(
        center,
        75,
        Color(0.02, 0.15, 0.22, 0.45)
    )

    ui.draw_arc(
        center,
        75,
        0,
        TAU,
        48,
        Color(0.5, 0.85, 1.0),
        3
    )

    ui.draw_circle(
        center + joystick * 75,
        30,
        Color(0.25, 0.75, 1.0, 0.85)
    )


func _touch_button(p: Vector2) -> bool:
    for b in [
        board_button,
        chest_button,
        run_button,
        walk_button,
        jump_button,
        bag_button,
        profile_button
    ]:
        if b.visible:
            if b.get_global_rect().has_point(p):
                return true

    return false


func _distance(
    a: Vector3,
    b: Vector3
) -> float:
    return Vector2(
        a.x,
        a.z
    ).distance_to(
        Vector2(b.x, b.z)
    )


# ======================================
# INTERAKSI
# ======================================

func _interactions() -> void:
    if board_button == null:
        return

    if on_island:
        board_button.text = "NAIK KAPAL"

        board_button.visible = (
            _distance(
                player.global_position,
                ship.global_position
            ) < 7
        )

        run_button.visible = true
        walk_button.visible = true
        jump_button.visible = true

        var mountain_distance = _distance(
            player.global_position,
            MOUNTAIN_CENTER
        )

        if (
            mountain_distance < 5
            and player.position.y > 30
            and _mountain_route_complete()
        ):
            if not summit_chest_opened:
                status_label.text = (
                    "Kamu mencapai puncak! Buka peti!"
                )

    else:
        board_button.text = "TURUN KAPAL"

        board_button.visible = (
            _distance(
                ship.global_position,
                DOCK_POINT
            ) < 8
        )

        run_button.visible = false
        walk_button.visible = false
        jump_button.visible = false

    var near_first_chest = (
        not chest_opened
        and _distance(
            player.global_position,
            chest.global_position
        ) < 3
    )

    var near_summit_chest = (
        not summit_chest_opened
        and _distance(
            player.global_position,
            summit_chest.global_position
        ) < 3.5
        and _mountain_route_complete()
    )

    chest_button.visible = (
        on_island
        and (
            near_first_chest
            or near_summit_chest
        )
    )

    speed_label.visible = not on_island


func _toggle_player() -> void:
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()

    jump_requested = false
    jump_buffer = 0.0

    on_island = not on_island
    player.visible = on_island

    if on_island:
        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO

        target_zoom = 6.0
        zoom_distance = 6.0

        _status(
            "Jelajahi desa, hutan, gunung dan gua!"
        )

    else:
        ship_speed = 0.0

        route_active = false
        route_progress = 0
        route_highest = 0
        route_checkpoint = 0

        _status("Kamu kembali ke kapal.")


func _toggle_bag() -> void:
    if profile_open:
        return

    bag_open = not bag_open
    bag_panel.visible = bag_open

    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()

    jump_requested = false
    jump_buffer = 0.0

    if bag_open:
        _update_bag()


func _update_bag() -> void:
    if bag_content == null:
        return

    if egg_count == 0:
        bag_content.text = (
            "Tas masih kosong.\n"
            + "Cari peti telur di pulau!"
        )

    else:
        bag_content.text = (
            "TELUR COMMON\n"
            + "Jumlah: %d\n" % egg_count
            + "Kekuatan: Angin"
        )


func _update_inventory() -> void:
    if inventory_label == null:
        return

    inventory_label.text = (
        "Tas telur: %d" % egg_count
    )


func _status(message: String) -> void:
    if status_label != null:
        status_label.text = message


# ======================================
# PROFIL PEMAIN
# ======================================

func _create_profile() -> void:
    profile_button = _button(
        "PROFIL",
        Vector2(110, 55)
    )

    profile_button.pressed.connect(
        _toggle_profile
    )

    profile_panel = Panel.new()
    profile_panel.size = Vector2(420, 300)
    profile_panel.visible = false

    ui.add_child(profile_panel)

    var style = StyleBoxFlat.new()

    style.bg_color = Color(
        0.06,
        0.16,
        0.24,
        0.97
    )

    style.border_color = Color(
        0.35,
        0.75,
        0.95
    )

    style.set_border_width_all(2)
    style.set_corner_radius_all(20)

    profile_panel.add_theme_stylebox_override(
        "panel",
        style
    )

    var heading = Label.new()
    heading.text = "PROFIL PEMAIN"
    heading.position = Vector2(25, 15)

    heading.add_theme_font_size_override(
        "font_size",
        26
    )

    profile_panel.add_child(heading)

    profile_name_input = LineEdit.new()
    profile_name_input.position = Vector2(25, 60)
    profile_name_input.size = Vector2(370, 45)
    profile_name_input.max_length = 20

    profile_name_input.placeholder_text = (
        "Masukkan nama"
    )

    profile_panel.add_child(
        profile_name_input
    )

    profile_info = Label.new()
    profile_info.position = Vector2(25, 120)
    profile_info.size = Vector2(370, 70)

    profile_panel.add_child(profile_info)

    var save_button = Button.new()
    save_button.text = "SIMPAN NAMA"
    save_button.position = Vector2(25, 220)
    save_button.size = Vector2(170, 50)

    save_button.pressed.connect(
        _save_profile_name
    )

    profile_panel.add_child(save_button)

    var close_button = Button.new()
    close_button.text = "TUTUP"
    close_button.position = Vector2(225, 220)
    close_button.size = Vector2(170, 50)

    close_button.pressed.connect(
        _toggle_profile
    )

    profile_panel.add_child(close_button)

    profile_panel.position = (
        get_viewport().get_visible_rect().size
        - profile_panel.size
    ) * 0.5


func _toggle_profile() -> void:
    if bag_open:
        return

    profile_open = not profile_open
    profile_panel.visible = profile_open

    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    jump_buffer = 0.0

    if profile_open:
        profile_panel.position = (
            get_viewport().get_visible_rect().size
            - profile_panel.size
        ) * 0.5

        profile_name_input.text = player_name

        _refresh_profile()

    else:
        profile_name_input.release_focus()


func _refresh_profile() -> void:
    if profile_info != null:
        profile_info.text = (
            "Level: %d\n"
            + "EXP: %d / %d\n"
            + "Telur Common: %d"
        ) % [
            player_level,
            player_exp,
            player_level * 100,
            egg_count
        ]


func _save_profile_name() -> void:
    var entered_name = (
        profile_name_input.text.strip_edges()
    )

    if entered_name.is_empty():
        player_name = "Petualang"
    else:
        player_name = entered_name

    profile_name_input.text = player_name
    profile_name_input.release_focus()

    _save_progress()
    _refresh_profile()

    _status(
        "Nama tersimpan: " + player_name
    )


func _add_exp(amount: int) -> void:
    player_exp += amount

    while player_exp >= player_level * 100:
        player_exp -= player_level * 100
        player_level += 1

    _save_progress()
    _refresh_profile()


# ======================================
# PENYIMPANAN PROGRES
# ======================================

func _save_progress() -> void:
    var cfg = ConfigFile.new()

    cfg.set_value(
        "profile",
        "name",
        player_name
    )

    cfg.set_value(
        "profile",
        "level",
        player_level
    )

    cfg.set_value(
        "profile",
        "exp",
        player_exp
    )

    cfg.set_value(
        "inventory",
        "eggs",
        egg_count
    )

    cfg.set_value(
        "inventory",
        "chest_opened",
        chest_opened
    )

    cfg.set_value(
        "inventory",
        "summit_chest_opened",
        summit_chest_opened
    )

    var err = cfg.save(SAVE_PATH)

    if err != OK:
        push_warning(
            "Gagal menyimpan progres: %s" % err
        )


func _load_progress() -> void:
    var cfg = ConfigFile.new()

    if cfg.load(SAVE_PATH) != OK:
        return

    player_name = str(
        cfg.get_value(
            "profile",
            "name",
            "Petualang"
        )
    )

    player_level = max(
        1,
        int(
            cfg.get_value(
                "profile",
                "level",
                1
            )
        )
    )

    player_exp = max(
        0,
        int(
            cfg.get_value(
                "profile",
                "exp",
                0
            )
        )
    )

    egg_count = max(
        0,
        int(
            cfg.get_value(
                "inventory",
                "eggs",
                0
            )
        )
    )

    chest_opened = bool(
        cfg.get_value(
            "inventory",
            "chest_opened",
            false
        )
    )

    summit_chest_opened = bool(
        cfg.get_value(
            "inventory",
            "summit_chest_opened",
            false
        )
    )