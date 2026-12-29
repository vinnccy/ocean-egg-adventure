extends Node3D

# Ocean Egg Adventure 0.4

var ship: CharacterBody3D
var player: CharacterBody3D
var chest: Node3D
var ship: CharacterBody3D
var camera: Camera3D

var ui: Control
var menu: Control
var joystick_base: Panel
var joystick_knob: Panel
var status_label: Label
var inventory_label: Label
var speed_label: Label
var board_button: Button
var chest_button: Button
var interact_button: Button
var power_button: Button

var on_island := false
var chest_opened := false
var egg_count := 0
var character_model: Node3D
var selected_character := 0
var game_started := false
var in_ship := false
var egg_owned := false

var joystick := Vector2.ZERO
var joy_touch := -1
var joy_center := Vector2.ZERO
var joy_radius := 75.0
var joystick_touch := -1
var camera_touch := -1

var camera_touches := {}
var camera_yaw := 0.0
var camera_pitch := -0.25
var camera_distance := 7.0

var npcs: Array[Node3D] = []
var npc_names := [
	"Kepala Desa",
	"Nelayan",
	"Pedagang",
	"Penjelajah",
	"Penjaga Gua"
]

var npc_dialogs := [
	"Selamat datang di pulau ini!",
	"Ada banyak pulau rahasia di lautan.",
	"Aku akan membuka toko kapal nanti.",
	"Carilah telur kekuatan di dalam gua.",
	"Telur angin tersembunyi di sini."
]

var zoom_distance := 6.0
var target_zoom := 6.0

var chest: Node3D
var nearest_object: Node3D
var nearest_type := ""
var ship_speed := 0.0

const MAX_SPEED := 12.0
const REVERSE_SPEED := 4.0
const ACCELERATION := 5.0
const BRAKING := 7.0
const SHIP_TURN_SPEED := 1.8
const CAMERA_RETURN_SPEED := 3.5

const ISLAND_CENTER := Vector3(0, 0, -25)
const DOCK_POINT := Vector3(0, 0.4, 35)
const PLAYER_SPAWN := Vector3(0, 1.3, 35)

const MIN_ZOOM := 2.5
const MAX_ZOOM := 12.0
var wind_timer := 0.0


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


func _physics_process(delta: float) -> void:
    if on_island:
        _move_player(delta)
    else:
        _move_ship(delta)
	_load_character()
	_make_environment()
	_make_player()
	_make_ship()
	_make_village()
	_make_mountain()
	_make_cave()
	_make_camera()
	_make_ui()
	_show_character_menu()


func _process(delta: float) -> void:
    _camera_follow(delta)
    _interactions()
    ui.queue_redraw()


# MATERIAL DAN BENTUK OBJEK

func _material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    return m

	if not game_started:
		_rotate_preview(delta)
		return

func _box(
    parent: Node3D,
    pos: Vector3,
    size: Vector3,
    color: Color
) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
	if in_ship:
		_move_ship(delta)
	else:
		_move_player(delta)

    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color)
	_update_camera(delta)
	_check_interaction()
	_update_wind(delta)

    parent.add_child(node)
    return node

# =========================
# MATERIAL DAN BENTUK
# =========================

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
func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat

    shape.size = size
    collision.shape = shape
    body.add_child(collision)

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size

func _cylinder(
    parent: Node3D,
    radius: float,
    height: float,
    color: Color
) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = _material(color)
	parent.add_child(obj)

    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
	return obj

    node.mesh = mesh
    node.material_override = _material(color)

    parent.add_child(node)
    return node
func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0

	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = _material(color)
	parent.add_child(obj)

# DUNIA DAN LAUT
	return obj

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()

    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.48, 0.72, 0.95)
func _cylinder(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height

    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.75, 0.85, 1.0)
    e.ambient_light_energy = 0.9
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = _material(color)
	parent.add_child(obj)

    env.environment = e
    add_child(env)
	return obj

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -25, 0)
    sun.light_energy = 1.4
    add_child(sun)

    var ocean := MeshInstance3D.new()
    var plane := PlaneMesh.new()
func _solid_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 3
	parent.add_child(body)

    plane.size = Vector2(500, 500)
    ocean.mesh = plane
    ocean.position.y = -0.4
	_box(body, size, Vector3.ZERO, color)

    var water := _material(
        Color(0.025, 0.32, 0.53)
    )
	var shape := BoxShape3D.new()
	shape.size = size

    water.roughness = 0.25
    water.metallic = 0.15
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

    ocean.material_override = water
    add_child(ocean)
	return body


# PULAU BESAR
func _solid_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 3
	parent.add_child(body)

func _make_island() -> void:
    var island := StaticBody3D.new()
    island.name = "Pulau_Besar"
    island.position = ISLAND_CENTER
    add_child(island)
	_cylinder(body, radius, radius, height, Vector3.ZERO, color)

    _cylinder(
        island,
        48.0,
        1.0,
        Color(0.76, 0.66, 0.39)
    )
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height

    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

    shape.radius = 48.0
    shape.height = 1.0
    collision.shape = shape
	return body

    island.add_child(collision)

    var grass := _cylinder(
        island,
        41.0,
        0.08,
        Color(0.22, 0.48, 0.18)
    )
func _capsule_collision(body: CharacterBody3D) -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6

    grass.position.y = 0.54
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

    # Pohon mengelilingi desa.
    for i in range(24):
        var angle := i * TAU / 24.0
        var distance := 32.0 + (i % 3) * 4.0

        var tree := Node3D.new()
# =========================
# PULAU DAN LAUT
# =========================

        tree.position = Vector3(
            cos(angle) * distance,
            0.58,
            sin(angle) * distance
        )
func _make_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("79bce5")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.8

        island.add_child(tree)
        _tree(tree)
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)

# POHON DENGAN COLLISION
	_box(
		self,
		Vector3(1000, 0.2, 1000),
		Vector3(0, -1, 0),
		Color("1689b5")
	)

func _tree(parent: Node3D) -> void:
    _box(
        parent,
        Vector3(0, 2.5, 0),
        Vector3(0.9, 5.0, 0.9),
        Color(0.34, 0.19, 0.08)
    )
	_solid_cylinder(
		self, 65, 0.8,
		Vector3(0, -0.4, -30),
		Color("e5c47b")
	)

    _collision_box(
        parent,
        Vector3(0, 2.5, 0),
        Vector3(0.9, 5.0, 0.9)
    )
	_solid_cylinder(
		self, 58, 0.8,
		Vector3(0, 0, -30),
		Color("4d9b45")
	)

    for i in range(8):
        var leaf := MeshInstance3D.new()
        var mesh := BoxMesh.new()
	for i in range(32):
		var angle := float(i) * TAU / 32.0
		var radius := 48.0 + sin(float(i) * 2.7) * 5.0

        mesh.size = Vector3(0.8, 0.25, 5.5)
        leaf.mesh = mesh
		var x := cos(angle) * radius
		var z := -30.0 + sin(angle) * radius

        leaf.position.y = 5.0
        leaf.rotation.y = i * TAU / 8.0
        leaf.rotation.x = -0.22
		_make_tree(Vector3(x, 0.4, z))

        leaf.material_override = _material(
            Color(0.08, 0.42, 0.14)
        )
	_solid_box(
		self,
		Vector3(5, 0.5, 38),
		Vector3(0, 0.2, 38),
		Color("79512f")
	)

        parent.add_child(leaf)

func _make_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)

# DESA NELAYAN
	_solid_cylinder(
		tree, 0.4, 5.0,
		Vector3(0, 2.5, 0),
		Color("79502c")
	)

func _make_village() -> void:
    var village := Node3D.new()
    village.name = "Desa_Nelayan"
    add_child(village)

    var locations := [
        Vector3(-10, 0.5, -20),
        Vector3(10, 0.5, -20),
        Vector3(-10, 0.5, -32),
        Vector3(10, 0.5, -32)
    ]

    for pos in locations:
        var house := Node3D.new()
        house.position = pos
        village.add_child(house)

        # Badan rumah.
        _box(
            house,
            Vector3(0, 2, 0),
            Vector3(7, 4, 6),
            Color(0.55, 0.34, 0.17)
        )

        # Atap.
        _box(
            house,
            Vector3(0, 4.4, 0),
            Vector3(8, 0.8, 7),
            Color(0.28, 0.13, 0.06)
        )

        # Pintu.
        _box(
            house,
            Vector3(0, 1.3, 3.05),
            Vector3(1.5, 2.6, 0.15),
            Color(0.24, 0.12, 0.05)
        )

        # Rumah tidak dapat ditembus.
        _collision_box(
            house,
            Vector3(0, 2, 0),
            Vector3(7, 4, 6)
        )

    # Jalan desa.
    _box(
        village,
        Vector3(0, 0.56, -25),
        Vector3(4, 0.08, 25),
        Color(0.67, 0.52, 0.29)
    )

    # Sumur.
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

    # Dermaga.
    _box(
        village,
        Vector3(0, 0.3, 34),
        Vector3(4, 0.2, 28),
        Color(0.52, 0.30, 0.14)
    )

    _collision_box(
        village,
        Vector3(0, 0.3, 34),
        Vector3(4, 0.2, 28)
    )

    # Tiang dermaga.
    for z in [22, 28, 34, 40, 46]:
        for x in [-1.7, 1.7]:
            _box(
                village,
                Vector3(x, -0.1, z),
                Vector3(0.3, 1.2, 0.3),
                Color(0.3, 0.16, 0.07)
            )


# KAPAL

func _make_ship() -> void:
    ship = CharacterBody3D.new()
    ship.name = "Kapal"
    ship.position = Vector3(5, 0, 42)

    ship.motion_mode = (
        CharacterBody3D.MOTION_MODE_FLOATING
    )

    add_child(ship)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()

    shape.size = Vector3(2.2, 0.8, 4.2)
    collision.shape = shape
    collision.position.y = 0.4

    ship.add_child(collision)

    # Badan kapal.
    _box(
        ship,
        Vector3(0, 0.4, 0),
        Vector3(2.2, 0.65, 4.2),
        Color(0.36, 0.16, 0.07)
    )

    # Lantai kapal.
    _box(
        ship,
        Vector3(0, 0.78, 0),
        Vector3(1.85, 0.12, 3.7),
        Color(0.55, 0.31, 0.13)
    )

    # Tiang layar.
    _box(
        ship,
        Vector3(0, 1.9, -0.3),
        Vector3(0.18, 3.2, 0.18),
        Color(0.25, 0.12, 0.05)
    )

    # Layar.
    _box(
        ship,
        Vector3(0, 2.0, -0.3),
        Vector3(1.8, 1.8, 0.1),
        Color(0.93, 0.88, 0.69)
    )
	_sphere(tree, 2.5, Vector3(0, 5.2, 0), Color("287b35"))
	_sphere(tree, 2.0, Vector3(-1.5, 4.5, 0), Color("399343"))
	_sphere(tree, 2.0, Vector3(1.5, 4.5, 0), Color("247035"))


# =========================
# KARAKTER
# =========================

func _create_character(kind: int) -> Node3D:
	var model := Node3D.new()

	var skin := Color("e5aa76")
	var hair := Color("30221d")
	var shirt := Color("357ac7")

	if kind == 1:
		shirt = Color("b25a9e")

		_box(
			model,
			Vector3(0.75, 0.7, 0.45),
			Vector3(0, 0.35, 0),
			shirt
		)

		_box(
			model,
			Vector3(0.85, 0.8, 0.55),
			Vector3(0, 1.65, 0.08),
			hair
		)

	_box(model, Vector3(0.65, 0.85, 0.35), Vector3(0, 0.9, 0), shirt)

	_sphere(model, 0.35, Vector3(0, 1.65, 0), skin)
	_sphere(model, 0.37, Vector3(0, 1.82, 0), hair)
	_sphere(model, 0.33, Vector3(0, 1.58, 0), skin)

	for side in [-1, 1]:
		_box(
			model,
			Vector3(0.2, 0.7, 0.2),
			Vector3(side * 0.43, 0.9, 0),
			skin
		)

		_box(
			model,
			Vector3(0.25, 0.65, 0.25),
			Vector3(side * 0.18, 0.2, 0),
			Color("344458")
		)

		_box(
			model,
			Vector3(0.3, 0.18, 0.42),
			Vector3(side * 0.18, -0.08, -0.08),
			Color("282828")
		)

	_box(
		model,
		Vector3(0.55, 0.65, 0.28),
		Vector3(0, 0.95, 0.3),
		Color("a97536")
	)

	return model

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Karakter"
    player.position = PLAYER_SPAWN
    add_child(player)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
func _make_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.3, 35)
	add_child(player)

    shape.radius = 0.35
    shape.height = 1.6
    collision.shape = shape
	_capsule_collision(player)

    player.add_child(collision)
	character_model = _create_character(selected_character)
	character_model.position.y = -0.7
	player.add_child(character_model)

    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()

    capsule.radius = 0.35
    capsule.height = 1.6
    body.mesh = capsule
func _change_character(kind: int) -> void:
	selected_character = kind

    body.material_override = _material(
        Color(0.18, 0.42, 0.85)
    )
	if character_model != null:
		character_model.queue_free()

    player.add_child(body)
    player.visible = false
	character_model = _create_character(kind)
	character_model.position.y = -0.7
	player.add_child(character_model)


# PETI TELUR
# =========================
# KAPAL
# =========================

func _make_chest() -> void:
    chest = Node3D.new()
    chest.position = Vector3(12, 0.5, -25)
    add_child(chest)
func _make_ship() -> void:
	ship = CharacterBody3D.new()
	ship.position = Vector3(7, 0.2, 42)
	ship.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(ship)

    _box(
        chest,
        Vector3(0, 0.4, 0),
        Vector3(1.8, 0.8, 1.2),
        Color(0.35, 0.17, 0.06)
    )
	_box(ship, Vector3(2.4, 1.0, 5.0), Vector3.ZERO, Color("714222"))
	_box(ship, Vector3(2.0, 0.15, 4.5), Vector3(0, 0.6, 0), Color("b17a42"))

    _box(
        chest,
        Vector3(0, 0.9, 0),
        Vector3(1.9, 0.25, 1.3),
        Color(0.58, 0.32, 0.08)
    )
	_cylinder(ship, 0.12, 0.12, 5, Vector3(0, 3, 0), Color("50301b"))

    _box(
        chest,
        Vector3(0, 0.6, 0.65),
        Vector3(0.25, 0.35, 0.1),
        Color(0.95, 0.72, 0.12)
    )
	_box(ship, Vector3(0.05, 2.4, 1.8), Vector3(0.1, 3.3, -0.4), Color("f3eee0"))

    _collision_box(
        chest,
        Vector3(0, 0.4, 0),
        Vector3(1.8, 0.8, 1.2)
    )
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 1, 5)

	var collision := CollisionShape3D.new()
	collision.shape = shape
	ship.add_child(collision)

# KAMERA

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(5, 5, 55)
    camera.far = 600
func _move_ship(delta: float) -> void:
	var target_speed := -joystick.y * 12.0

    add_child(camera)
    camera.current = true
	ship_speed = move_toward(
		ship_speed,
		target_speed,
		8.0 * delta
	)

	if abs(ship_speed) > 0.2:
		ship.rotation.y -= joystick.x * delta * 1.8 * sign(ship_speed)

# PERGERAKAN KARAKTER
	var direction := -ship.global_basis.z
	ship.velocity = direction * ship_speed
	ship.move_and_slide()

func _move_player(delta: float) -> void:
    var direction := Vector3(
        joystick.x,
        0,
        joystick.y
    ).rotated(Vector3.UP, camera_yaw)
	if ship.get_slide_collision_count() > 0:
		ship_speed = 0.0

    player.velocity.x = direction.x * 5.0
    player.velocity.z = direction.z * 5.0

    if not player.is_on_floor():
        player.velocity.y -= 20.0 * delta
    else:
        player.velocity.y = -0.1
# =========================
# DESA
# =========================

    if direction.length() > 0.1:
        player.rotation.y = lerp_angle(
            player.rotation.y,
            atan2(-direction.x, -direction.z),
            min(delta * 10.0, 1.0)
        )

    player.move_and_slide()
func _make_village() -> void:
	var locations := [
		Vector3(-13, 0.4, -12),
		Vector3(13, 0.4, -12),
		Vector3(-13, 0.4, -30),
		Vector3(13, 0.4, -30)
	]

    # Kembali ke dermaga jika jatuh ke laut.
    if player.global_position.y < -2.0:
        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO
	for pos in locations:
		_make_house(pos)

        _status(
            "Kamu jatuh ke laut! Kembali ke dermaga."
        )
	_solid_cylinder(
		self, 2.5, 1.0,
		Vector3(0, 0.9, -22),
		Color("888888")
	)

	for i in range(5):
		var npc := CharacterBody3D.new()
		npc.position = Vector3(-8 + i * 4, 1.3, -19)
		add_child(npc)

# KONTROL KAPAL DENGAN JOYSTICK
		_capsule_collision(npc)

func _move_ship(delta: float) -> void:
    var throttle := -joystick.y

    # Joystick ke depan.
    if throttle > 0.05:
        ship_speed = move_toward(
            ship_speed,
            throttle * MAX_SPEED,
            ACCELERATION * delta
        )

    # Joystick ke belakang.
    elif throttle < -0.05:
        ship_speed = move_toward(
            ship_speed,
            throttle * REVERSE_SPEED,
            BRAKING * delta
        )

    # Berhenti secara perlahan.
    else:
        ship_speed = move_toward(
            ship_speed,
            0.0,
            3.0 * delta
        )

    # Belok kiri dan kanan.
    if abs(ship_speed) > 0.2:
        var turn := (
            -joystick.x
            * SHIP_TURN_SPEED
            * delta
        )

        if ship_speed < 0:
            turn *= -1.0

        ship.rotate_y(turn)

    # Bergerak sesuai arah kapal.
    var direction := -ship.global_basis.z

    ship.velocity = direction * ship_speed
    ship.velocity.y = 0.0

    ship.move_and_slide()

    # Berhenti ketika menabrak.
    if ship.get_slide_collision_count() > 0:
        ship_speed = 0.0

    # Efek mengapung.
    ship.position.y = sin(
        Time.get_ticks_msec() * 0.0018
    ) * 0.12

    # Batas dunia.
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


# KAMERA OTOMATIS DAN COLLISION

func _camera_follow(delta: float) -> void:
    var target: Node3D = ship
    var distance := 13.0

    if on_island:
        target = player

        zoom_distance = lerp(
            zoom_distance,
            target_zoom,
            min(delta * 10.0, 1.0)
        )

        distance = zoom_distance

    # Kamera kembali ke belakang karakter
    # ketika joystick digunakan.
    if joystick.length() > 0.1:
        if camera_touches.is_empty():
            camera_yaw = lerp_angle(
                camera_yaw,
                target.rotation.y,
                min(
                    delta * CAMERA_RETURN_SPEED,
                    1.0
                )
            )

    var offset := Vector3(0, 0, distance)

    offset = offset.rotated(
        Vector3.RIGHT,
        camera_pitch
    )

    offset = offset.rotated(
        Vector3.UP,
        camera_yaw
    )

    var focus := (
        target.global_position
        + Vector3(0, 1, 0)
    )

    var desired := camera.global_position.lerp(
        focus + offset,
        min(delta * 7.0, 1.0)
    )
		var model := _create_character(i % 2)
		model.position.y = -0.7
		npc.add_child(model)

    # Kamera tidak menembus rumah atau pohon.
    var space := get_world_3d().direct_space_state
		npcs.append(npc)

    var query := PhysicsRayQueryParameters3D.create(
        focus,
        desired
    )

    # Hanya mendeteksi benda yang memiliki
    # collision, bukan tanah dan kapal.
    query.collision_mask = 2
func _make_house(pos: Vector3) -> void:
	var house := Node3D.new()
	house.position = pos
	add_child(house)

    var hit := space.intersect_ray(query)
	var wood := Color("b98754")
	var roof_color := Color("9b4435")

    if not hit.is_empty():
        var safe_position: Vector3 = (
            hit.position + hit.normal * 0.25
        )
	_solid_box(house, Vector3(6, 3.5, 0.4), Vector3(0, 1.75, 2.5), wood)
	_solid_box(house, Vector3(0.4, 3.5, 5), Vector3(-3, 1.75, 0), wood)
	_solid_box(house, Vector3(0.4, 3.5, 5), Vector3(3, 1.75, 0), wood)

        if safe_position.distance_to(focus) > 0.1:
            desired = safe_position
	_solid_box(house, Vector3(2, 3.5, 0.4), Vector3(-2, 1.75, -2.5), wood)
	_solid_box(house, Vector3(2, 3.5, 0.4), Vector3(2, 1.75, -2.5), wood)

    camera.global_position = desired
	_solid_box(house, Vector3(6.4, 0.4, 3.8), Vector3(0, 4.1, -1.3), roof_color)
	_solid_box(house, Vector3(6.4, 0.4, 3.8), Vector3(0, 4.1, 1.3), roof_color)

    if camera.global_position.distance_to(focus) > 0.1:
        camera.look_at(focus, Vector3.UP)
	_box(house, Vector3(0.2, 1.5, 1.2), Vector3(-3.1, 1.8, 0), Color("87c8e5"))

	_solid_box(house, Vector3(6, 0.3, 2), Vector3(0, 0.15, -3.5), Color("a97845"))

# KONTROL SENTUH HP

func _input(event: InputEvent) -> void:
    var screen := (
        get_viewport().get_visible_rect().size
    )
# =========================
# GUNUNG
# =========================

    if event is InputEventScreenTouch:
        if event.pressed:
func _make_mountain() -> void:
	var mountain := StaticBody3D.new()
	mountain.position = Vector3(0, 0.4, -70)
	mountain.collision_layer = 3
	add_child(mountain)

            # Tidak mengganggu tombol.
            if _touch_on_button(event.position):
                return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1
	mesh.bottom_radius = 24
	mesh.height = 38

            # Joystick sebelah kiri.
            if event.position.x < screen.x * 0.45:
                if joy_touch == -1:
                    joy_touch = event.index
                    joy_center = event.position
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 19
	visual.material_override = _material(Color("737b72"))
	mountain.add_child(visual)

            # Kamera sebelah kanan.
            else:
                camera_touches[event.index] = event.position
	var shape := CylinderShape3D.new()
	shape.radius = 23
	shape.height = 38

        else:
            if event.index == joy_touch:
                joy_touch = -1
                joystick = Vector2.ZERO
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 19
	mountain.add_child(collision)

            if camera_touches.has(event.index):
                camera_touches.erase(event.index)
	for i in range(10):
		var z := -48.0 - float(i) * 2.0
		var x := sin(float(i) * 0.6) * 9.0
		var y := 0.5 + float(i) * 1.5

    elif event is InputEventScreenDrag:
		_solid_box(
			self,
			Vector3(4, 1.5, 3),
			Vector3(x, y, z),
			Color("8b8974")
		)

        # Menggerakkan joystick.
        if event.index == joy_touch:
            joystick = (
                event.position - joy_center
            ).limit_length(joy_radius) / joy_radius

        elif camera_touches.has(event.index):
# =========================
# GUA DAN PETI
# =========================

            # Dua jari untuk zoom.
            if camera_touches.size() >= 2 and on_island:
                var keys := camera_touches.keys()
func _make_cave() -> void:
	var cave := Node3D.new()
	cave.position = Vector3(30, 0.4, -42)
	add_child(cave)

                var old_distance: float = (
                    camera_touches[keys[0]].distance_to(
                        camera_touches[keys[1]]
                    )
                )
	var rock := Color("626969")

                camera_touches[event.index] = event.position
	_solid_box(cave, Vector3(3, 7, 14), Vector3(-4, 3.5, 0), rock)
	_solid_box(cave, Vector3(3, 7, 14), Vector3(4, 3.5, 0), rock)
	_solid_box(cave, Vector3(11, 3, 14), Vector3(0, 8, 0), rock)
	_solid_box(cave, Vector3(8, 7, 3), Vector3(0, 3.5, -7), rock)

                var new_distance: float = (
                    camera_touches[keys[0]].distance_to(
                        camera_touches[keys[1]]
                    )
                )
	chest = StaticBody3D.new()
	chest.position = Vector3(0, 0.5, -3)
	chest.collision_layer = 3
	cave.add_child(chest)

                target_zoom -= (
                    new_distance - old_distance
                ) * 0.025
	_box(chest, Vector3(1.4, 0.9, 1), Vector3.ZERO, Color("a66a27"))
	_box(chest, Vector3(1.45, 0.15, 1.05), Vector3(0, 0.5, 0), Color("e8b83f"))

                target_zoom = clamp(
                    target_zoom,
                    MIN_ZOOM,
                    MAX_ZOOM
                )
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 0.9, 1)

            # Satu jari untuk memutar kamera.
            else:
                camera_touches[event.index] = event.position
	var collision := CollisionShape3D.new()
	collision.shape = shape
	chest.add_child(collision)

                camera_yaw -= event.relative.x * 0.005
                camera_pitch += event.relative.y * 0.004

                camera_pitch = clamp(
                    camera_pitch,
                    -0.9,
                    0.25
                )
# =========================
# KAMERA
# =========================

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)

func _touch_on_button(pos: Vector2) -> bool:
    for b in [board_button, chest_button]:
        if b.visible:
            if b.get_global_rect().has_point(pos):
                return true

    return false
func _update_camera(delta: float) -> void:
	var target: Node3D = player

	if in_ship:
		target = ship

# TAMPILAN UI BARU
	if joystick.length() > 0.15 and not in_ship:
		var desired_yaw := player.rotation.y
		camera_yaw = lerp_angle(camera_yaw, desired_yaw, delta * 2.0)

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
	var focus := target.global_position + Vector3.UP * 1.2

    ui = Control.new()
	var offset := Vector3(0, 0, camera_distance)
	offset = offset.rotated(Vector3.RIGHT, camera_pitch)
	offset = offset.rotated(Vector3.UP, camera_yaw)

    ui.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )
	var desired_position := focus + offset

    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)
	var query := PhysicsRayQueryParameters3D.create(focus, desired_position)
	query.collision_mask = 2
	query.exclude = [player.get_rid(), ship.get_rid()]

    ui.draw.connect(_draw_joystick)
	var result := get_world_3d().direct_space_state.intersect_ray(query)

    # Status permainan.
    status_label = Label.new()
    status_label.position = Vector2(20, 18)
    status_label.size = Vector2(1100, 45)
	if not result.is_empty():
		desired_position = result.position + result.normal * 0.3

    status_label.add_theme_font_size_override(
        "font_size",
        23
    )
	camera.global_position = camera.global_position.lerp(
		desired_position,
		min(delta * 12.0, 1.0)
	)

    ui.add_child(status_label)
	camera.look_at(focus)

    # Jumlah telur.
    inventory_label = Label.new()
    inventory_label.position = Vector2(20, 75)
    inventory_label.text = "Tas telur: 0"

    inventory_label.add_theme_font_size_override(
        "font_size",
        20
    )
func _rotate_preview(delta: float) -> void:
	camera.global_position = Vector3(3, 3, 5)
	camera.look_at(player.global_position + Vector3.UP)
	player.rotation.y += delta * 0.6

    ui.add_child(inventory_label)

    # Kecepatan kapal.
    speed_label = Label.new()
    speed_label.position = Vector2(20, 110)
    speed_label.text = "Kecepatan: 0"
# =========================
# GERAK PEMAIN
# =========================

    speed_label.add_theme_font_size_override(
        "font_size",
        20
    )
func _move_player(delta: float) -> void:
	var input := Vector3(joystick.x, 0, joystick.y)

    ui.add_child(speed_label)
	var direction := input.rotated(Vector3.UP, camera_yaw)

    # Tombol naik dan turun kapal.
    board_button = Button.new()
    board_button.pressed.connect(_toggle_player)
    ui.add_child(board_button)
	if direction.length() > 0.05:
		player.velocity.x = direction.x * 5.0
		player.velocity.z = direction.z * 5.0

    # Tombol peti.
    chest_button = Button.new()
    chest_button.text = "BUKA PETI"
    chest_button.pressed.connect(_open_chest)
    ui.add_child(chest_button)

    _button_position(board_button, 0)
    _button_position(chest_button, 1)
		var angle := atan2(direction.x, direction.z)
		player.rotation.y = lerp_angle(player.rotation.y, angle, delta * 10.0)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, delta * 20)
		player.velocity.z = move_toward(player.velocity.z, 0, delta * 20)

	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = 0.0

# DESAIN TOMBOL MODERN
	player.move_and_slide()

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

    b.offset_top = -175 + index * 80
    b.offset_bottom = -105 + index * 80

    b.add_theme_font_size_override(
        "font_size",
        20
    )

    b.add_theme_color_override(
        "font_color",
        Color.WHITE
    )

    var normal := StyleBoxFlat.new()

    normal.bg_color = Color(
        0.06, 0.25, 0.35, 0.85
    )

    normal.border_color = Color(
        0.4, 0.85, 1.0
    )

    normal.set_border_width_all(2)
    normal.set_corner_radius_all(18)

    var pressed := normal.duplicate()

    pressed.bg_color = Color(
        0.1, 0.6, 0.8, 0.95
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


# DESAIN JOYSTICK MODERN

func _draw_joystick() -> void:
    var screen := (
        get_viewport().get_visible_rect().size
    )

    var center := Vector2(
        120,
        screen.y - 120
    )

    if joy_touch != -1:
        center = joy_center

    # Lingkaran dasar.
    ui.draw_circle(
        center,
        joy_radius,
        Color(0.02, 0.15, 0.22, 0.45)
    )

    # Garis pinggir.
    ui.draw_arc(
        center,
        joy_radius,
        0,
        TAU,
        48,
        Color(0.5, 0.85, 1.0, 0.8),
        3.0
    )

    # Tombol joystick.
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
	if player.position.y < -4:
		player.position = Vector3(0, 2, 35)
		player.velocity = Vector3.ZERO


# =========================
# INTERAKSI
# =========================

func _horizontal_distance(
    a: Vector3,
    b: Vector3
) -> float:
    return Vector2(a.x, a.z).distance_to(
        Vector2(b.x, b.z)
    )

func _check_interaction() -> void:
	nearest_object = null
	nearest_type = ""

func _interactions() -> void:
    var near_dock := _horizontal_distance(
        ship.global_position,
        DOCK_POINT
    ) < 10.0
	var target: Node3D = player

    var near_ship := _horizontal_distance(
        player.global_position,
        ship.global_position
    ) < 7.0
	if in_ship:
		target = ship

    if on_island:
        board_button.text = "NAIK KAPAL"
        board_button.visible = near_ship
    else:
        board_button.text = "TURUN KAPAL"
        board_button.visible = near_dock
	if target.global_position.distance_to(ship.global_position) < 5:
		nearest_object = ship
		nearest_type = "ship"

    chest_button.visible = (
        on_island
        and not chest_opened
        and _horizontal_distance(
            player.global_position,
            chest.global_position
        ) < 3.0
    )
	if not in_ship:
		if is_instance_valid(chest) and not egg_owned:
			if player.global_position.distance_to(chest.global_position) < 3:
				nearest_object = chest
				nearest_type = "chest"

    speed_label.visible = not on_island
		for npc in npcs:
			if player.global_position.distance_to(npc.global_position) < 3:
				nearest_object = npc
				nearest_type = "npc"

	interact_button.visible = nearest_object != null

func _reset_controls() -> void:
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
	match nearest_type:
		"ship":
			interact_button.text = "Turun" if in_ship else "Naik kapal"
		"chest":
			interact_button.text = "Buka peti"
		"npc":
			interact_button.text = "Bicara"


# NAIK DAN TURUN KAPAL
func _interact() -> void:
	match nearest_type:
		"ship":
			in_ship = not in_ship
			player.visible = not in_ship

func _toggle_player() -> void:
    _reset_controls()
			if in_ship:
				player.position = ship.position + Vector3.UP * 3
			else:
				player.position = ship.position + ship.global_basis.x * 4
				player.position.y = 2

    if not on_island:
        on_island = true
        player.visible = true
		"chest":
			egg_owned = true
			chest.queue_free()
			status_label.text = "Kamu mendapatkan Telur Angin!"
			power_button.visible = true

        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO
		"npc":
			var index := npcs.find(nearest_object)

        target_zoom = 6.0
        zoom_distance = 6.0
			if index >= 0:
				status_label.text = npc_names[index] + ": " + npc_dialogs[index]

        _status("Kamu turun di desa nelayan!")

    else:
        on_island = false
        player.visible = false
        player.velocity = Vector3.ZERO
        ship_speed = 0.0
# =========================
# KEKUATAN ANGIN
# =========================

        _status("Kamu kembali ke kapal.")
func _use_power() -> void:
	if egg_owned:
		wind_timer = 2.0
		status_label.text = "Kekuatan Angin aktif!"


# MEMBUKA PETI
func _update_wind(delta: float) -> void:
	if wind_timer <= 0:
		return

func _open_chest() -> void:
    if chest_opened or not on_island:
        return
	wind_timer -= delta

    if _horizontal_distance(
        player.global_position,
        chest.global_position
    ) > 3.0:
        return
	var particle := _sphere(
		self,
		0.12,
		player.global_position + Vector3(
			randf_range(-1, 1),
			randf_range(0, 2),
			randf_range(-1, 1)
		),
		Color("b9f4ff")
	)

    chest_opened = true
    egg_count += 1
	particle.scale = Vector3.ONE * randf_range(0.5, 1.2)

    inventory_label.text = (
        "Tas telur: %d | Telur: Common"
        % egg_count
    )
	var tween := create_tween()
	tween.tween_property(particle, "position:y", particle.position.y + 3, 0.8)
	tween.parallel().tween_property(particle, "scale", Vector3.ZERO, 0.8)
	tween.tween_callback(particle.queue_free)

    chest.scale.y = 0.75

    _status(
        "Kamu mendapatkan Telur Common: Kekuatan Angin!"
    )
# =========================
# ANTARMUKA
# =========================


func _status(message: String) -> void:
    status_label.text = message
func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(20, 20)
	status_label.size = Vector2(700, 100)
	status_label.text = "Ocean Egg Adventure"
	status_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(status_label)

	joystick_base = Panel.new()
	joystick_base.position = Vector2(60, 520)
	joystick_base.size = Vector2(140, 140)
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.position = Vector2(45, 45)
	joystick_knob.size = Vector2(50, 50)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_knob)

	interact_button = Button.new()
	interact_button.position = Vector2(1050, 500)
	interact_button.size = Vector2(180, 70)
	interact_button.visible = false
	interact_button.pressed.connect(_interact)
	ui.add_child(interact_button)

	power_button = Button.new()
	power_button.position = Vector2(1050, 590)
	power_button.size = Vector2(180, 70)
	power_button.text = "Angin"
	power_button.visible = false
	power_button.pressed.connect(_use_power)
	ui.add_child(power_button)

	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(menu)

	var panel := Panel.new()
	panel.position = Vector2(390, 420)
	panel.size = Vector2(500, 220)
	menu.add_child(panel)

	var label := Label.new()
	label.text = "Pilih Karakter"
	label.position = Vector2(145, 15)
	label.add_theme_font_size_override("font_size", 30)
	panel.add_child(label)

	var male := Button.new()
	male.text = "Cowok"
	male.position = Vector2(35, 70)
	male.size = Vector2(200, 55)
	male.pressed.connect(_change_character.bind(0))
	panel.add_child(male)

	var female := Button.new()
	female.text = "Cewek"
	female.position = Vector2(265, 70)
	female.size = Vector2(200, 55)
	female.pressed.connect(_change_character.bind(1))
	panel.add_child(female)

	var start := Button.new()
	start.text = "Mulai Petualangan"
	start.position = Vector2(120, 145)
	start.size = Vector2(260, 55)
	start.pressed.connect(_start_game)
	panel.add_child(start)


func _show_character_menu() -> void:
	ui.visible = false
	menu.visible = true


func _start_game() -> void:
	game_started = true
	menu.visible = false
	ui.visible = true
	player.rotation.y = 0
	_save_character()
	status_label.text = "Jelajahi pulau dan cari Telur Angin!"


# =========================
# SIMPAN PILIHAN
# =========================

func _save_character() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "character", selected_character)
	config.save("user://save.cfg")


func _load_character() -> void:
	var config := ConfigFile.new()

	if config.load("user://save.cfg") == OK:
		selected_character = int(config.get_value("player", "character", 0))


# =========================
# KONTROL SENTUH
# =========================

func _unhandled_input(event: InputEvent) -> void:
	if not game_started:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < 350 and joystick_touch == -1:
				joystick_touch = event.index
				joystick_base.position = event.position - Vector2(70, 70)

			elif camera_touch == -1:
				camera_touch = event.index
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick = Vector2.ZERO
				joystick_knob.position = Vector2(45, 45)

			if event.index == camera_touch:
				camera_touch = -1

	if event is InputEventScreenDrag:
		if event.index == joystick_touch:
			var center := joystick_base.position + Vector2(70, 70)
			var movement := event.position - center

			if movement.length() > 55:
				movement = movement.normalized() * 55

			joystick = movement / 55.0
			joystick_knob.position = Vector2(45, 45) + movement

		elif event.index == camera_touch:
			camera_yaw -= event.relative.x * 0.008
			camera_pitch -= event.relative.y * 0.006
			camera_pitch = clamp(camera_pitch, -1.0, 0.2)

	if event is InputEventMagnifyGesture:
		camera_distance /= event.factor
		camera_distance = clamp(camera_distance, 2.5, 12.0)