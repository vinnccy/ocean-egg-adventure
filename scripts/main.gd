
extends Node3D

# Ocean Egg Adventure 0.5.8
# Kontrol mobile, tas, lompat dan lari

var player: CharacterBody3D
var ship: CharacterBody3D
var camera: Camera3D
var pivot: Node3D
var ocean: MeshInstance3D
var chest: StaticBody3D

var joystick_base: Control
var joystick_knob: Control
var jump_button: Button
var run_button: Button
var walk_button: Button
var bag_button: Button
var board_button: Button
var chest_button: Button
var inventory_panel: Panel
var inventory_label: Label
var status_label: Label
var speed_label: Label

var joystick_vector := Vector2.ZERO
var joystick_center := Vector2.ZERO
var joystick_touch := -1
var camera_touch := -1

var running := false
var jumping := false
var in_ship := false
var chest_opened := false
var egg_count := 0
var yaw := 0.0
var pitch := -0.22

const WALK_SPEED := 5.0
const RUN_SPEED := 10.0
const JUMP_FORCE := 9.0
const GRAVITY := 22.0

func _ready() -> void:
	_make_lighting()
	_make_world()
	_make_player()
	_make_ship()
	_make_chest()
	_make_camera()
	_make_ui()


func _physics_process(delta: float) -> void:
	var active := ship if in_ship else player

	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var direction := right * joystick_vector.x + forward * -joystick_vector.y
	direction = direction.limit_length(1.0)

	if in_ship:
		ship.velocity.x = direction.x * 7.0
		ship.velocity.z = direction.z * 7.0
		ship.velocity.y = 0
		ship.move_and_slide()
	else:
		var speed := RUN_SPEED if running else WALK_SPEED

		player.velocity.x = direction.x * speed
		player.velocity.z = direction.z * speed

		if not player.is_on_floor():
			player.velocity.y -= GRAVITY * delta

		if jumping and player.is_on_floor():
			player.velocity.y = JUMP_FORCE

		jumping = false
		player.move_and_slide()

		if direction.length() > 0.1:
			var target := atan2(-direction.x, -direction.z)
			player.rotation.y = lerp_angle(
				player.rotation.y, target, delta * 12.0
			)

	pivot.position = active.global_position + Vector3.UP * 1.3
	pivot.rotation = Vector3(pitch, yaw, 0)

	if ocean:
		ocean.position.x = active.global_position.x
		ocean.position.z = active.global_position.z

	if speed_label:
		if in_ship:
			speed_label.text = "MODE KAPAL"
		elif running:
			speed_label.text = "LARI"
		else:
			speed_label.text = "JALAN"

	_update_interactions()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().size.x * 0.5:
				if joystick_touch == -1:
					joystick_touch = event.index
					joystick_center = event.position
					joystick_base.position = event.position - Vector2(65, 65)
					joystick_base.visible = true
			else:
				if camera_touch == -1:
					camera_touch = event.index
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_vector = Vector2.ZERO
				joystick_knob.position = Vector2(42, 42)
				joystick_base.visible = false

			if event.index == camera_touch:
				camera_touch = -1

	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			var offset := event.position - joystick_center
			offset = offset.limit_length(55.0)
			joystick_vector = offset / 55.0
			joystick_knob.position = Vector2(42, 42) + offset

		elif event.index == camera_touch:
			yaw -= event.relative.x * 0.008
			pitch -= event.relative.y * 0.006
			pitch = clampf(pitch, -0.9, 0.45)

	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			yaw -= event.relative.x * 0.008
			pitch -= event.relative.y * 0.006
			pitch = clampf(pitch, -0.9, 0.45)

	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_SPACE:
			_jump()
		if event.pressed and event.keycode == KEY_SHIFT:
			_run()


func _make_lighting() -> void:
	var environment := WorldEnvironment.new()
	var world := Environment.new()

	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("80b9e6")

	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("c5ddff")
	world.ambient_light_energy = 0.8

	environment.environment = world
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)


func _material(color: Color, roughness := 0.85) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	color: Color,
	solid := true
) -> Node3D:
	var body: Node3D

	if solid:
		var static_body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		static_body.add_child(collision)
		body = static_body
	else:
		body = Node3D.new()

	body.position = pos
	parent.add_child(body)

	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = _material(color)
	body.add_child(mesh)

	return body


func _sphere(
	parent: Node3D,
	radius: float,
	pos: Vector3,
	color: Color
) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()

	sphere.radius = radius
	sphere.height = radius * 2.0

	mesh.mesh = sphere
	mesh.position = pos
	mesh.material_override = _material(color)

	parent.add_child(mesh)
	return mesh


func _cylinder(
	parent: Node3D,
	radius: float,
	height: float,
	pos: Vector3,
	color: Color
) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()

	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height

	mesh.mesh = cylinder
	mesh.position = pos
	mesh.material_override = _material(color)

	parent.add_child(mesh)
	return mesh


func _make_world() -> void:
	# Laut
	ocean = MeshInstance3D.new()

	var water := PlaneMesh.new()
	water.size = Vector2(2000, 2000)

	ocean.mesh = water
	ocean.position.y = -0.35
	ocean.material_override = _material(Color("167eb1"), 0.25)
	add_child(ocean)

	# Pulau utama
	var island := StaticBody3D.new()
	var island_shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()

	cylinder.radius = 90.0
	cylinder.height = 3.0

	island_shape.shape = cylinder
	island.add_child(island_shape)
	island.position.y = -1.5
	add_child(island)

	_cylinder(
		island, 90.0, 3.0, Vector3.ZERO, Color("559548")
	)

	# Desa dengan jalan utama
	_box(
		self,
		Vector3(12, 0.12, 64),
		Vector3(0, 0.06, -28),
		Color("a58a62"),
		false
	)

	for z in [-8.0, -22.0, -36.0, -50.0]:
		for x in [-18.0, 18.0, -31.0, 31.0]:
			_make_house(Vector3(x, 0, z))

	# Pepohonan
	var rng := RandomNumberGenerator.new()
	rng.seed = 2858

	for i in range(170):
		var angle := rng.randf_range(0, TAU)
		var distance := rng.randf_range(35, 82)

		var pos := Vector3(
			cos(angle) * distance,
			0,
			sin(angle) * distance
		)

		# Hutan di gunung dibuat terpisah
		if Vector2(pos.x - 48, pos.z + 48).length() > 34:
			_make_tree(pos, rng.randf_range(0.8, 1.35))

	_make_mountain()
	_make_dock()


func _make_house(pos: Vector3) -> void:
	var house := Node3D.new()
	house.position = pos
	add_child(house)

	var wall_color := Color("d8bd92")
	var roof_color := Color("754435")
	var wood_color := Color("64432c")

	# Lantai dan dinding
	_box(house, Vector3(8, 0.5, 7), Vector3(0, 0.25, 0), wood_color)
	_box(house, Vector3(8, 4, 0.3), Vector3(0, 2, -3.5), wall_color)
	_box(house, Vector3(0.3, 4, 7), Vector3(-4, 2, 0), wall_color)
	_box(house, Vector3(0.3, 4, 7), Vector3(4, 2, 0), wall_color)

	# Dinding depan dengan pintu
	_box(house, Vector3(2.7, 4, 0.3), Vector3(-2.65, 2, 3.5), wall_color)
	_box(house, Vector3(2.7, 4, 0.3), Vector3(2.65, 2, 3.5), wall_color)
	_box(house, Vector3(2.6, 1, 0.3), Vector3(0, 3.5, 3.5), wall_color)

	# Atap dua sisi
	var left := _box(
		house, Vector3(5.3, 0.35, 8),
		Vector3(-2.2, 4.7, 0),
		roof_color
	)
	left.rotation.z = deg_to_rad(27)

	var right := _box(
		house, Vector3(5.3, 0.35, 8),
		Vector3(2.2, 4.7, 0),
		roof_color
	)
	right.rotation.z = deg_to_rad(-27)

	# Jendela
	for x in [-2.7, 2.7]:
		_box(
			house, Vector3(1.2, 1.2, 0.1),
			Vector3(x, 2.2, 3.7),
			Color("80c4d4"),
			false
		)

	# Teras
	_box(
		house, Vector3(8, 0.3, 2.5),
		Vector3(0, 0.15, 4.6),
		wood_color
	)


func _make_tree(pos: Vector3, scale_value: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_value
	add_child(tree)

	_cylinder(
		tree, 0.28, 3.5,
		Vector3(0, 1.75, 0),
		Color("795031")
	)

	_sphere(
		tree, 1.7,
		Vector3(0, 3.8, 0),
		Color("246d38")
	)

	_sphere(
		tree, 1.35,
		Vector3(0.7, 4.6, 0),
		Color("328345")
	)


func _mountain_height(x: float, z: float) -> float:
	var radius := Vector2(x, z).length()

	if radius > 33.0:
		return 0.0

	var height := 25.0 * pow(1.0 - radius / 33.0, 1.5)

	var roughness := (
		sin(x * 0.65) * cos(z * 0.55)
		+ sin(x * 1.2 + z * 0.8) * 0.3
	) * 1.2

	return maxf(0.0, height + roughness * height / 25.0)


func _make_mountain() -> void:
	var mountain := StaticBody3D.new()
	mountain.position = Vector3(48, 0, -48)
	add_child(mountain)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var resolution := 100
	var width := 72.0
	var step := width / resolution

	for z_index in range(resolution):
		for x_index in range(resolution):
			var x := -width / 2.0 + x_index * step
			var z := -width / 2.0 + z_index * step

			var a := Vector3(x, _mountain_height(x, z), z)
			var b := Vector3(x + step, _mountain_height(x + step, z), z)
			var c := Vector3(x + step, _mountain_height(x + step, z + step), z + step)
			var d := Vector3(x, _mountain_height(x, z + step), z + step)

			var average := (a.y + b.y + c.y + d.y) / 4.0
			var color := Color("607d48").lerp(
				Color("85857b"), clampf(average / 25.0, 0, 1)
			)

			for point in [a, b, c, a, c, d]:
				surface.set_color(color)
				surface.add_vertex(point)

	surface.generate_normals()

	var terrain_mesh := surface.commit()

	var visual := MeshInstance3D.new()
	visual.mesh = terrain_mesh

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0

	visual.material_override = material
	mountain.add_child(visual)

	# Collision dua sisi supaya tanah tidak tembus
	var terrain_shape := terrain_mesh.create_trimesh_shape()
	terrain_shape.backface_collision = true

	var collision := CollisionShape3D.new()
	collision.shape = terrain_shape
	mountain.add_child(collision)

	# Jalan tanah berkelok menuju puncak
	for i in range(420):
		var t := float(i) / 419.0
		var radius := 29.0 * (1.0 - t)
		var angle := t * TAU * 1.7

		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var y := _mountain_height(x, z) + 0.05

		var path_piece := _box(
			mountain,
			Vector3(2.4, 0.06, 0.8),
			Vector3(x, y, z),
			Color("a88b60"),
			false
		)

		path_piece.rotation.y = -angle

	# Hutan di lereng gunung
	var rng := RandomNumberGenerator.new()
	rng.seed = 77

	for i in range(95):
		var angle := rng.randf_range(0, TAU)
		var radius := rng.randf_range(17, 31)

		var x := cos(angle) * radius
		var z := sin(angle) * radius

		_make_tree(
			Vector3(
				48 + x,
				_mountain_height(x, z),
				-48 + z
			),
			rng.randf_range(0.5, 0.9)
		)

	# Mulut gua dekoratif di kaki gunung.
	# Belum berupa terowongan tembus ke dalam gunung.
	var cave := Node3D.new()
	cave.position = Vector3(48, 0, -14.8)
	add_child(cave)

	_box(cave, Vector3(5, 3.6, 0.3), Vector3(0, 1.8, 0), Color("17191b"), false)
	_box(cave, Vector3(1, 4, 1), Vector3(-2.7, 2, 0), Color("73766e"))
	_box(cave, Vector3(1, 4, 1), Vector3(2.7, 2, 0), Color("73766e"))
	_box(cave, Vector3(6.4, 1, 1), Vector3(0, 4, 0), Color("73766e"))


func _make_dock() -> void:
	for z in range(65, 103, 4):
		_box(
			self,
			Vector3(0.35, 3, 0.35),
			Vector3(-15, -0.8, z),
			Color("62442d")
		)

		_box(
			self,
			Vector3(0.35, 3, 0.35),
			Vector3(-10, -0.8, z),
			Color("62442d")
		)

		_box(
			self,
			Vector3(5.5, 0.3, 4),
			Vector3(-12.5, 0.7, z),
			Color("98643c")
		)


func _make_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 3, 8)
	player.floor_max_angle = deg_to_rad(70)
	player.floor_snap_length = 0.4
	add_child(player)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8

	collision.shape = capsule
	player.add_child(collision)

	var body := _box(
		player,
		Vector3(0.65, 0.9, 0.35),
		Vector3(0, 0.15, 0),
		Color("3588d4"),
		false
	)

	_sphere(
		player, 0.32,
		Vector3(0, 0.85, 0),
		Color("e3b28b")
	)

	for x in [-0.22, 0.22]:
		_box(
			player,
			Vector3(0.25, 0.8, 0.28),
			Vector3(x, -0.65, 0),
			Color("374a70"),
			false
		)

		_box(
			player,
			Vector3(0.2, 0.8, 0.22),
			Vector3(x * 1.9, 0.15, 0),
			Color("e3b28b"),
			false
		)


func _make_ship() -> void:
	ship = CharacterBody3D.new()
	ship.position = Vector3(-20, 0.4, 90)
	add_child(ship)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5, 2, 11)
	collision.shape = shape
	ship.add_child(collision)

	_box(
		ship,
		Vector3(5, 1.5, 11),
		Vector3.ZERO,
		Color("784627"),
		false
	)

	_box(
		ship,
		Vector3(4.4, 0.3, 10),
		Vector3(0, 0.8, 0),
		Color("b98b50"),
		false
	)

	_cylinder(
		ship, 0.13, 6,
		Vector3(0, 3.5, 0),
		Color("d7c29a")
	)

	_box(
		ship,
		Vector3(0.15, 3, 3.5),
		Vector3(0, 3.5, 0),
		Color("f2eee0"),
		false
	)


func _make_chest() -> void:
	chest = StaticBody3D.new()
	chest.position = Vector3(5, 0.65, 10)
	add_child(chest)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 1.3, 1)

	collision.shape = shape
	chest.add_child(collision)

	_box(
		chest,
		Vector3(1.4, 1.3, 1),
		Vector3.ZERO,
		Color("a56a28"),
		false
	)

	_box(
		chest,
		Vector3(1.5, 0.25, 1.1),
		Vector3(0, 0.65, 0),
		Color("d3a13e"),
		false
	)


func _make_camera() -> void:
	pivot = Node3D.new()
	add_child(pivot)

	var spring := SpringArm3D.new()
	spring.spring_length = 7.0
	spring.margin = 0.2

	var camera_shape := SphereShape3D.new()
	camera_shape.radius = 0.2
	spring.shape = camera_shape

	pivot.add_child(spring)

	camera = Camera3D.new()
	camera.current = true
	camera.fov = 72
	camera.near = 0.08

	spring.add_child(camera)


func _circle_style(
	color: Color,
	border_color: Color,
	border_width := 2
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()

	style.bg_color = color

	style.corner_radius_top_left = 100
	style.corner_radius_top_right = 100
	style.corner_radius_bottom_left = 100
	style.corner_radius_bottom_right = 100

	style.border_width_top = border_width
	style.border_width_bottom = border_width
	style.border_width_left = border_width
	style.border_width_right = border_width

	style.border_color = border_color

	return style


func _round_button(
	parent: Control,
	text_value: String,
	color: Color,
	callback: Callable,
	button_size := 68.0
) -> Button:
	var button := Button.new()

	button.text = text_value
	button.custom_minimum_size = Vector2(button_size, button_size)

	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", Color.WHITE)

	button.add_theme_stylebox_override(
		"normal",
		_circle_style(color, Color(1, 1, 1, 0.65))
	)

	button.add_theme_stylebox_override(
		"pressed",
		_circle_style(color.lightened(0.2), Color.WHITE, 4)
	)

	button.add_theme_stylebox_override(
		"hover",
		_circle_style(color, Color.WHITE)
	)

	button.pressed.connect(callback)
	parent.add_child(button)

	return button


func _place_button(
	button: Button,
	x: float,
	y: float,
	size_value: float
) -> void:
	button.position = Vector2(x, y)
	button.size = Vector2(size_value, size_value)


func _make_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(ui)

	# Analog transparan
	joystick_base = Control.new()
	joystick_base.size = Vector2(130, 130)
	joystick_base.visible = false
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var base := Panel.new()
	base.size = Vector2(130, 130)
	base.add_theme_stylebox_override(
		"panel",
		_circle_style(Color(0.1, 0.2, 0.3, 0.35), Color(1, 1, 1, 0.6))
	)
	joystick_base.add_child(base)

	joystick_knob = Panel.new()
	joystick_knob.position = Vector2(42, 42)
	joystick_knob.size = Vector2(46, 46)

	joystick_knob.add_theme_stylebox_override(
		"panel",
		_circle_style(Color(0.85, 0.92, 1, 0.75), Color.WHITE)
	)

	joystick_base.add_child(joystick_knob)
	ui.add_child(joystick_base)

	# Panel informasi
	status_label = Label.new()
	status_label.position = Vector2(20, 18)
	status_label.add_theme_font_size_override("font_size", 21)
	ui.add_child(status_label)

	speed_label = Label.new()
	speed_label.position = Vector2(20, 52)
	speed_label.add_theme_font_size_override("font_size", 18)
	ui.add_child(speed_label)

	var viewport_size := get_viewport().get_visible_rect().size
	var width := viewport_size.x
	var height := viewport_size.y

	# Lompat: tombol terbesar di kanan bawah
	jump_button = _round_button(
		ui, "↑",
		Color(0.12, 0.43, 0.72, 0.8),
		_jump,
		82
	)

	_place_button(jump_button, width - 105, height - 105, 82)

	# Lari
	run_button = _round_button(
		ui, "»",
		Color(0.17, 0.62, 0.38, 0.85),
		_run
	)

	_place_button(run_button, width - 185, height - 82, 64)

	# Jalan
	walk_button = _round_button(
		ui, "♟",
		Color(0.32, 0.43, 0.52, 0.85),
		_walk
	)

	_place_button(walk_button, width - 155, height - 150, 60)

	# Tas
	bag_button = _round_button(
		ui, "▣",
		Color(0.57, 0.36, 0.18, 0.85),
		_toggle_inventory
	)

	_place_button(bag_button, width - 75, 18, 58)

	# Interaksi kapal
	board_button = _round_button(
		ui, "Kapal",
		Color(0.15, 0.38, 0.55, 0.9),
		_board_ship,
		70
	)

	_place_button(board_button, width - 245, height - 90, 70)
	board_button.visible = false

	# Interaksi peti
	chest_button = _round_button(
		ui, "Ambil",
		Color(0.7, 0.45, 0.12, 0.9),
		_open_chest,
		70
	)

	_place_button(chest_button, width - 245, height - 90, 70)
	chest_button.visible = false

	# Panel tas
	inventory_panel = Panel.new()
	inventory_panel.position = Vector2(width / 2.0 - 150, height / 2.0 - 100)
	inventory_panel.size = Vector2(300, 200)
	inventory_panel.visible = false

	var inventory_style := StyleBoxFlat.new()
	inventory_style.bg_color = Color(0.08, 0.14, 0.23, 0.95)
	inventory_style.corner_radius_top_left = 20
	inventory_style.corner_radius_top_right = 20
	inventory_style.corner_radius_bottom_left = 20
	inventory_style.corner_radius_bottom_right = 20

	inventory_panel.add_theme_stylebox_override("panel", inventory_style)
	ui.add_child(inventory_panel)

	inventory_label = Label.new()
	inventory_label.position = Vector2(25, 35)
	inventory_label.add_theme_font_size_override("font_size", 24)
	inventory_panel.add_child(inventory_label)

	var close_button := Button.new()
	close_button.text = "Tutup"
	close_button.position = Vector2(90, 140)
	close_button.size = Vector2(120, 42)
	close_button.pressed.connect(_toggle_inventory)
	inventory_panel.add_child(close_button)

	_refresh_inventory()


func _jump() -> void:
	if not in_ship:
		jumping = true


func _run() -> void:
	running = true
	run_button.modulate = Color(0.65, 1, 0.65)
	walk_button.modulate = Color.WHITE


func _walk() -> void:
	running = false
	run_button.modulate = Color.WHITE
	walk_button.modulate = Color(0.65, 1, 0.65)


func _toggle_inventory() -> void:
	inventory_panel.visible = not inventory_panel.visible
	_refresh_inventory()


func _refresh_inventory() -> void:
	status_label.text = "Ocean Egg Adventure\nTelur: " + str(egg_count)
	inventory_label.text = "TAS PEMAIN\n\n🥚 Telur: " + str(egg_count)


func _open_chest() -> void:
	if not chest_opened:
		chest_opened = true
		egg_count += 1
		_refresh_inventory()


func _board_ship() -> void:
	in_ship = not in_ship

	if in_ship:
		player.visible = false
	else:
		player.global_position = ship.global_position + Vector3(4, 2, 0)
		player.velocity = Vector3.ZERO
		player.visible = true


func _update_interactions() -> void:
	var near_ship := player.global_position.distance_to(
		ship.global_position
	) < 7.0

	var near_chest := player.global_position.distance_to(
		chest.global_position
	) < 4.0

	board_button.visible = near_ship or in_ship
	board_button.text = "Keluar" if in_ship else "Kapal"

	chest_button.visible = near_chest and not chest_opened and not in_ship
