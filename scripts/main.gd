extends Node3D

# OCEAN EGG ADVENTURE 0.6.2
# Pulau besar, pendakian spiral, rumput,
# dermaga di pinggir laut dan puncak alami.

var player
var ship
var camera
var ui

var status_label
var inventory_label
var level_label
var profile_panel
var bag_panel
var name_input
var interact_button
var run_button

var player_name = "Petualang"
var level = 1
var exp_points = 0
var coins = 0
var eggs = 0

var walking_speed = 5.0
var running_speed = 9.0
var current_speed = 5.0
var jumping = false

var move_axis = Vector2.ZERO
var jump_requested = false
var running = false
var driving = false

var camera_yaw = 0.0
var camera_pitch = 0.55
var camera_distance = 12.0

var mountain_center = Vector3(60, 0, -65)
var mountain_radius = 65.0
var mountain_height = 42.0

var route_points = []
var route_index = 0
var route_complete = false

var chests = []
var opened_chests = []

var island_centers = [
    Vector3(0, 0, -25),
    Vector3(400, 0, -100),
    Vector3(-400, 0, -100)
]

var island_radius = 155.0

func _ready():
    _load_profile()
    _build_world()
    _build_player()
    _build_camera()
    _build_ui()
    _update_ui()


func _material(color):
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.95
    return mat


func _box(parent, pos, size, color, collision = true):
    var instance = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.material_override = _material(color)

    if collision:
        var body = StaticBody3D.new()
        parent.add_child(body)
        body.position = pos
        body.add_child(instance)

        var shape = CollisionShape3D.new()
        var box_shape = BoxShape3D.new()
        box_shape.size = size
        shape.shape = box_shape
        body.add_child(shape)

        return body

    parent.add_child(instance)
    instance.position = pos
    return instance


func _cylinder(parent, pos, radius, height, color, collision = true):
    var mesh = CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 64

    var visual = MeshInstance3D.new()
    visual.mesh = mesh
    visual.material_override = _material(color)

    if collision:
        var body = StaticBody3D.new()
        parent.add_child(body)
        body.position = pos
        body.add_child(visual)

        var collision_shape = CollisionShape3D.new()
        var cylinder_shape = CylinderShape3D.new()
        cylinder_shape.radius = radius
        cylinder_shape.height = height
        collision_shape.shape = cylinder_shape
        body.add_child(collision_shape)

        return body

    parent.add_child(visual)
    visual.position = pos
    return visual


func _sphere(parent, pos, radius, color):
    var visual = MeshInstance3D.new()
    var mesh = SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 12
    mesh.rings = 6

    visual.mesh = mesh
    visual.material_override = _material(color)
    visual.position = pos
    parent.add_child(visual)

    return visual


func _build_world():
    var world_environment = WorldEnvironment.new()
    var environment = Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.47, 0.75, 0.95)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.85, 0.90, 1.0)
    environment.ambient_light_energy = 0.9
    world_environment.environment = environment
    add_child(world_environment)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -35, 0)
    sun.light_energy = 2.0
    sun.shadow_enabled = true
    add_child(sun)

    # Laut luas
    _box(
        self,
        Vector3(0, -5, 0),
        Vector3(1600, 5, 1600),
        Color(0.05, 0.48, 0.72)
    )

    # Tiga pulau besar
    for i in range(island_centers.size()):
        _build_island(island_centers[i], i)

    _build_mountain()
    _build_route()
    _build_cave()
    _build_village()
    _build_dock()
    _build_ship()

    # Peti pertama di pulau utama
    _create_chest(
        Vector3(-25, 1, 5),
        1
    )

    # Peti kedua di puncak
    var summit = route_points.back()
    _create_chest(
        summit + Vector3(0, 1, 0),
        2
    )


func _build_island(center, index):
    # Lapisan tanah
    _cylinder(
        self,
        center + Vector3(0, -2.5, 0),
        island_radius,
        5.0,
        Color(0.43, 0.27, 0.13)
    )

    # Permukaan rumput
    _cylinder(
        self,
        center + Vector3(0, 0, 0),
        island_radius - 2.0,
        0.8,
        Color(0.29, 0.62, 0.23)
    )

    # Pantai pasir mengelilingi pulau
    _cylinder(
        self,
        center + Vector3(0, -0.5, 0),
        island_radius + 4.0,
        0.7,
        Color(0.85, 0.75, 0.49)
    )

    _add_vegetation(center, index)


func _add_vegetation(center, index):
    var rng = RandomNumberGenerator.new()
    rng.seed = 6200 + index

    # Pohon
    for i in range(150):
        var angle = rng.randf_range(0, TAU)
        var radius = sqrt(rng.randf()) * (island_radius - 12.0)

        var pos = center + Vector3(
            cos(angle) * radius,
            0,
            sin(angle) * radius
        )

        if index == 0:
            # Pohon tidak masuk ke gunung
            if Vector2(
                pos.x - mountain_center.x,
                pos.z - mountain_center.z
            ).length() < mountain_radius + 8.0:
                continue

            # Area desa dan dermaga
            if pos.distance_to(Vector3(0, 0, 35)) < 30.0:
                continue

            if pos.z > 95.0 and abs(pos.x) < 30.0:
                continue

        _create_tree(pos, rng)

    # Rumput
    for i in range(950):
        var angle = rng.randf_range(0, TAU)
        var radius = sqrt(rng.randf()) * (island_radius - 10.0)

        var pos = center + Vector3(
            cos(angle) * radius,
            0.5,
            sin(angle) * radius
        )

        if index == 0:
            var mountain_distance = Vector2(
                pos.x - mountain_center.x,
                pos.z - mountain_center.z
            ).length()

            # Rumput tidak menembus jalan gunung
            if mountain_distance < mountain_radius + 3.0:
                continue

            # Kosongkan jalan desa
            if abs(pos.x) < 8.0 and pos.z > 0.0:
                continue

        _create_grass(pos, rng)


func _create_tree(pos, rng):
    var height = rng.randf_range(4.0, 6.5)

    _cylinder(
        self,
        pos + Vector3(0, height * 0.5, 0),
        0.35,
        height,
        Color(0.34, 0.20, 0.08),
        false
    )

    _sphere(
        self,
        pos + Vector3(0, height + 0.8, 0),
        height * 0.55,
        Color(0.12, rng.randf_range(0.42, 0.58), 0.13)
    )

    _sphere(
        self,
        pos + Vector3(-1.1, height, 0),
        height * 0.38,
        Color(0.18, 0.58, 0.16)
    )

    _sphere(
        self,
        pos + Vector3(1.1, height, 0),
        height * 0.38,
        Color(0.15, 0.53, 0.12)
    )


func _create_grass(pos, rng):
    var height = rng.randf_range(0.35, 0.85)
    var green = rng.randf_range(0.35, 0.65)

    var blade1 = _box(
        self,
        pos,
        Vector3(0.07, height, 0.07),
        Color(0.18, green, 0.12),
        false
    )
    blade1.rotation_degrees.z = rng.randf_range(-18, 18)

    var blade2 = _box(
        self,
        pos + Vector3(0.15, 0, 0.05),
        Vector3(0.07, height * 0.8, 0.07),
        Color(0.22, green, 0.14),
        false
    )
    blade2.rotation_degrees.z = rng.randf_range(-18, 18)


func _mountain_surface_height(radius):
    var effective_radius = max(radius, 10.0)
    var factor = max(
        0.0,
        1.0 - effective_radius / mountain_radius
    )

    return pow(factor, 1.3) * mountain_height


func _mountain_point(radius, angle):
    return mountain_center + Vector3(
        cos(angle) * radius,
        _mountain_surface_height(radius),
        sin(angle) * radius
    )


func _top_triangle(st, a, b, c):
    var normal = (b - a).cross(c - a).normalized()

    if normal.y < 0:
        var temp = b
        b = c
        c = temp
        normal = (b - a).cross(c - a).normalized()

    st.set_normal(normal)
    st.set_uv(Vector2(a.x, a.z) * 0.1)
    st.add_vertex(a)

    st.set_normal(normal)
    st.set_uv(Vector2(b.x, b.z) * 0.1)
    st.add_vertex(b)

    st.set_normal(normal)
    st.set_uv(Vector2(c.x, c.z) * 0.1)
    st.add_vertex(c)


func _finish_terrain(st, color):
    var mesh = st.commit()

    var visual = MeshInstance3D.new()
    visual.mesh = mesh
    visual.material_override = _material(color)
    add_child(visual)

    var body = StaticBody3D.new()
    add_child(body)

    var shape = ConcavePolygonShape3D.new()
    shape.set_faces(mesh.get_faces())
    shape.backface_collision = true

    var collision = CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)

    return visual


func _build_mountain():
    var st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    var rings = 32
    var segments = 96

    for ring in range(rings):
        var r1 = mountain_radius * ring / rings
        var r2 = mountain_radius * (ring + 1) / rings

        for segment in range(segments):
            var a1 = TAU * segment / segments
            var a2 = TAU * (segment + 1) / segments

            var p1 = _mountain_point(r1, a1)
            var p2 = _mountain_point(r2, a1)
            var p3 = _mountain_point(r2, a2)
            var p4 = _mountain_point(r1, a2)

            _top_triangle(st, p1, p2, p3)
            _top_triangle(st, p1, p3, p4)

    _finish_terrain(
        st,
        Color(0.40, 0.47, 0.23)
    )


func _build_route():
    route_points.clear()

    var count = 150
    var turns = 2.7

    for i in range(count + 1):
        var t = float(i) / count

        var radius = lerp(53.0, 10.0, t)
        var angle = PI * 0.5 - TAU * turns * t

        var point = _mountain_point(radius, angle)
        point.y += 0.22

        route_points.append(point)

    # Jalan tanah spiral selebar 12 unit
    var st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    for i in range(route_points.size() - 1):
        var a = route_points[i]
        var b = route_points[i + 1]

        var direction = (b - a).normalized()
        var side = Vector3(
            -direction.z,
            0,
            direction.x
        ).normalized() * 6.0

        var p1 = a - side
        var p2 = a + side
        var p3 = b + side
        var p4 = b - side

        _top_triangle(st, p1, p2, p3)
        _top_triangle(st, p1, p3, p4)

    _finish_terrain(
        st,
        Color(0.55, 0.35, 0.17)
    )

    # Papan penunjuk arah
    for i in range(0, route_points.size(), 25):
        _create_route_sign(route_points[i])

    # Bendera di puncak, tanpa kotak
    var summit = route_points.back()

    _cylinder(
        self,
        summit + Vector3(0, 2.5, 0),
        0.12,
        5.0,
        Color(0.30, 0.20, 0.10),
        false
    )

    _box(
        self,
        summit + Vector3(0.9, 4.2, 0),
        Vector3(1.8, 1.0, 0.08),
        Color(0.95, 0.15, 0.10),
        false
    )


func _create_route_sign(pos):
    _cylinder(
        self,
        pos + Vector3(5, 1.2, 0),
        0.12,
        2.4,
        Color(0.35, 0.22, 0.10),
        false
    )

    _box(
        self,
        pos + Vector3(5, 2.3, 0),
        Vector3(1.4, 0.6, 0.15),
        Color(0.95, 0.82, 0.35),
        false
    )


func _build_cave():
    # Gua sederhana dengan bagian dalam yang dapat dimasuki.
    var center = Vector3(-42, 0, -55)

    _box(
        self,
        center + Vector3(-4, 2, 0),
        Vector3(2, 4, 12),
        Color(0.35, 0.35, 0.36)
    )

    _box(
        self,
        center + Vector3(4, 2, 0),
        Vector3(2, 4, 12),
        Color(0.35, 0.35, 0.36)
    )

    _box(
        self,
        center + Vector3(0, 4.5, 0),
        Vector3(10, 2, 12),
        Color(0.32, 0.32, 0.33)
    )

    _box(
        self,
        center + Vector3(0, 2, -6),
        Vector3(10, 4, 2),
        Color(0.25, 0.25, 0.26)
    )

    _box(
        self,
        center + Vector3(0, 0.5, 0),
        Vector3(8, 0.3, 10),
        Color(0.25, 0.23, 0.20)
    )


func _build_village():
    _create_house(Vector3(-12, 0, 35))
    _create_house(Vector3(12, 0, 35))
    _create_house(Vector3(-12, 0, 60))

    # Jalan utama desa
    _box(
        self,
        Vector3(0, 0.55, 65),
        Vector3(8, 0.15, 70),
        Color(0.60, 0.42, 0.24)
    )


func _create_house(pos):
    _box(
        self,
        pos + Vector3(0, 2, 0),
        Vector3(8, 4, 8),
        Color(0.87, 0.72, 0.48)
    )

    var roof = _box(
        self,
        pos + Vector3(0, 5, 0),
        Vector3(10, 1.5, 10),
        Color(0.65, 0.20, 0.12)
    )

    roof.rotation_degrees.z = 0

    # Pintu
    _box(
        self,
        pos + Vector3(0, 1.4, 4.05),
        Vector3(2, 2.8, 0.15),
        Color(0.32, 0.18, 0.08),
        false
    )


func _build_dock():
    # Tepi pulau utama:
    # -25 + 155 = 130.
    # Dermaga membentang dari darat menuju laut.

    _box(
        self,
        Vector3(0, 0.5, 143),
        Vector3(10, 0.8, 34),
        Color(0.48, 0.28, 0.12)
    )

    for x in [-4.0, 4.0]:
        for z in [132.0, 143.0, 154.0]:
            _cylinder(
                self,
                Vector3(x, -1, z),
                0.4,
                5,
                Color(0.38, 0.22, 0.09)
            )

    # Papan dermaga
    for z in range(128, 160, 2):
        _box(
            self,
            Vector3(0, 0.95, z),
            Vector3(10, 0.12, 0.15),
            Color(0.30, 0.18, 0.08),
            false
        )


func _build_ship():
    ship = CharacterBody3D.new()
    ship.name = "Kapal"
    ship.position = Vector3(14, 0.4, 153)
    add_child(ship)

    # Lambung kapal
    _box(
        ship,
        Vector3(0, 0.8, 0),
        Vector3(8, 2.5, 17),
        Color(0.43, 0.24, 0.10),
        false
    )

    # Geladak
    _box(
        ship,
        Vector3(0, 2.1, 0),
        Vector3(8.2, 0.5, 17),
        Color(0.65, 0.43, 0.20),
        false
    )

    # Kabin
    _box(
        ship,
        Vector3(0, 3.7, -3),
        Vector3(6, 3, 6),
        Color(0.88, 0.78, 0.58),
        false
    )

    _box(
        ship,
        Vector3(0, 5.5, -3),
        Vector3(7, 0.7, 7),
        Color(0.62, 0.18, 0.12),
        false
    )

    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()
    shape.size = Vector3(8, 3, 17)
    collision.shape = shape
    collision.position = Vector3(0, 1.2, 0)
    ship.add_child(collision)


func _build_player():
    player = CharacterBody3D.new()
    player.name = "Pemain"
    player.position = Vector3(0, 2, 115)
    add_child(player)

    var collision = CollisionShape3D.new()
    var shape = CapsuleShape3D.new()
    shape.radius = 0.45
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    player.add_child(collision)

    # Badan karakter
    _box(
        player,
        Vector3(0, 1.15, 0),
        Vector3(0.8, 1.0, 0.45),
        Color(0.15, 0.45, 0.90),
        false
    )

    # Kepala
    _sphere(
        player,
        Vector3(0, 2.0, 0),
        0.42,
        Color(1.0, 0.75, 0.50)
    )

    # Kaki
    _box(
        player,
        Vector3(-0.22, 0.35, 0),
        Vector3(0.3, 0.7, 0.35),
        Color(0.20, 0.20, 0.25),
        false
    )

    _box(
        player,
        Vector3(0.22, 0.35, 0),
        Vector3(0.3, 0.7, 0.35),
        Color(0.20, 0.20, 0.25),
        false
    )


func _build_camera():
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 70
    camera.near = 0.1
    camera.far = 2000
    add_child(camera)


func _physics_process(delta):
    if player == null:
        return

    if driving:
        _update_ship(delta)
    else:
        _update_player(delta)

    _update_camera(delta)
    _update_interaction()


func _update_player(delta):
    var forward = -camera.global_basis.z
    forward.y = 0
    forward = forward.normalized()

    var right = camera.global_basis.x
    right.y = 0
    right = right.normalized()

    var direction = (
        right * move_axis.x +
        forward * -move_axis.y
    ).normalized()

    current_speed = walking_speed

    if running:
        current_speed = running_speed

    player.velocity.x = direction.x * current_speed
    player.velocity.z = direction.z * current_speed

    if not player.is_on_floor():
        player.velocity.y -= 25.0 * delta

    if jump_requested and player.is_on_floor():
        player.velocity.y = 9.0

    jump_requested = false

    if direction.length() > 0.1:
        player.rotation.y = atan2(
            -direction.x,
            -direction.z
        )

    player.move_and_slide()

    _check_route()

    if player.position.y < -12:
        player.position = Vector3(0, 3, 115)
        player.velocity = Vector3.ZERO


func _check_route():
    if route_complete:
        return

    var current_point = Vector2(
        player.position.x,
        player.position.z
    )

    var mountain_pos = Vector2(
        mountain_center.x,
        mountain_center.z
    )

    var distance_from_mountain = current_point.distance_to(
        mountain_pos
    )

    if distance_from_mountain > mountain_radius + 5:
        return

    if route_index < route_points.size():
        var next = route_points[route_index]

        var horizontal_distance = current_point.distance_to(
            Vector2(next.x, next.z)
        )

        if horizontal_distance < 5.5:
            route_index += 1

    # Impedimento de subir direto pela encosta.
    # Pemain yang terlalu jauh dari jalur dikembalikan
    # ke titik terakhir yang telah dilewati.
    if player.position.y > 3.0:
        var nearest_distance = 99999.0

        var first = max(0, route_index - 3)
        var last = min(
            route_points.size() - 1,
            route_index + 3
        )

        for i in range(first, last + 1):
            var point = route_points[i]
            var distance = current_point.distance_to(
                Vector2(point.x, point.z)
            )
            nearest_distance = min(nearest_distance, distance)

        if nearest_distance > 10.0:
            var safe_index = max(0, route_index - 1)
            player.position = route_points[safe_index] + Vector3.UP * 2
            player.velocity = Vector3.ZERO
            status_label.text = "Ikuti jalan pendakian!"


func _update_ship(delta):
    ship.rotate_y(-move_axis.x * 1.5 * delta)

    var forward = -ship.global_basis.z
    var speed = -move_axis.y * 18.0

    ship.velocity = forward * speed
    ship.velocity.y = 0

    ship.move_and_slide()

    # Pemain mengikuti kapal saat mengemudi.
    player.position = ship.position + Vector3(0, 4, 0)


func _update_camera(delta):
    var target = player.global_position + Vector3(0, 1.4, 0)

    if driving:
        target = ship.global_position + Vector3(0, 2, 0)

    var offset = Vector3(
        sin(camera_yaw) * cos(camera_pitch),
        sin(camera_pitch),
        cos(camera_yaw) * cos(camera_pitch)
    ) * camera_distance

    camera.global_position = camera.global_position.lerp(
        target + offset,
        min(1.0, delta * 10.0)
    )

    camera.look_at(target, Vector3.UP)


func _unhandled_input(event):
    if event is InputEventScreenDrag:
        camera_yaw -= event.relative.x * 0.006
        camera_pitch -= event.relative.y * 0.006

        camera_pitch = clamp(
            camera_pitch,
            -0.15,
            1.2
        )

    if event is InputEventMouseMotion:
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
            camera_yaw -= event.relative.x * 0.006
            camera_pitch -= event.relative.y * 0.006
            camera_pitch = clamp(camera_pitch, -0.15, 1.2)

    # Kontrol tambahan untuk pengujian di komputer
    if event is InputEventKey:
        if event.keycode == KEY_SPACE and event.pressed:
            jump_requested = true


func _process(_delta):
    # Kontrol keyboard opsional.
    var keyboard = Vector2.ZERO

    if Input.is_key_pressed(KEY_A):
        keyboard.x -= 1
    if Input.is_key_pressed(KEY_D):
        keyboard.x += 1
    if Input.is_key_pressed(KEY_W):
        keyboard.y -= 1
    if Input.is_key_pressed(KEY_S):
        keyboard.y += 1

    if keyboard != Vector2.ZERO:
        move_axis = keyboard.normalized()

    if Input.is_key_pressed(KEY_SHIFT):
        running = true


func _create_chest(pos, chest_id):
    var chest = Node3D.new()
    chest.position = pos
    chest.set_meta("id", chest_id)
    add_child(chest)

    _box(
        chest,
        Vector3(0, 0.5, 0),
        Vector3(1.8, 1, 1.2),
        Color(0.55, 0.28, 0.08)
    )

    _box(
        chest,
        Vector3(0, 1.05, 0),
        Vector3(1.9, 0.3, 1.3),
        Color(0.95, 0.68, 0.12),
        false
    )

    _box(
        chest,
        Vector3(0, 0.65, 0.62),
        Vector3(0.25, 0.35, 0.12),
        Color(1.0, 0.85, 0.20),
        false
    )

    chests.append(chest)


func _update_interaction():
    if interact_button == null:
        return

    if driving:
        interact_button.text = "TURUN"
        interact_button.visible = true
        return

    if player.position.distance_to(ship.position) < 22:
        interact_button.text = "NAIK KAPAL"
        interact_button.visible = true
        return

    for chest in chests:
        if not is_instance_valid(chest):
            continue

        if player.position.distance_to(chest.position) < 5:
            interact_button.text = "BUKA PETI"
            interact_button.visible = true
            return

    interact_button.visible = false


func _interact():
    if driving:
        driving = false
        player.position = ship.position + Vector3(10, 3, 0)
        camera_distance = 12
        status_label.text = "Turun dari kapal"
        return

    if player.position.distance_to(ship.position) < 22:
        driving = true
        camera_distance = 25
        status_label.text = "Mengemudikan kapal"
        return

    for chest in chests:
        if not is_instance_valid(chest):
            continue

        if player.position.distance_to(chest.position) < 5:
            _open_chest(chest)
            return


func _open_chest(chest):
    var chest_id = chest.get_meta("id")

    if chest_id in opened_chests:
        return

    if chest_id == 2:
        if route_index < route_points.size() - 3:
            status_label.text = "Selesaikan rute pendakian!"
            return

        route_complete = true
        coins += 150
        eggs += 3
        exp_points += 150

        status_label.text = "Puncak berhasil! +150 EXP"

    else:
        coins += 50
        eggs += 1
        exp_points += 50

        status_label.text = "Peti terbuka! +50 EXP"

    opened_chests.append(chest_id)
    chest.visible = false

    _check_level()
    _update_ui()
    _save_profile()


func _check_level():
    while exp_points >= level * 100:
        exp_points -= level * 100
        level += 1
        status_label.text = "Naik ke level " + str(level) + "!"


func _build_ui():
    var layer = CanvasLayer.new()
    add_child(layer)

    ui = Control.new()
    ui.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)

    status_label = Label.new()
    status_label.text = "Selamat datang!"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
    status_label.offset_top = 12
    status_label.offset_bottom = 45
    ui.add_child(status_label)

    level_label = Label.new()
    level_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
    level_label.offset_left = 12
    level_label.offset_top = 48
    level_label.offset_right = 250
    level_label.offset_bottom = 110
    ui.add_child(level_label)

    var profile_button = _ui_button(
        "PROFIL",
        1, 0, -220, 12, 100, 45
    )
    profile_button.pressed.connect(_toggle_profile)

    var bag_button = _ui_button(
        "TAS",
        1, 0, -110, 12, 95, 45
    )
    bag_button.pressed.connect(_toggle_bag)

    # Tombol arah
    _direction_button("▲", Vector2(0, -1), 60, -145)
    _direction_button("▼", Vector2(0, 1), 60, -55)
    _direction_button("◀", Vector2(-1, 0), 12, -100)
    _direction_button("▶", Vector2(1, 0), 108, -100)

    var jump_button = _ui_button(
        "LOMPAT",
        1, 1, -115, -145, 105, 50
    )
    jump_button.pressed.connect(
        func(): jump_requested = true
    )

    run_button = _ui_button(
        "LARI",
        1, 1, -115, -85, 105, 50
    )
    run_button.pressed.connect(_toggle_run)

    interact_button = _ui_button(
        "INTERAKSI",
        0.5, 1, -65, -65, 130, 45
    )
    interact_button.pressed.connect(_interact)

    _build_profile_panel()
    _build_bag_panel()


func _ui_button(
    button_text,
    anchor_x,
    anchor_y,
    x,
    y,
    width,
    height
):
    var button = Button.new()
    button.text = button_text

    button.anchor_left = anchor_x
    button.anchor_right = anchor_x
    button.anchor_top = anchor_y
    button.anchor_bottom = anchor_y

    button.offset_left = x
    button.offset_top = y
    button.offset_right = x + width
    button.offset_bottom = y + height

    button.focus_mode = Control.FOCUS_NONE
    ui.add_child(button)

    return button


func _direction_button(button_text, direction, x, y):
    var button = _ui_button(
        button_text,
        0, 1,
        x, y,
        44, 44
    )

    button.button_down.connect(
        func(): move_axis = direction
    )

    button.button_up.connect(
        func():
            if move_axis == direction:
                move_axis = Vector2.ZERO
    )


func _toggle_run():
    running = not running

    if running:
        run_button.text = "JALAN"
    else:
        run_button.text = "LARI"


func _build_profile_panel():
    profile_panel = Panel.new()

    profile_panel.anchor_left = 0.5
    profile_panel.anchor_right = 0.5
    profile_panel.anchor_top = 0.5
    profile_panel.anchor_bottom = 0.5

    profile_panel.offset_left = -150
    profile_panel.offset_right = 150
    profile_panel.offset_top = -100
    profile_panel.offset_bottom = 100

    ui.add_child(profile_panel)
    profile_panel.visible = false

    var heading = Label.new()
    heading.text = "PROFIL PEMAIN"
    heading.position = Vector2(20, 15)
    heading.size = Vector2(260, 35)
    profile_panel.add_child(heading)

    name_input = LineEdit.new()
    name_input.position = Vector2(20, 60)
    name_input.size = Vector2(260, 45)
    name_input.placeholder_text = "Nama pemain"
    name_input.text = player_name
    profile_panel.add_child(name_input)

    var save_button = Button.new()
    save_button.text = "SIMPAN"
    save_button.position = Vector2(20, 125)
    save_button.size = Vector2(260, 45)
    save_button.pressed.connect(_set_name)
    profile_panel.add_child(save_button)


func _set_name():
    var new_name = name_input.text.strip_edges()

    if new_name != "":
        player_name = new_name.substr(0, 20)

    profile_panel.visible = false
    _save_profile()
    _update_ui()


func _build_bag_panel():
    bag_panel = Panel.new()

    bag_panel.anchor_left = 0.5
    bag_panel.anchor_right = 0.5
    bag_panel.anchor_top = 0.5
    bag_panel.anchor_bottom = 0.5

    bag_panel.offset_left = -150
    bag_panel.offset_right = 150
    bag_panel.offset_top = -100
    bag_panel.offset_bottom = 100

    ui.add_child(bag_panel)
    bag_panel.visible = false

    var heading = Label.new()
    heading.text = "TAS PEMAIN"
    heading.position = Vector2(20, 15)
    heading.size = Vector2(260, 35)
    bag_panel.add_child(heading)

    inventory_label = Label.new()
    inventory_label.position = Vector2(20, 65)
    inventory_label.size = Vector2(260, 100)
    bag_panel.add_child(inventory_label)


func _toggle_profile():
    profile_panel.visible = not profile_panel.visible
    bag_panel.visible = false


func _toggle_bag():
    bag_panel.visible = not bag_panel.visible
    profile_panel.visible = false
    _update_ui()


func _update_ui():
    if level_label == null:
        return

    level_label.text = (
        player_name +
        "\nLevel: " + str(level) +
        " | EXP: " + str(exp_points) +
        "/" + str(level * 100)
    )

    inventory_label.text = (
        "Koin: " + str(coins) +
        "\nTelur: " + str(eggs) +
        "\nPeti terbuka: " + str(opened_chests.size())
    )


func _save_profile():
    var config = ConfigFile.new()

    config.set_value("profile", "name", player_name)
    config.set_value("profile", "level", level)
    config.set_value("profile", "exp", exp_points)
    config.set_value("inventory", "coins", coins)
    config.set_value("inventory", "eggs", eggs)
    config.set_value("world", "opened_chests", opened_chests)

    config.save("user://ocean_egg_save.cfg")


func _load_profile():
    var config = ConfigFile.new()

    if config.load("user://ocean_egg_save.cfg") != OK:
        return

    player_name = config.get_value(
        "profile", "name", "Petualang"
    )

    level = config.get_value("profile", "level", 1)
    exp_points = config.get_value("profile", "exp", 0)
    coins = config.get_value("inventory", "coins", 0)
    eggs = config.get_value("inventory", "eggs", 0)

    opened_chests = config.get_value(
        "world", "opened_chests", []
    )