extends Node3D

# Ocean Egg Adventure - prototype 0.1
# Semua objek dibuat secara prosedural agar prototipe tidak membutuhkan aset eksternal.

var ship: Node3D
var player: Node3D
var chest: Node3D
var camera: Camera3D
var status_label: Label
var inventory_label: Label
var move_forward := false
var move_back := false
var turn_left := false
var turn_right := false
var player_on_island := false
var chest_opened := false
var egg_count := 0
var ship_speed := 0.0
const MAX_SPEED := 8.0

func _ready() -> void:
    _make_world()
    _make_ship()
    _make_island()
    _make_player()
    _make_camera()
    _make_ui()
    _set_status("Berlayarlah menuju pulau dan cari peti misterius!")

func _process(delta: float) -> void:
    _drive_ship(delta)
    _follow_camera(delta)
    if player_on_island and not chest_opened and player.global_position.distance_to(chest.global_position) < 3.0:
        _set_status("Peti ditemukan! Tekan BUKA PETI.")

func _make_material(color: Color, roughness := 0.85) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _add_box(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = name
    node.mesh = mesh
    node.position = pos
    node.material_override = _make_material(color)
    parent.add_child(node)
    return node

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.65, 0.78, 0.9)
    e.ambient_light_energy = 0.7
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -25, 0)
    sun.light_energy = 1.25
    add_child(sun)

    var ocean := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(500, 500)
    ocean.mesh = plane
    ocean.position.y = -0.4
    ocean.material_override = _make_material(Color(0.025, 0.32, 0.53), 0.28)
    add_child(ocean)

func _make_ship() -> void:
    ship = Node3D.new()
    ship.name = "Kapal_Pemain"
    ship.position = Vector3(0, 0, 9)
    add_child(ship)

    _add_box(ship, "Lambung_Kapal", Vector3(0, 0, 0), Vector3(2.2, 0.65, 4.2), Color(0.36, 0.16, 0.07))
    _add_box(ship, "Dek", Vector3(0, 0.38, 0), Vector3(1.85, 0.12, 3.7), Color(0.55, 0.31, 0.13))
    _add_box(ship, "Tiang", Vector3(0, 1.55, -0.3), Vector3(0.16, 2.5, 0.16), Color(0.25, 0.12, 0.05))
    _add_box(ship, "Layar", Vector3(0, 1.65, -0.3), Vector3(1.55, 1.55, 0.08), Color(0.93, 0.88, 0.69))
    _add_box(ship, "Kemudi", Vector3(0, 0.65, 1.25), Vector3(0.75, 0.12, 0.35), Color(0.22, 0.1, 0.04))

func _make_island() -> void:
    var island := Node3D.new()
    island.name = "Pulau_Pemula"
    island.position = Vector3(0, 0, -19)
    add_child(island)

    var ground := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 10
    sphere.height = 5
    ground.mesh = sphere
    ground.scale = Vector3(1.4, 0.42, 1.1)
    ground.position.y = 0.2
    ground.material_override = _make_material(Color(0.83, 0.72, 0.42))
    island.add_child(ground)

    var grass := MeshInstance3D.new()
    var grass_mesh := SphereMesh.new()
    grass_mesh.radius = 8.5
    grass_mesh.height = 3
    grass.mesh = grass_mesh
    grass.scale = Vector3(1.35, 0.34, 1.08)
    grass.position.y = 1.0
    grass.material_override = _make_material(Color(0.19, 0.48, 0.19))
    island.add_child(grass)

    for i in range(5):
        var palm := Node3D.new()
        palm.position = Vector3(-5.0 + i * 2.4, 1.4, -2.0 - (i % 2) * 2.0)
        island.add_child(palm)
        var trunk := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.12
        cyl.bottom_radius = 0.22
        cyl.height = 3.3
        trunk.mesh = cyl
        trunk.rotation_degrees.z = -8
        trunk.material_override = _make_material(Color(0.35, 0.19, 0.08))
        palm.add_child(trunk)
        for j in range(4):
            var leaf := MeshInstance3D.new()
            var leaf_mesh := BoxMesh.new()
            leaf_mesh.size = Vector3(0.22, 0.08, 2.0)
            leaf.mesh = leaf_mesh
            leaf.position = Vector3(0, 1.65, 0)
            leaf.rotation_degrees.y = j * 90
            leaf.rotation_degrees.x = -18
            leaf.material_override = _make_material(Color(0.08, 0.38, 0.13))
            palm.add_child(leaf)

    chest = Node3D.new()
    chest.name = "Peti_Telur"
    chest.position = Vector3(2.5, 1.4, -18.0)
    add_child(chest)
    _add_box(chest, "Badan_Peti", Vector3(0, 0.35, 0), Vector3(1.5, 0.7, 1.0), Color(0.35, 0.17, 0.06))
    _add_box(chest, "Tutup_Peti", Vector3(0, 0.78, 0), Vector3(1.58, 0.22, 1.08), Color(0.58, 0.32, 0.08))
    _add_box(chest, "Kunci", Vector3(0, 0.48, 0.55), Vector3(0.22, 0.3, 0.08), Color(0.95, 0.72, 0.12))

func _make_player() -> void:
    player = Node3D.new()
    player.name = "Pemain"
    player.position = Vector3(0, 0.7, -15)
    add_child(player)
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.5
    body.mesh = capsule
    body.material_override = _make_material(Color(0.18, 0.42, 0.85))
    player.add_child(body)
    var head := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.3
    head.mesh = sphere
    head.position.y = 0.9
    head.material_override = _make_material(Color(0.95, 0.72, 0.52))
    player.add_child(head)
    player.visible = false

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0, 8, 19)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    add_child(camera)
    camera.current = true

func _make_button(parent: Control, text_value: String, pos: Vector2, size: Vector2, callback: Callable) -> Button:
    var b := Button.new()
    b.text = text_value
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size", 22)
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := Control.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(panel)

    status_label = Label.new()
    status_label.position = Vector2(20, 18)
    status_label.size = Vector2(900, 55)
    status_label.add_theme_font_size_override("font_size", 23)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    panel.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(20, 78)
    inventory_label.text = "Tas telur: 0"
    inventory_label.add_theme_font_size_override("font_size", 20)
    inventory_label.add_theme_color_override("font_color", Color.WHITE)
    panel.add_child(inventory_label)

    _make_button(panel, "MAJU", Vector2(100, 550), Vector2(130, 70), func(): _start_move("forward"))
    _make_button(panel, "MUNDUR", Vector2(100, 625), Vector2(130, 65), func(): _start_move("back"))
    _make_button(panel, "KIRI", Vector2(20, 590), Vector2(75, 65), func(): _start_move("left"))
    _make_button(panel, "KANAN", Vector2(235, 590), Vector2(90, 65), func(): _start_move("right"))
    _make_button(panel, "BERHENTI", Vector2(345, 590), Vector2(120, 65), func(): _stop_move())
    _make_button(panel, "TURUN / NAIK", Vector2(900, 550), Vector2(170, 65), func(): _toggle_player())
    _make_button(panel, "BUKA PETI", Vector2(900, 625), Vector2(170, 65), func(): _open_chest())

func _start_move(direction: String) -> void:
    move_forward = direction == "forward"
    move_back = direction == "back"
    turn_left = direction == "left"
    turn_right = direction == "right"

func _stop_move() -> void:
    move_forward = false
    move_back = false
    turn_left = false
    turn_right = false
    ship_speed = 0.0

func _drive_ship(delta: float) -> void:
    if player_on_island:
        if move_forward:
            player.translate(Vector3(0, 0, -4.0 * delta))
        elif move_back:
            player.translate(Vector3(0, 0, 4.0 * delta))
        if turn_left:
            player.rotate_y(1.8 * delta)
        if turn_right:
            player.rotate_y(-1.8 * delta)
        return
    if move_forward:
        ship_speed = min(ship_speed + 7.0 * delta, MAX_SPEED)
    elif move_back:
        ship_speed = max(ship_speed - 7.0 * delta, -3.0)
    else:
        ship_speed = move_toward(ship_speed, 0.0, 2.0 * delta)
    if turn_left:
        ship.rotate_y(1.2 * delta)
    if turn_right:
        ship.rotate_y(-1.2 * delta)
    ship.translate(Vector3(0, 0, -ship_speed * delta))
    ship.position.y = sin(Time.get_ticks_msec() * 0.0018) * 0.12

func _follow_camera(delta: float) -> void:
    var target := player if player_on_island else ship
    var desired := target.global_position + Vector3(0, 8, 13)
    camera.global_position = camera.global_position.lerp(desired, min(delta * 3.0, 1.0))
    camera.look_at(target.global_position + Vector3(0, 1, 0), Vector3.UP)

func _toggle_player() -> void:
    if not player_on_island:
        if ship.global_position.distance_to(Vector3(0, 0, -19)) > 18.0:
            _set_status("Dekati pulau terlebih dahulu!")
            return
        player_on_island = true
        player.visible = true
        player.global_position = ship.global_position + Vector3(2, 0.8, -2)
        ship_speed = 0
        _set_status("Kamu turun ke pulau. Jelajahi dan cari peti!")
    else:
        player_on_island = false
        player.visible = false
        _set_status("Kamu kembali ke kapal.")

func _open_chest() -> void:
    if not player_on_island:
        _set_status("Turun dari kapal untuk membuka peti.")
        return
    if player.global_position.distance_to(chest.global_position) > 4.0:
        _set_status("Kamu masih terlalu jauh dari peti!")
        return
    if chest_opened:
        _set_status("Peti ini sudah kosong. Telur tersimpan di tas.")
        return
    chest_opened = true
    egg_count += 1
    inventory_label.text = "Tas telur: %d  |  Telur: Common" % egg_count
    chest.scale = Vector3(1, 0.65, 1)
    _set_status("Kamu mendapatkan Telur Common: Kekuatan Angin!")

func _set_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message
