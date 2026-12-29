extends Node3D

# OCEAN EGG ADVENTURE 0.5.8

const ISLAND_RADIUS: float = 90.0
const MOUNTAIN_RADIUS: float = 32.0
const MOUNTAIN_HEIGHT: float = 24.0
const MOUNTAIN_CENTER := Vector3(48, 0, -65)

var ship: CharacterBody3D
var player: CharacterBody3D
var camera: Camera3D
var chest: StaticBody3D
var chest_lid: Node3D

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
var bag_label: Label

var on_island: bool = false
var chest_opened: bool = false
var bag_open: bool = false
var running: bool = false
var egg_count: int = 0
var jump_requested: bool = false

var joystick := Vector2.ZERO
var joystick_id: int = -1
var camera_touch_id: int = -1
var joystick_center := Vector2.ZERO

var camera_yaw: float = 0.0
var camera_pitch: float = 0.3
var zoom_distance: float = 6.0
var ship_speed: float = 0.0


func _ready() -> void:
	_make_world()
	_make_island()
	_make_village()
	_make_mountain()
	_make_dock()
	_make_ship()
	_make_player()
	_make_chest()
	_make_camera()
	_make_ui()
	_update_ui()


func _physics_process(delta: float) -> void:
	if bag_open:
		return

	if on_island:
		_move_player(delta)
	else:
		_move_ship(delta)


func _process(delta: float) -> void:
	_camera_follow(delta)
	_update_ui()

	if chest_opened:
		chest_lid.rotation.x = lerp(
			chest_lid.rotation.x,
			-1.3,
			min(delta * 8.0, 1.0)
		)

	ui.queue_redraw()


# ==================================================
# MATERIAL
# ==================================================

func _material(color: Color) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	return mat


func _box(
	parent: Node,
	position: Vector3,
	size: Vector3,
	color: Color,
	solid: bool = false
) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	root.position = position

	var mesh = BoxMesh.new()
	mesh.size = size

	var visual = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(color)
	root.add_child(visual)

	if solid:
		var body = StaticBody3D.new()
		root.add_child(body)

		var shape = BoxShape3D.new()
		shape.size = size

		var collision = CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)

	return root


func _sphere(
	parent: Node,
	position: Vector3,
	radius: float,
	color: Color
) -> MeshInstance3D:
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0

	var visual = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(color)
	parent.add_child(visual)
	visual.position = position

	return visual


# ==================================================
# WORLD
# ==================================================

func _make_world() -> void:
	var world = WorldEnvironment.new()
	var environment = Environment.new()

	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.48, 0.75, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.85)
	environment.ambient_light_energy = 1.2

	world.environment = environment
	add_child(world)

	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.4
	add_child(sun)

	_box(
		self,
		Vector3(0, -0.4, 0),
		Vector3(500, 0.2, 500),
		Color(0.03, 0.42, 0.65)
	)


# ==================================================
# ISLAND
# ==================================================

func _make_island() -> void:
	var body = StaticBody3D.new()
	body.position = Vector3(0, 0, -25)
	add_child(body)

	var mesh = CylinderMesh.new()
	mesh.top_radius = ISLAND_RADIUS
	mesh.bottom_radius = ISLAND_RADIUS
	mesh.height = 1.0
	mesh.radial_segments = 96

	var visual = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(Color(0.23, 0.55, 0.19))
	body.add_child(visual)

	var shape = CylinderShape3D.new()
	shape.radius = ISLAND_RADIUS
	shape.height = 1.0

	var collision = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

	# Jalan desa
	_box(
		self,
		Vector3(0, 0.56, -25),
		Vector3(5, 0.12, 75),
		Color(0.48, 0.34, 0.22)
	)

	for z in [-12.0, -28.0, -44.0]:
		_box(
			self,
			Vector3(0, 0.57, z),
			Vector3(48, 0.12, 3),
			Color(0.48, 0.34, 0.22)
		)


# ==================================================
# TREE
# ==================================================

func _tree(position: Vector3, tree_scale: float) -> void:
	var tree = Node3D.new()
	add_child(tree)
	tree.position = position
	tree.scale = Vector3.ONE * tree_scale

	_box(
		tree,
		Vector3(0, 1.5, 0),
		Vector3(0.55, 3, 0.55),
		Color(0.31, 0.18, 0.08),
		true
	)

	for i in range(3):
		var leaves = CylinderMesh.new()
		leaves.top_radius = 0.0
		leaves.bottom_radius = 1.5 - float(i) * 0.2
		leaves.height = 2.5

		var visual = MeshInstance3D.new()
		visual.mesh = leaves
		visual.material_override = _material(
			Color(
				0.12,
				0.38 + float(i) * 0.05,
				0.12
			)
		)

		tree.add_child(visual)
		visual.position.y = 3.0 + float(i) * 1.1


# ==================================================
# HOUSE
# ==================================================

func _gable(parent: Node, z: float) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var a = Vector3(-2.1, 3.0, z)
	var b = Vector3(2.1, 3.0, z)
	var c = Vector3(0, 4.45, z)

	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

	st.generate_normals()

	var visual = MeshInstance3D.new()
	visual.mesh = st.commit()

	var mat = _material(Color(0.62, 0.43, 0.27))
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = mat

	parent.add_child(visual)


func _house(position: Vector3) -> void:
	var house = Node3D.new()
	add_child(house)
	house.position = position

	var wall = Color(0.72, 0.58, 0.39)
	var roof_color = Color(0.48, 0.17, 0.12)

	# Fond
	_box(
		house,
		Vector3(0, 1.5, -2),
		Vector3(4.2, 3, 0.2),
		wall,
		true
	)

	# Murs latéraux
	for x in [-2.0, 2.0]:
		_box(
			house,
			Vector3(x, 1.5, 0),
			Vector3(0.2, 3, 4.2),
			wall,
			true
		)

	# Façade avec véritable ouverture
	for x in [-1.35, 1.35]:
		_box(
			house,
			Vector3(x, 1.5, 2),
			Vector3(1.5, 3, 0.2),
			wall,
			true
		)

	_box(
		house,
		Vector3(0, 2.75, 2),
		Vector3(1.2, 0.5, 0.2),
		wall,
		true
	)

	# Porte visuelle sans collision
	_box(
		house,
		Vector3(0, 1.15, 2.06),
		Vector3(1.1, 2.3, 0.08),
		Color(0.30, 0.16, 0.08)
	)

	# Atap miring
	var left_roof = _box(
		house,
		Vector3(-1.05, 3.65, 0),
		Vector3(2.65, 0.22, 4.8),
		roof_color,
		true
	)
	left_roof.rotation_degrees.z = 35

	var right_roof = _box(
		house,
		Vector3(1.05, 3.65, 0),
		Vector3(2.65, 0.22, 4.8),
		roof_color,
		true
	)
	right_roof.rotation_degrees.z = -35

	# Menutup sisi depan dan belakang atap
	_gable(house, 2.05)
	_gable(house, -2.05)

	# Teras
	_box(
		house,
		Vector3(0, 0.08, 2.8),
		Vector3(4.4, 0.16, 1.5),
		Color(0.48, 0.32, 0.20),
		true
	)

	# Jendela
	for x in [-1.35, 1.35]:
		_box(
			house,
			Vector3(x, 1.75, 2.12),
			Vector3(0.65, 0.65, 0.08),
			Color(0.35, 0.65, 0.75)
		)


func _make_village() -> void:
	for z in [-12.0, -28.0, -44.0]:
		for x in [-21.0, -9.0, 9.0, 21.0]:
			_house(Vector3(x, 0.5, z))

	# Hutan
	var rng = RandomNumberGenerator.new()
	rng.seed = 5868

	for i in range(190):
		var x = rng.randf_range(-82, 82)
		var z = rng.randf_range(-100, 50)
		var p = Vector3(x, 0.5, z)

		if p.distance_to(Vector3(0, 0.5, -25)) > 85:
			continue

		# Hindari jalan dan rumah
		if abs(x) < 26 and z > -53 and z < 0:
			continue

		if abs(x) < 3:
			continue

		var mountain_distance = Vector2(
			x - MOUNTAIN_CENTER.x,
			z - MOUNTAIN_CENTER.z
		).length()

		if mountain_distance < MOUNTAIN_RADIUS:
			continue

		_tree(p, rng.randf_range(0.75, 1.3))


# ==================================================
# MOUNTAIN AND DIRT TRAIL
# ==================================================

func _trail_distance(radius: float, angle: float) -> float:
	var wrapped = fposmod(angle, TAU)

	var r1 = wrapped * 5.0 + 1.5
	var r2 = r1 + TAU * 5.0

	return min(
		abs(radius - r1),
		abs(radius - r2)
	)


func _mountain_height(radius: float, angle: float) -> float:
	var t = clampf(
		1.0 - radius / MOUNTAIN_RADIUS,
		0.0,
		1.0
	)

	var height = 0.5 + MOUNTAIN_HEIGHT * pow(t, 1.3)

	height += sin(angle * 7.0 + radius * 0.3) * t
	height += cos(angle * 11.0 - radius * 0.2) * t

	if _trail_distance(radius, angle) < 1.8:
		height -= 0.15

	return max(height, 0.5)


func _mountain_point(radius: float, angle: float) -> Vector3:
	return MOUNTAIN_CENTER + Vector3(
		sin(angle) * radius,
		_mountain_height(radius, angle),
		cos(angle) * radius
	)


func _mountain_vertex(
	st: SurfaceTool,
	point: Vector3,
	radius: float,
	angle: float
) -> void:
	var trail = _trail_distance(radius, angle) < 1.8

	if trail:
		st.set_color(Color(0.47, 0.32, 0.18))
	elif radius > 23:
		st.set_color(Color(0.22, 0.44, 0.18))
	elif radius > 10:
		st.set_color(Color(0.35, 0.37, 0.28))
	else:
		st.set_color(Color(0.52, 0.53, 0.52))

	st.add_vertex(point)


func _make_mountain() -> void:
	var rings: int = 64
	var segments: int = 128

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ring in range(rings):
		var r0 = MOUNTAIN_RADIUS * float(ring) / float(rings)
		var r1 = MOUNTAIN_RADIUS * float(ring + 1) / float(rings)

		for segment in range(segments):
			var a0 = TAU * float(segment) / float(segments)
			var a1 = TAU * float(segment + 1) / float(segments)
			var middle = (a0 + a1) * 0.5

			# Memotong bagian depan gunung
			# agar gua memiliki ruang kosong.
			var cave_opening = (
				r1 > 22.0
				and abs(wrapf(middle, -PI, PI)) < 0.22
			)

			if cave_opening:
				continue

			var p0 = _mountain_point(r0, a0)
			var p1 = _mountain_point(r1, a1)
			var p2 = _mountain_point(r0, a1)
			var p3 = _mountain_point(r1, a0)

			_mountain_vertex(st, p0, r0, a0)
			_mountain_vertex(st, p1, r1, a1)
			_mountain_vertex(st, p2, r0, a1)

			_mountain_vertex(st, p0, r0, a0)
			_mountain_vertex(st, p3, r1, a0)
			_mountain_vertex(st, p1, r1, a1)

	st.generate_normals()

	var terrain_mesh = st.commit()
	var visual = MeshInstance3D.new()
	visual.mesh = terrain_mesh

	var terrain_material = StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = terrain_material
	add_child(visual)

	var terrain_body = StaticBody3D.new()
	add_child(terrain_body)

	var terrain_shape: ConcavePolygonShape3D = terrain_mesh.create_trimesh_shape()
	terrain_shape.backface_collision = true

	var collision = CollisionShape3D.new()
	collision.shape = terrain_shape
	terrain_body.add_child(collision)

	_make_cave()

	# Hutan di lereng luar gunung
	for i in range(32):
		var angle = TAU * float(i) / 32.0

		if abs(wrapf(angle, -PI, PI)) < 0.35:
			continue

		var radius = 27.0
		var point = _mountain_point(radius, angle)
		_tree(point, 0.65)


# ==================================================
# CAVE
# ==================================================

func _make_cave() -> void:
	var cave = Node3D.new()
	add_child(cave)

	cave.position = MOUNTAIN_CENTER + Vector3(0, 0, 26)

	var rock = Color(0.28, 0.29, 0.28)
	var floor_color = Color(0.24, 0.23, 0.20)

	# Lantai, berada tepat di atas permukaan pulau
	_box(
		cave,
		Vector3(0, 0.55, 0),
		Vector3(9, 0.1, 15),
		floor_color,
		true
	)

	# Dinding kiri
	_box(
		cave,
		Vector3(-4.6, 2.5, 0),
		Vector3(1, 4, 15),
		rock,
		true
	)

	# Dinding kanan
	_box(
		cave,
		Vector3(4.6, 2.5, 0),
		Vector3(1, 4, 15),
		rock,
		true
	)

	# Langit-langit
	_box(
		cave,
		Vector3(0, 4.7, 0),
		Vector3(10, 0.4, 15),
		rock,
		true
	)

	# Cahaya di dalam gua
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 3.5, -2)
	lamp.light_color = Color(1, 0.75, 0.35)
	lamp.light_energy = 1.5
	lamp.omni_range = 12
	cave.add_child(lamp)


# ==================================================
# DOCK
# ==================================================

func _make_dock() -> void:
	var wood = Color(0.48, 0.30, 0.15)

	_box(
		self,
		Vector3(0, 0.5, 65),
		Vector3(4.5, 0.2, 22),
		wood,
		true
	)

	_box(
		self,
		Vector3(0, 0.5, 75),
		Vector3(10, 0.2, 5),
		wood,
		true
	)

	for z in [56.0, 61.0, 66.0, 71.0, 75.0]:
		for x in [-1.9, 1.9]:
			_box(
				self,
				Vector3(x, -0.1, z),
				Vector3(0.35, 1.5, 0.35),
				Color(0.32, 0.19, 0.08),
				true
			)


# ==================================================
# SHIP
# ==================================================

func _make_ship() -> void:
	ship = CharacterBody3D.new()
	ship.name = "Ship"

	# Di laut, bukan di dalam pulau
	ship.position = Vector3(8, 0, 80)
	ship.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(ship)

	_box(
		ship,
		Vector3(0, 0.3, 0),
		Vector3(2.2, 0.6, 5),
		Color(0.45, 0.25, 0.10)
	)

	_box(
		ship,
		Vector3(0, 0.65, 0),
		Vector3(2.5, 0.15, 5.2),
		Color(0.62, 0.43, 0.22)
	)

	_box(
		ship,
		Vector3(0, 2, 0),
		Vector3(0.12, 3, 0.12),
		Color(0.25, 0.16, 0.08)
	)

	_box(
		ship,
		Vector3(0.5, 2.2, 0),
		Vector3(0.08, 2.2, 2.6),
		Color(0.95, 0.90, 0.75)
	)

	var shape = BoxShape3D.new()
	shape.size = Vector3(2.2, 0.8, 5)

	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.4
	ship.add_child(collision)


func _move_ship(delta: float) -> void:
	var throttle = -joystick.y

	ship_speed = lerp(
		ship_speed,
		throttle * 8.0,
		min(delta * 2.5, 1.0)
	)

	if abs(joystick.x) > 0.1:
		ship.rotation.y -= joystick.x * delta * 1.8

	var forward = -ship.global_basis.z

	ship.velocity = forward * ship_speed
	ship.move_and_slide()

	ship.position.y = 0


# ==================================================
# PLAYER
# ==================================================

func _make_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.2, 72)
	player.floor_max_angle = deg_to_rad(65)
	player.floor_snap_length = 0.3
	add_child(player)

	var shape = CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8

	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	player.add_child(collision)

	# Badan karakter
	_box(
		player,
		Vector3(0, 1.05, 0),
		Vector3(0.65, 0.8, 0.35),
		Color(0.18, 0.45, 0.75)
	)

	# Kepala
	_sphere(
		player,
		Vector3(0, 1.75, 0),
		0.3,
		Color(0.85, 0.65, 0.45)
	)

	# Tangan
	for x in [-0.43, 0.43]:
		_box(
			player,
			Vector3(x, 1.05, 0),
			Vector3(0.2, 0.7, 0.25),
			Color(0.85, 0.65, 0.45)
		)

	# Kaki
	for x in [-0.17, 0.17]:
		_box(
			player,
			Vector3(x, 0.4, 0),
			Vector3(0.25, 0.8, 0.3),
			Color(0.15, 0.18, 0.22)
		)

	player.visible = false


func _move_player(delta: float) -> void:
	var direction = Vector3(
		joystick.x,
		0,
		joystick.y
	).rotated(Vector3.UP, camera_yaw)

	var speed = 9.0 if running else 5.0

	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed

	if direction.length() > 0.1:
		var target_angle = atan2(
			-direction.x,
			-direction.z
		)

		player.rotation.y = lerp_angle(
			player.rotation.y,
			target_angle,
			min(delta * 12.0, 1.0)
		)

	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	elif jump_requested:
		player.velocity.y = 8.0

	jump_requested = false
	player.move_and_slide()


func _jump() -> void:
	if on_island and not bag_open:
		jump_requested = true


func _run() -> void:
	running = true


func _walk() -> void:
	running = false


# ==================================================
# CHEST
# ==================================================

func _make_chest() -> void:
	chest = StaticBody3D.new()
	chest.position = Vector3(12, 0.5, -25)
	add_child(chest)

	var wood = Color(0.48, 0.25, 0.08)

	_box(
		chest,
		Vector3(0, 0.4, 0),
		Vector3(1.2, 0.8, 0.8),
		wood
	)

	var shape = BoxShape3D.new()
	shape.size = Vector3(1.2, 0.8, 0.8)

	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.4
	chest.add_child(collision)

	chest_lid = Node3D.new()
	chest.add_child(chest_lid)
	chest_lid.position = Vector3(0, 0.8, -0.4)

	_box(
		chest_lid,
		Vector3(0, 0.15, 0.4),
		Vector3(1.3, 0.3, 0.9),
		Color(0.60, 0.34, 0.10)
	)


func _open_chest() -> void:
	if chest_opened:
		return

	if player.global_position.distance_to(
		chest.global_position
	) > 3.5:
		return

	chest_opened = true
	egg_count += 1


# ==================================================
# CAMERA
# ==================================================

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 65
	camera.position = Vector3(8, 5, 92)
	add_child(camera)


func _camera_follow(delta: float) -> void:
	var target: Node3D = player
	var distance: float = zoom_distance
	var focus = player.global_position + Vector3.UP * 1.4

	if not on_island:
		target = ship
		distance = 13.0
		focus = ship.global_position + Vector3.UP * 1.0

	var offset = Vector3(
		0,
		sin(camera_pitch) * distance,
		cos(camera_pitch) * distance
	)

	offset = offset.rotated(
		Vector3.UP,
		camera_yaw
	)

	var desired = focus + offset

	var query = PhysicsRayQueryParameters3D.create(
		focus,
		desired
	)

	query.exclude = [
		player.get_rid(),
		ship.get_rid()
	]

	var hit = get_world_3d().direct_space_state.intersect_ray(query)

	if not hit.is_empty():
		desired = hit["position"] + hit["normal"] * 0.35

	camera.global_position = camera.global_position.lerp(
		desired,
		min(delta * 12.0, 1.0)
	)

	camera.look_at(focus, Vector3.UP)


# ==================================================
# BOARD AND DISEMBARK
# ==================================================

func _toggle_board() -> void:
	if not on_island:
		ship_speed = 0
		on_island = true

		player.global_position = (
			ship.global_position
			+ ship.global_basis.x * -3.5
			+ Vector3.UP * 1.5
		)

		player.velocity = Vector3.ZERO
		player.visible = true
	else:
		if player.global_position.distance_to(
			ship.global_position
		) > 9.0:
			return

		on_island = false
		player.visible = false
		ship_speed = 0


# ==================================================
# INPUT
# ==================================================

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == joystick_id:
				joystick_id = -1
				joystick = Vector2.ZERO

			if event.index == camera_touch_id:
				camera_touch_id = -1


func _unhandled_input(event: InputEvent) -> void:
	if bag_open:
		return

	var screen = get_viewport().get_visible_rect().size

	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen.x * 0.45:
				if joystick_id == -1:
					joystick_id = event.index
					joystick_center = event.position
			elif camera_touch_id == -1:
				camera_touch_id = event.index

	elif event is InputEventScreenDrag:
		if event.index == joystick_id:
			joystick = (
				event.position - joystick_center
			).limit_length(60) / 60.0

		elif event.index == camera_touch_id:
			camera_yaw -= event.relative.x * 0.005

			# Usap ke atas = kamera melihat ke atas
			camera_pitch = clampf(
				camera_pitch + event.relative.y * 0.004,
				-0.55,
				1.1
			)

		get_viewport().set_input_as_handled()


# ==================================================
# UI
# ==================================================

func _circle_style(color: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()

	style.bg_color = color

	style.corner_radius_top_left = 100
	style.corner_radius_top_right = 100
	style.corner_radius_bottom_left = 100
	style.corner_radius_bottom_right = 100

	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2

	style.border_color = Color(1, 1, 1, 0.7)

	return style


func _round_button(
	text: String,
	index: int,
	callback: Callable
) -> Button:
	var button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE

	ui.add_child(button)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)

	var x = -70.0 - float(index) * 80.0

	button.offset_left = x - 34
	button.offset_right = x + 34
	button.offset_top = -120
	button.offset_bottom = -52

	button.add_theme_font_size_override(
		"font_size",
		14
	)

	var normal = _circle_style(
		Color(0.08, 0.10, 0.14, 0.65)
	)

	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color(0.20, 0.60, 0.90, 0.90)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover", normal)

	button.pressed.connect(callback)

	return button


func _make_ui() -> void:
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

	ui.draw.connect(_draw_joystick)

	status_label = Label.new()
	status_label.position = Vector2(20, 20)
	ui.add_child(status_label)

	inventory_label = Label.new()
	inventory_label.position = Vector2(20, 50)
	ui.add_child(inventory_label)

	speed_label = Label.new()
	speed_label.position = Vector2(20, 80)
	ui.add_child(speed_label)

	board_button = Button.new()
	board_button.text = "Turun Kapal"
	board_button.focus_mode = Control.FOCUS_NONE
	ui.add_child(board_button)

	board_button.set_anchors_preset(
		Control.PRESET_BOTTOM_WIDE
	)

	board_button.offset_left = 350
	board_button.offset_right = -350
	board_button.offset_top = -65
	board_button.offset_bottom = -20

	board_button.pressed.connect(_toggle_board)

	chest_button = Button.new()
	chest_button.text = "Buka Peti"
	chest_button.focus_mode = Control.FOCUS_NONE
	ui.add_child(chest_button)

	chest_button.set_anchors_preset(
		Control.PRESET_BOTTOM_WIDE
	)

	chest_button.offset_left = 350
	chest_button.offset_right = -350
	chest_button.offset_top = -115
	chest_button.offset_bottom = -70

	chest_button.pressed.connect(_open_chest)

	jump_button = _round_button("↑", 0, _jump)
	run_button = _round_button("LARI", 1, _run)
	walk_button = _round_button("JALAN", 2, _walk)

	bag_button = Button.new()
	bag_button.text = "TAS"
	bag_button.focus_mode = Control.FOCUS_NONE
	ui.add_child(bag_button)

	bag_button.set_anchors_preset(
		Control.PRESET_TOP_RIGHT
	)

	bag_button.offset_left = -80
	bag_button.offset_right = -12
	bag_button.offset_top = 12
	bag_button.offset_bottom = 80

	var bag_style = _circle_style(
		Color(0.10, 0.25, 0.35, 0.85)
	)

	bag_button.add_theme_stylebox_override(
		"normal",
		bag_style
	)

	bag_button.pressed.connect(_toggle_bag)

	_make_bag()


func _make_bag() -> void:
	bag_panel = Panel.new()
	ui.add_child(bag_panel)

	bag_panel.set_anchors_preset(
		Control.PRESET_CENTER
	)

	bag_panel.offset_left = -160
	bag_panel.offset_right = 160
	bag_panel.offset_top = -120
	bag_panel.offset_bottom = 120

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.12, 0.18, 0.95)
	panel_style.set_corner_radius_all(16)

	bag_panel.add_theme_stylebox_override(
		"panel",
		panel_style
	)

	bag_label = Label.new()
	bag_label.position = Vector2(25, 35)
	bag_panel.add_child(bag_label)

	var close = Button.new()
	close.text = "TUTUP"
	close.position = Vector2(90, 170)
	close.size = Vector2(140, 45)
	bag_panel.add_child(close)

	close.pressed.connect(_toggle_bag)

	bag_panel.visible = false


func _toggle_bag() -> void:
	bag_open = not bag_open
	bag_panel.visible = bag_open

	joystick = Vector2.ZERO
	joystick_id = -1
	camera_touch_id = -1
	jump_requested = false

	if player:
		player.velocity.x = 0
		player.velocity.z = 0

	if bag_open:
		bag_label.text = (
			"INVENTORY\n\n"
			+ "Telur: "
			+ str(egg_count)
		)


func _draw_joystick() -> void:
	if bag_open:
		return

	var center = joystick_center

	if joystick_id == -1:
		center = Vector2(
			120,
			ui.size.y - 120
		)

	ui.draw_circle(
		center,
		58,
		Color(0.1, 0.1, 0.1, 0.35)
	)

	ui.draw_arc(
		center,
		58,
		0,
		TAU,
		48,
		Color(1, 1, 1, 0.5),
		2
	)

	ui.draw_circle(
		center + joystick * 50,
		25,
		Color(1, 1, 1, 0.55)
	)


func _update_ui() -> void:
	if on_island:
		status_label.text = "OCEAN EGG ADVENTURE"
		speed_label.text = (
			"Mode: Lari" if running
			else "Mode: Jalan"
		)

		board_button.text = "Naik Kapal"

		board_button.visible = (
			player.global_position.distance_to(
				ship.global_position
			) < 9.0
		)

		chest_button.visible = (
			not chest_opened
			and player.global_position.distance_to(
				chest.global_position
			) < 3.5
		)
	else:
		status_label.text = "OCEAN EGG ADVENTURE - KAPAL"
		speed_label.text = "Kecepatan: %.1f" % abs(ship_speed)
		board_button.text = "Turun Kapal"
		board_button.visible = true
		chest_button.visible = false

	inventory_label.text = "Telur: " + str(egg_count)

	run_button.visible = on_island
	walk_button.visible = on_island
	jump_button.visible = on_island

	var active_color = Color(0.15, 0.65, 0.90, 0.85)
	var inactive_color = Color(0.08, 0.10, 0.14, 0.65)

	run_button.add_theme_stylebox_override(
		"normal",
		_circle_style(
			active_color if running else inactive_color
		)
	)

	walk_button.add_theme_stylebox_override(
		"normal",
		_circle_style(
			inactive_color if running else active_color
		)
	)