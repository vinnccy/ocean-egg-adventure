extends Node3D

var player: CharacterBody3D
var ship: CharacterBody3D
var camera: Camera3D
var chest: StaticBody3D

var status_label: Label
var interact_button: Button
var power_button: Button
var joystick_base: Panel
var joystick_knob: Panel

var joystick := Vector2.ZERO
var joystick_touch := -1
var camera_touch := -1

var camera_yaw := 0.0
var camera_pitch := -0.25
var camera_distance := 7.0

var in_ship := false
var egg_owned := false
var ship_speed := 0.0
var wind_timer := 0.0

var nearest_object: Node3D
var nearest_type := ""

var npcs: Array[Node3D] = []

var npc_names := [
	"Kepala Desa",
	"Nelayan",
	"Pedagang",
	"Penjelajah",
	"Penjaga Gua"
]

var npc_dialogs := [
	"Selamat datang di pulau!",
	"Ada pulau rahasia di lautan.",
	"Toko kapal akan segera dibuka.",
	"Carilah telur di dalam gua.",
	"Telur Angin tersembunyi di sini."
]


func _ready() -> void:
	_make_ui()
	status_label.text = "Memuat karakter..."
	call_deferred("_build_world")


func _build_world() -> void:
	_make_player()
	_make_camera()

	status_label.text = "Membuat pulau..."
	await get_tree().process_frame

	_make_environment()

	status_label.text = "Membuat kapal..."
	await get_tree().process_frame

	_make_ship()

	status_label.text = "Membuat desa..."
	await get_tree().process_frame

	_make_village()

	status_label.text = "Membuat gunung..."
	await get_tree().process_frame

	_make_mountain()

	status_label.text = "Membuat gua..."
	await get_tree().process_frame

	_make_cave()

	status_label.text = "Jelajahi pulau dan cari Telur Angin!"


func _process(delta: float) -> void:
	if player == null or ship == null or camera == null:
		return

	if in_ship:
		_move_ship(delta)
	else:
		_move_player(delta)

	_update_camera(delta)
	_check_interaction()
	_update_wind(delta)


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat


func _box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	color: Color
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size

	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = _material(color)
	parent.add_child(obj)

	return obj


func _sphere(
	parent: Node3D,
	radius: float,
	pos: Vector3,
	color: Color
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6

	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = _material(color)
	parent.add_child(obj)

	return obj


func _solid_box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	color: Color
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 3
	parent.add_child(body)

	_box(body, size, Vector3.ZERO, color)

	var shape := BoxShape3D.new()
	shape.size = size

	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

	return body


func _solid_cylinder(
	parent: Node3D,
	radius: float,
	height: float,
	pos: Vector3,
	color: Color
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 3
	parent.add_child(body)

	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(color)
	body.add_child(visual)

	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height

	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

	return body


func _capsule(body: CharacterBody3D) -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6

	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)


# KARAKTER

func _make_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.3, 35)
	add_child(player)

	_capsule(player)

	var model := _character()
	model.position.y = -0.7
	player.add_child(model)


func _character() -> Node3D:
	var root := Node3D.new()

	var skin := Color("e3aa78")
	var shirt := Color("357ac7")

	_box(
		root,
		Vector3(0.7, 0.85, 0.4),
		Vector3(0, 0.9, 0),
		shirt
	)

	_sphere(
		root,
		0.36,
		Vector3(0, 1.65, 0),
		skin
	)

	_sphere(
		root,
		0.37,
		Vector3(0, 1.83, 0),
		Color("33251e")
	)

	_sphere(
		root,
		0.34,
		Vector3(0, 1.59, -0.05),
		skin
	)

	for side in [-1, 1]:
		_box(
			root,
			Vector3(0.2, 0.65, 0.2),
			Vector3(side * 0.44, 0.9, 0),
			skin
		)

		_box(
			root,
			Vector3(0.24, 0.65, 0.25),
			Vector3(side * 0.18, 0.2, 0),
			Color("344458")
		)

		_box(
			root,
			Vector3(0.28, 0.18, 0.4),
			Vector3(side * 0.18, -0.08, -0.08),
			Color("252525")
		)

	_box(
		root,
		Vector3(0.55, 0.65, 0.28),
		Vector3(0, 0.95, 0.32),
		Color("a97536")
	)

	return root


# PULAU

func _make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("79bce5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.8

	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.3
	add_child(sun)

	_box(
		self,
		Vector3(1000, 0.2, 1000),
		Vector3(0, -1, 0),
		Color("1689b5")
	)

	_solid_cylinder(
		self,
		65,
		0.8,
		Vector3(0, -0.4, -30),
		Color("e5c47b")
	)

	_solid_cylinder(
		self,
		58,
		0.8,
		Vector3(0, 0, -30),
		Color("4d9b45")
	)

	for i in range(20):
		var angle := float(i) * TAU / 20.0
		var radius := 47.0 + sin(float(i) * 2.7) * 4.0

		_make_tree(
			Vector3(
				cos(angle) * radius,
				0.4,
				-30 + sin(angle) * radius
			)
		)

	_solid_box(
		self,
		Vector3(5, 0.5, 38),
		Vector3(0, 0.2, 38),
		Color("79512f")
	)


func _make_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)

	_solid_cylinder(
		tree,
		0.4,
		5,
		Vector3(0, 2.5, 0),
		Color("79502c")
	)

	_sphere(
		tree,
		2.5,
		Vector3(0, 5.2, 0),
		Color("287b35")
	)

	_sphere(
		tree,
		2,
		Vector3(-1.5, 4.5, 0),
		Color("399343")
	)

	_sphere(
		tree,
		2,
		Vector3(1.5, 4.5, 0),
		Color("247035")
	)


# KAPAL

func _make_ship() -> void:
	ship = CharacterBody3D.new()
	ship.position = Vector3(7, 0.2, 42)
	ship.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(ship)

	_box(
		ship,
		Vector3(2.4, 1, 5),
		Vector3.ZERO,
		Color("714222")
	)

	_box(
		ship,
		Vector3(2, 0.15, 4.5),
		Vector3(0, 0.6, 0),
		Color("b17a42")
	)

	_box(
		ship,
		Vector3(0.2, 5, 0.2),
		Vector3(0, 3, 0),
		Color("50301b")
	)

	_box(
		ship,
		Vector3(0.05, 2.4, 1.8),
		Vector3(0.15, 3.3, -0.4),
		Color("f3eee0")
	)

	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 1, 5)

	var collision := CollisionShape3D.new()
	collision.shape = shape
	ship.add_child(collision)


func _move_ship(delta: float) -> void:
	ship_speed = move_toward(
		ship_speed,
		-joystick.y * 12,
		delta * 8
	)

	if abs(ship_speed) > 0.2:
		ship.rotation.y -= joystick.x * delta * 1.8 * sign(ship_speed)

	ship.velocity = -ship.global_basis.z * ship_speed
	ship.move_and_slide()

	if ship.get_slide_collision_count() > 0:
		ship_speed = 0


# DESA

func _make_village() -> void:
	var locations := [
		Vector3(-13, 0.4, -12),
		Vector3(13, 0.4, -12),
		Vector3(-13, 0.4, -30),
		Vector3(13, 0.4, -30)
	]

	for pos in locations:
		_make_house(pos)

	_solid_cylinder(
		self,
		2.5,
		1,
		Vector3(0, 0.9, -22),
		Color("888888")
	)

	for i in range(5):
		var npc := CharacterBody3D.new()
		npc.position = Vector3(-8 + i * 4, 1.3, -19)
		add_child(npc)

		_capsule(npc)

		var npc_model := _character()
		npc_model.position.y = -0.7
		npc.add_child(npc_model)

		npcs.append(npc)


func _make_house(pos: Vector3) -> void:
	var house := Node3D.new()
	house.position = pos
	add_child(house)

	var wood := Color("b98754")
	var roof := Color("9b4435")

	_solid_box(
		house,
		Vector3(6, 3.5, 0.4),
		Vector3(0, 1.75, 2.5),
		wood
	)

	_solid_box(
		house,
		Vector3(0.4, 3.5, 5),
		Vector3(-3, 1.75, 0),
		wood
	)

	_solid_box(
		house,
		Vector3(0.4, 3.5, 5),
		Vector3(3, 1.75, 0),
		wood
	)

	_solid_box(
		house,
		Vector3(2, 3.5, 0.4),
		Vector3(-2, 1.75, -2.5),
		wood
	)

	_solid_box(
		house,
		Vector3(2, 3.5, 0.4),
		Vector3(2, 1.75, -2.5),
		wood
	)

	_solid_box(
		house,
		Vector3(6.5, 0.4, 6),
		Vector3(0, 4.1, 0),
		roof
	)


# GUNUNG

func _make_mountain() -> void:
	var mountain := Node3D.new()
	mountain.position = Vector3(0, 0.4, -70)
	add_child(mountain)

	var mesh := CylinderMesh.new()
	mesh.top_radius = 1
	mesh.bottom_radius = 24
	mesh.height = 38

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 19
	visual.material_override = _material(Color("737b72"))
	mountain.add_child(visual)

	for i in range(10):
		_solid_box(
			self,
			Vector3(4, 1.5, 3),
			Vector3(
				sin(float(i) * 0.6) * 9,
				1.15 + float(i) * 1.5,
				-48.0 - float(i) * 2
			),
			Color("8b8974")
		)


# GUA

func _make_cave() -> void:
	var cave := Node3D.new()
	cave.position = Vector3(30, 0.4, -42)
	add_child(cave)

	var rock := Color("626969")

	_solid_box(
		cave,
		Vector3(3, 7, 14),
		Vector3(-4, 3.5, 0),
		rock
	)

	_solid_box(
		cave,
		Vector3(3, 7, 14),
		Vector3(4, 3.5, 0),
		rock
	)

	_solid_box(
		cave,
		Vector3(11, 3, 14),
		Vector3(0, 8, 0),
		rock
	)

	_solid_box(
		cave,
		Vector3(8, 7, 3),
		Vector3(0, 3.5, -7),
		rock
	)

	chest = _solid_box(
		cave,
		Vector3(1.4, 0.9, 1),
		Vector3(0, 0.5, -3),
		Color("a66a27")
	)

	_box(
		chest,
		Vector3(1.45, 0.15, 1.05),
		Vector3(0, 0.5, 0),
		Color("e8b83f")
	)


# KAMERA

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.position = player.position + Vector3(3, 3, 7)
	add_child(camera)

	camera.current = true
	camera.look_at(player.global_position + Vector3.UP)


func _update_camera(delta: float) -> void:
	var target: Node3D = player

	if in_ship:
		target = ship

	var focus := target.global_position + Vector3.UP * 1.2

	var offset := Vector3(0, 0, camera_distance)
	offset = offset.rotated(Vector3.RIGHT, camera_pitch)
	offset = offset.rotated(Vector3.UP, camera_yaw)

	var desired := focus + offset

	var query := PhysicsRayQueryParameters3D.create(focus, desired)
	query.collision_mask = 2
	query.exclude = [player.get_rid(), ship.get_rid()]

	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if not result.is_empty():
		desired = result.position + result.normal * 0.3

	camera.global_position = camera.global_position.lerp(
		desired,
		min(delta * 12.0, 1.0)
	)

	camera.look_at(focus)


# GERAK PEMAIN

func _move_player(delta: float) -> void:
	var input := Vector3(joystick.x, 0, joystick.y)
	var direction := input.rotated(Vector3.UP, camera_yaw)

	if direction.length() > 0.05:
		player.velocity.x = direction.x * 5
		player.velocity.z = direction.z * 5

		var angle := atan2(direction.x, direction.z)

		player.rotation.y = lerp_angle(
			player.rotation.y,
			angle,
			delta * 10
		)
	else:
		player.velocity.x = move_toward(
			player.velocity.x,
			0,
			delta * 20
		)

		player.velocity.z = move_toward(
			player.velocity.z,
			0,
			delta * 20
		)

	if not player.is_on_floor():
		player.velocity.y -= 18 * delta
	else:
		player.velocity.y = 0

	player.move_and_slide()

	if player.position.y < -4:
		player.position = Vector3(0, 2, 35)
		player.velocity = Vector3.ZERO


# INTERAKSI

func _check_interaction() -> void:
	nearest_object = null
	nearest_type = ""

	var target: Node3D = player

	if in_ship:
		target = ship

	if target.global_position.distance_to(ship.global_position) < 5:
		nearest_object = ship
		nearest_type = "ship"

	if not in_ship:
		if is_instance_valid(chest) and not egg_owned:
			if player.global_position.distance_to(chest.global_position) < 3:
				nearest_object = chest
				nearest_type = "chest"

		for npc in npcs:
			if player.global_position.distance_to(npc.global_position) < 3:
				nearest_object = npc
				nearest_type = "npc"

	interact_button.visible = nearest_object != null

	match nearest_type:
		"ship":
			interact_button.text = "Turun" if in_ship else "Naik kapal"
		"chest":
			interact_button.text = "Buka peti"
		"npc":
			interact_button.text = "Bicara"


func _interact() -> void:
	match nearest_type:
		"ship":
			in_ship = not in_ship
			player.visible = not in_ship

			if in_ship:
				player.position = ship.position + Vector3.UP * 3
			else:
				player.position = ship.position + ship.global_basis.x * 4
				player.position.y = 2

		"chest":
			egg_owned = true

			if is_instance_valid(chest):
				chest.queue_free()

			power_button.visible = true
			status_label.text = "Mendapatkan Telur Angin!"

		"npc":
			var index := npcs.find(nearest_object)

			if index >= 0:
				status_label.text = (
					npc_names[index] + ": " + npc_dialogs[index]
				)


# KEKUATAN ANGIN

func _use_power() -> void:
	if egg_owned:
		wind_timer = 2.0
		status_label.text = "Kekuatan Angin aktif!"


func _update_wind(delta: float) -> void:
	if wind_timer <= 0:
		return

	wind_timer -= delta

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

	var tween := create_tween()

	tween.tween_property(
		particle,
		"position:y",
		particle.position.y + 3,
		0.8
	)

	tween.parallel().tween_property(
		particle,
		"scale",
		Vector3.ZERO,
		0.8
	)

	tween.tween_callback(particle.queue_free)


# ANTARMUKA

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(20, 20)
	status_label.size = Vector2(850, 100)
	status_label.text = "Memuat game..."
	status_label.add_theme_font_size_override("font_size", 24)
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


# KONTROL SENTUH

func _unhandled_input(event: InputEvent) -> void:
	if player == null:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < 350 and joystick_touch == -1:
				joystick_touch = event.index

				joystick_base.position = (
					event.position - Vector2(70, 70)
				)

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

			joystick_knob.position = (
				Vector2(45, 45) + movement
			)

		elif event.index == camera_touch:
			camera_yaw -= event.relative.x * 0.008
			camera_pitch -= event.relative.y * 0.006

			camera_pitch = clamp(
				camera_pitch,
				-1.0,
				0.2
			)

	if event is InputEventMagnifyGesture:
		camera_distance /= event.factor

		camera_distance = clamp(
			camera_distance,
			2.5,
			12.0
		)