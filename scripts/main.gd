extends Node3D

var player: CharacterBody3D
var ship: CharacterBody3D
var camera: Camera3D
var spring: SpringArm3D
var chest: StaticBody3D

var status_label: Label
var inventory_label: Label
var speed_label: Label
var board_button: Button
var chest_button: Button
var run_button: Button
var walk_button: Button
var jump_button: Button

var joystick_base: Panel
var joystick_knob: Panel

var move_input := Vector2.ZERO
var joystick_index := -1
var look_index := -1

var running := false
var jump_requested := false
var on_ship := false
var chest_opened := false
var egg_count := 0

var mountain_center := Vector3(50, 0, -55)
var mountain_radius := 34.0
var mountain_height := 23.0

var grass_mat: StandardMaterial3D
var mountain_mat: StandardMaterial3D
var dirt_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D
var roof_mat: StandardMaterial3D
var leaf_mat: StandardMaterial3D

func _ready():
	_make_materials()
	_make_environment()
	_make_island()
	_make_mountain()
	_make_village()
	_make_forest()
	_make_dock()
	_make_ship()
	_make_player()
	_make_chest()
	_make_camera()
	_make_ui()

func _make_materials():
	grass_mat = _material(Color(0.27, 0.48, 0.18))
	mountain_mat = _material(Color(0.30, 0.34, 0.22))
	dirt_mat = _material(Color(0.49, 0.34, 0.19))
	wood_mat = _material(Color(0.46, 0.29, 0.14))
	roof_mat = _material(Color(0.47, 0.16, 0.10))
	leaf_mat = _material(Color(0.12, 0.38, 0.12))

func _material(c: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m

func _make_environment():
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.65, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.90)
	env.ambient_light_energy = 1.0
	world.environment = env
	add_child(world)

	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.8
	add_child(sun)

	var water = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(2000, 2000)
	water.mesh = plane
	water.position.y = -0.5
	water.material_override = _material(Color(0.06, 0.39, 0.67))
	add_child(water)

func _make_island():
	var island = StaticBody3D.new()
	add_child(island)

	var mesh = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.top_radius = 90
	cylinder.bottom_radius = 84
	cylinder.height = 2
	cylinder.radial_segments = 96
	mesh.mesh = cylinder
	mesh.position.y = -1
	mesh.material_override = grass_mat
	island.add_child(mesh)

	var collision = CollisionShape3D.new()
	var shape = CylinderShape3D.new()
	shape.radius = 90
	shape.height = 2
	collision.shape = shape
	collision.position.y = -1
	island.add_child(collision)

func _mountain_y(x: float, z: float) -> float:
	var dx = x - mountain_center.x
	var dz = z - mountain_center.z
	var r = sqrt(dx * dx + dz * dz)

	if r >= mountain_radius:
		return 0.12

	var angle = atan2(dz, dx)
	var base = 1.0 - r / mountain_radius

	var uneven = sin(angle * 5.0 + r * 0.13) * 1.2
	uneven += cos(angle * 3.0 - r * 0.22) * 0.7
	uneven *= sin(PI * r / mountain_radius)

	return 0.12 + maxf(0.0, mountain_height * base + uneven)

func _mountain_normal(x: float, z: float) -> Vector3:
	var e = 0.25
	var left = _mountain_y(x - e, z)
	var right = _mountain_y(x + e, z)
	var back = _mountain_y(x, z - e)
	var front = _mountain_y(x, z + e)

	return Vector3(
		left - right,
		e * 2.0,
		back - front
	).normalized()

func _mountain_color(x: float, z: float) -> Color:
	var dx = x - mountain_center.x
	var dz = z - mountain_center.z
	var r = sqrt(dx * dx + dz * dz)
	var angle = atan2(dz, dx)

	var trail = fposmod(
		angle - r * 0.30 + PI,
		TAU
	) - PI

	if absf(trail) < 0.12 and r > 2:
		return Color(0.51, 0.35, 0.19)

	var h = _mountain_y(x, z)

	if h > 16:
		return Color(0.42, 0.43, 0.38)
	elif h > 9:
		return Color(0.29, 0.37, 0.22)

	return Color(0.25, 0.43, 0.17)

func _mountain_vertex(
	st: SurfaceTool,
	x: float,
	z: float
):
	st.set_normal(_mountain_normal(x, z))
	st.set_color(_mountain_color(x, z))
	st.add_vertex(Vector3(x, _mountain_y(x, z), z))

func _make_mountain():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step = 1.0
	var size = 38

	for ix in range(-size, size):
		for iz in range(-size, size):
			var x = mountain_center.x + ix * step
			var z = mountain_center.z + iz * step

			var ax = x
			var az = z
			var bx = x + step
			var bz = z + step

			_mountain_vertex(st, ax, az)
			_mountain_vertex(st, bx, az)
			_mountain_vertex(st, bx, bz)

			_mountain_vertex(st, ax, az)
			_mountain_vertex(st, bx, bz)
			_mountain_vertex(st, ax, bz)

	var mesh = st.commit()

	var terrain_material = StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0

	var terrain = MeshInstance3D.new()
	terrain.mesh = mesh
	terrain.material_override = terrain_material
	add_child(terrain)

	var body = StaticBody3D.new()
	body.name = "MountainCollision"
	add_child(body)

	var collision = CollisionShape3D.new()
	var terrain_shape = mesh.create_trimesh_shape()
	terrain_shape.backface_collision = true
	collision.shape = terrain_shape
	body.add_child(collision)

	_make_cave()

func _make_cave():
	var cave = Node3D.new()
	cave.position = Vector3(50, 0.2, -20)
	add_child(cave)

	var rock_mat = _material(Color(0.25, 0.25, 0.23))
	var dark_mat = _material(Color(0.055, 0.05, 0.045))

	_box(cave, Vector3(-3, 2, -1),
		Vector3(2, 4, 4), rock_mat, true)

	_box(cave, Vector3(3, 2, -1),
		Vector3(2, 4, 4), rock_mat, true)

	_box(cave, Vector3(0, 4, -1),
		Vector3(8, 1.5, 4), rock_mat, true)

	_box(cave, Vector3(0, 2, -2.8),
		Vector3(4, 3.4, 0.15), dark_mat, false)

	_box(cave, Vector3(0, 0.1, 0),
		Vector3(5, 0.2, 5), rock_mat, true)

func _make_village():
	for z in [-12, -28, -44]:
		for x in [-10, 10, -22, 22]:
			_make_house(Vector3(x, 0, z))

	_box(
		self,
		Vector3(0, 0.06, -28),
		Vector3(3, 0.12, 48),
		dirt_mat,
		false
	)

func _make_house(pos: Vector3):
	var house = Node3D.new()
	house.position = pos
	add_child(house)

	var wall = _material(Color(0.77, 0.68, 0.51))
	var window = _material(Color(0.15, 0.37, 0.49))

	_box(house, Vector3(0, 0.15, 0),
		Vector3(7, 0.3, 6), wood_mat, true)

	_box(house, Vector3(-3.4, 1.65, 0),
		Vector3(0.25, 3, 6), wall, true)

	_box(house, Vector3(3.4, 1.65, 0),
		Vector3(0.25, 3, 6), wall, true)

	_box(house, Vector3(0, 1.65, -2.9),
		Vector3(7, 3, 0.25), wall, true)

	_box(house, Vector3(-2.4, 1.65, 2.9),
		Vector3(2, 3, 0.25), wall, true)

	_box(house, Vector3(2.4, 1.65, 2.9),
		Vector3(2, 3, 0.25), wall, true)

	_box(house, Vector3(0, 2.7, 2.9),
		Vector3(3, 0.9, 0.25), wall, true)

	var roof_left = _box(
		house,
		Vector3(-1.85, 3.8, 0),
		Vector3(4.3, 0.25, 7),
		roof_mat,
		true
	)
	roof_left.rotation.z = deg_to_rad(25)

	var roof_right = _box(
		house,
		Vector3(1.85, 3.8, 0),
		Vector3(4.3, 0.25, 7),
		roof_mat,
		true
	)
	roof_right.rotation.z = deg_to_rad(-25)

	_box(house, Vector3(-2, 1.8, 3.05),
		Vector3(1.2, 1, 0.1), window, false)

	_box(house, Vector3(2, 1.8, 3.05),
		Vector3(1.2, 1, 0.1), window, false)

	_box(house, Vector3(0, 0.12, 4),
		Vector3(4, 0.24, 2), wood_mat, true)

func _make_forest():
	var rng = RandomNumberGenerator.new()
	rng.seed = 57

	for i in range(190):
		var angle = rng.randf_range(0, TAU)
		var r = rng.randf_range(10, 32)

		var x = mountain_center.x + cos(angle) * r
		var z = mountain_center.z + sin(angle) * r
		var y = _mountain_y(x, z)

		var trail = fposmod(
			angle - r * 0.30 + PI,
			TAU
		) - PI

		if absf(trail) < 0.24:
			continue

		_make_tree(
			Vector3(x, y, z),
			rng.randf_range(0.7, 1.2)
		)

	for i in range(35):
		var x = rng.randf_range(-65, 30)
		var z = rng.randf_range(-65, 45)

		if absf(x) < 27 and z < -4:
			continue

		_make_tree(Vector3(x, 0, z), 1.0)

func _make_tree(pos: Vector3, scale_value: float):
	var tree = Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_value
	add_child(tree)

	_box(tree, Vector3(0, 1.4, 0),
		Vector3(0.45, 2.8, 0.45),
		wood_mat, true)

	for y in [2.5, 3.4, 4.2]:
		var leaves = MeshInstance3D.new()
		var cone = CylinderMesh.new()
		cone.top_radius = 0
		cone.bottom_radius = 2.0 - (y - 2.5) * 0.5
		cone.height = 2.4
		cone.radial_segments = 8
		leaves.mesh = cone
		leaves.position.y = y
		leaves.material_override = leaf_mat
		tree.add_child(leaves)

func _make_dock():
	var dock = Node3D.new()
	dock.position = Vector3(0, 0, 78)
	add_child(dock)

	_box(dock, Vector3(0, 0.3, 12),
		Vector3(5, 0.6, 30), wood_mat, true)

	for z in range(0, 28, 5):
		for x in [-2, 2]:
			_box(dock, Vector3(x, -0.5, z),
				Vector3(0.6, 2, 0.6), wood_mat, true)

func _make_ship():
	ship = CharacterBody3D.new()
	ship.position = Vector3(7, 0, 96)
	add_child(ship)

	var hull_mat = _material(Color(0.37, 0.18, 0.07))

	_box(ship, Vector3(0, 0.5, 0),
		Vector3(4, 1, 9), hull_mat, false)

	_box(ship, Vector3(0, 1.2, -1),
		Vector3(3.6, 1.2, 4), wood_mat, false)

	_box(ship, Vector3(0, 3, 0),
		Vector3(0.3, 6, 0.3), wood_mat, false)

	var sail = _box(
		ship,
		Vector3(1.4, 3.6, 0),
		Vector3(2.8, 3, 0.12),
		_material(Color(0.94, 0.91, 0.78)),
		false
	)
	sail.rotation.y = deg_to_rad(15)

	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(4, 1.5, 9)
	collision.shape = shape
	collision.position.y = 0.75
	ship.add_child(collision)

func _make_player():
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.1, 0)
	player.floor_max_angle = deg_to_rad(65)
	player.floor_snap_length = 0.35
	add_child(player)

	var collision = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	player.add_child(collision)

	var clothes = _material(Color(0.15, 0.35, 0.75))
	var skin = _material(Color(0.78, 0.53, 0.35))
	var pants = _material(Color(0.13, 0.15, 0.20))

	_box(player, Vector3(0, 1.1, 0),
		Vector3(0.65, 0.85, 0.35), clothes, false)

	_box(player, Vector3(0, 1.75, 0),
		Vector3(0.48, 0.48, 0.45), skin, false)

	for x in [-0.43, 0.43]:
		_box(player, Vector3(x, 1.05, 0),
			Vector3(0.22, 0.75, 0.25), skin, false)

	for x in [-0.17, 0.17]:
		_box(player, Vector3(x, 0.35, 0),
			Vector3(0.28, 0.7, 0.3), pants, false)

func _make_chest():
	chest = StaticBody3D.new()
	chest.position = Vector3(6, 0.5, -4)
	add_child(chest)

	_box(chest, Vector3.ZERO,
		Vector3(1.4, 1, 1), wood_mat, true)

	_box(chest, Vector3(0, 0.25, 0),
		Vector3(1.45, 0.15, 1.05),
		_material(Color(0.9, 0.68, 0.15)),
		false)

func _make_camera():
	var pivot = Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.4
	player.add_child(pivot)

	spring = SpringArm3D.new()
	spring.spring_length = 7
	spring.margin = 0.2
	spring.rotation.x = deg_to_rad(-20)
	pivot.add_child(spring)

	camera = Camera3D.new()
	camera.current = true
	spring.add_child(camera)

	spring.add_excluded_object(player.get_rid())

func _box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	material: Material,
	with_collision: bool
) -> MeshInstance3D:

	var mesh = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material

	if with_collision:
		var body = StaticBody3D.new()
		body.position = pos
		parent.add_child(body)
		body.add_child(mesh)

		var collision = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)

		return mesh

	mesh.position = pos
	parent.add_child(mesh)
	return mesh

func _make_ui():
	var ui = CanvasLayer.new()
	add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(20, 20)
	status_label.text = "Ocean Egg Adventure 0.5.7"
	ui.add_child(status_label)

	inventory_label = Label.new()
	inventory_label.position = Vector2(20, 55)
	inventory_label.text = "Telur: 0"
	ui.add_child(inventory_label)

	speed_label = Label.new()
	speed_label.position = Vector2(20, 90)
	speed_label.text = "Mode: JALAN"
	ui.add_child(speed_label)

	board_button = _button(
		ui, "Naik / Turun Kapal",
		Vector2(-230, -340)
	)
	board_button.pressed.connect(_board)

	chest_button = _button(
		ui, "Buka Peti",
		Vector2(-230, -280)
	)
	chest_button.pressed.connect(_open_chest)

	run_button = _button(
		ui, "LARI",
		Vector2(-230, -210)
	)
	run_button.pressed.connect(_run)

	walk_button = _button(
		ui, "JALAN",
		Vector2(-230, -145)
	)
	walk_button.pressed.connect(_walk)

	jump_button = _button(
		ui, "LOMPAT",
		Vector2(-230, -80)
	)
	jump_button.button_down.connect(_jump)

	_make_joystick(ui)

func _button(
	ui: CanvasLayer,
	label_text: String,
	offset: Vector2
) -> Button:

	var button = Button.new()
	button.text = label_text
	button.anchor_left = 1
	button.anchor_right = 1
	button.anchor_top = 1
	button.anchor_bottom = 1

	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = -20
	button.offset_bottom = offset.y + 55

	ui.add_child(button)
	return button

func _make_joystick(ui: CanvasLayer):
	joystick_base = Panel.new()

	joystick_base.anchor_top = 1
	joystick_base.anchor_bottom = 1

	joystick_base.offset_left = 30
	joystick_base.offset_top = -170
	joystick_base.offset_right = 170
	joystick_base.offset_bottom = -30

	joystick_base.modulate = Color(1, 1, 1, 0.65)
	ui.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.position = Vector2(45, 45)
	joystick_knob.size = Vector2(50, 50)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_knob)

	joystick_base.gui_input.connect(_joystick_input)

func _joystick_input(event: InputEvent):
	var center = Vector2(70, 70)

	if event is InputEventScreenTouch:
		if event.pressed:
			joystick_index = event.index
			_update_joystick(event.position - center)
		elif event.index == joystick_index:
			joystick_index = -1
			_update_joystick(Vector2.ZERO)

	elif event is InputEventScreenDrag:
		if event.index == joystick_index:
			_update_joystick(event.position - center)

	elif event is InputEventMouseButton:
		if event.pressed:
			_update_joystick(event.position - center)
		else:
			_update_joystick(Vector2.ZERO)

	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_update_joystick(event.position - center)

func _update_joystick(offset: Vector2):
	var limited = offset.limit_length(45)
	move_input = limited / 45.0
	joystick_knob.position = Vector2(45, 45) + limited

func _run():
	running = true
	speed_label.text = "Mode: LARI"

func _walk():
	running = false
	speed_label.text = "Mode: JALAN"

func _jump():
	jump_requested = true

func _board():
	if on_ship:
		on_ship = false
		player.visible = true
		player.global_position = ship.global_position + Vector3(6, 1, 0)
	else:
		if player.global_position.distance_to(ship.global_position) < 12:
			on_ship = true
			player.visible = false

func _open_chest():
	if chest_opened:
		return

	if player.global_position.distance_to(chest.global_position) < 4:
		chest_opened = true
		egg_count += 1
		inventory_label.text = "Telur: " + str(egg_count)
		status_label.text = "Kamu mendapatkan telur!"

func _unhandled_input(event: InputEvent):
	if event is InputEventScreenTouch:
		if event.pressed:
			look_index = event.index
		elif event.index == look_index:
			look_index = -1

	elif event is InputEventScreenDrag:
		if event.index == look_index:
			_rotate_camera(event.relative)

	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_rotate_camera(event.relative)

func _rotate_camera(relative: Vector2):
	var pivot = player.get_node("CameraPivot")

	pivot.rotation.y -= relative.x * 0.005
	spring.rotation.x -= relative.y * 0.005
	spring.rotation.x = clampf(
		spring.rotation.x,
		deg_to_rad(-75),
		deg_to_rad(15)
	)

func _physics_process(delta: float):
	if on_ship:
		_update_ship(delta)
		jump_requested = false
		return

	var keyboard = Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	var input_dir = move_input

	if keyboard.length() > input_dir.length():
		input_dir = keyboard

	var pivot = player.get_node("CameraPivot")
	var forward = -pivot.global_basis.z
	var right = pivot.global_basis.x

	forward.y = 0
	right.y = 0
	forward = forward.normalized()
	right = right.normalized()

	var direction = (
		right * input_dir.x -
		forward * input_dir.y
	).normalized()

	var speed = 4.5

	if running:
		speed = 8.0

	if direction.length() > 0:
		player.velocity.x = direction.x * speed
		player.velocity.z = direction.z * speed

		var target_angle = atan2(direction.x, direction.z)
		player.rotation.y = lerp_angle(
			player.rotation.y,
			target_angle,
			delta * 10
		)
	else:
		player.velocity.x = move_toward(
			player.velocity.x, 0, speed
		)
		player.velocity.z = move_toward(
			player.velocity.z, 0, speed
		)

	if not player.is_on_floor():
		player.velocity.y -= 24.0 * delta
	else:
		if jump_requested:
			player.velocity.y = 9.0

	jump_requested = false

	player.move_and_slide()

	board_button.visible = (
		player.global_position.distance_to(ship.global_position) < 12
	)

	chest_button.visible = (
		player.global_position.distance_to(chest.global_position) < 4
		and not chest_opened
	)

func _update_ship(delta: float):
	var forward = -ship.global_basis.z

	ship.velocity = forward * -move_input.y * 12.0
	ship.velocity.y = 0

	ship.rotation.y -= move_input.x * delta * 1.8

	ship.move_and_slide()

	board_button.visible = true
	chest_button.visible = false
	run_button.visible = false
	walk_button.visible = false
	jump_button.visible = false

func _process(_delta: float):
	if not on_ship:
		run_button.visible = true
		walk_button.visible = true
		jump_button.visible = true