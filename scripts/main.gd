extends Node3D

# OCEAN EGG ADVENTURE 0.6.0

var player: CharacterBody3D
var ship: CharacterBody3D
var camera: Camera3D
var chest: Node3D

var joystick := Vector2.ZERO
var joystick_touch := -1
var camera_touch := -1
var camera_last := Vector2.ZERO

var camera_yaw := 0.0
var camera_pitch := 0.25
var camera_zoom := 7.0

var running := false
var on_ship := true
var jump_requested := false
var chest_opened := false
var bag_open := false
var egg_count := 0

var ship_speed := 0.0
var ship_yaw := 0.0

var ui: Control
var status_label: Label
var speed_label: Label
var inventory_label: Label
var bag_panel: Panel
var board_button: Button
var chest_button: Button
var run_button: Button
var walk_button: Button
var jump_button: Button
var bag_button: Button

var stick_base: Panel
var stick_knob: Panel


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


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, collision: bool = false) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)

	if collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		mesh_instance.add_child(body)

	return mesh_instance


func _make_world() -> void:
	var environment_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.46, 0.75, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.88, 1.0)
	env.ambient_light_energy = 1.0
	environment_node.environment = env
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)

	_box(
		self,
		Vector3(700, 0.2, 700),
		Vector3(0, -0.25, 0),
		Color(0.05, 0.43, 0.70)
	)


func _make_island() -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0, -25)
	add_child(body)

	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 90.0
	mesh.bottom_radius = 86.0
	mesh.height = 1.0
	mesh.radial_segments = 96
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(Color(0.27, 0.59, 0.25))
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 90.0
	shape.height = 1.0
	collision.shape = shape
	body.add_child(collision)

	var sand := MeshInstance3D.new()
	var sand_mesh := CylinderMesh.new()
	sand_mesh.top_radius = 93.0
	sand_mesh.bottom_radius = 93.0
	sand_mesh.height = 0.2
	sand_mesh.radial_segments = 96
	sand.mesh = sand_mesh
	sand.position = Vector3(0, -0.45, -25)
	sand.material_override = _material(Color(0.75, 0.64, 0.40))
	add_child(sand)


func _tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)

	_box(tree, Vector3(0.5, 3.0, 0.5),
		Vector3(0, 1.5, 0), Color(0.34, 0.20, 0.09))

	var leaves := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.8
	sphere.height = 3.6
	leaves.mesh = sphere
	leaves.position = Vector3(0, 3.6, 0)
	leaves.material_override = _material(Color(0.10, 0.36, 0.13))
	tree.add_child(leaves)


func _house(pos: Vector3) -> void:
	var house := Node3D.new()
	house.position = pos
	add_child(house)

	var wall_color := Color(0.72, 0.57, 0.39)
	var roof_color := Color(0.35, 0.16, 0.08)

	_box(house, Vector3(5, 3, 0.25),
		Vector3(0, 1.5, -2.5), wall_color, true)

	_box(house, Vector3(0.25, 3, 5),
		Vector3(-2.5, 1.5, 0), wall_color, true)

	_box(house, Vector3(0.25, 3, 5),
		Vector3(2.5, 1.5, 0), wall_color, true)

	_box(house, Vector3(1.5, 3, 0.25),
		Vector3(-1.75, 1.5, 2.5), wall_color, true)

	_box(house, Vector3(1.5, 3, 0.25),
		Vector3(1.75, 1.5, 2.5), wall_color, true)

	var roof_left := _box(
		house, Vector3(3.6, 0.3, 5.8),
		Vector3(-1.3, 3.5, 0), roof_color
	)
	roof_left.rotation_degrees.z = -25

	var roof_right := _box(
		house, Vector3(3.6, 0.3, 5.8),
		Vector3(1.3, 3.5, 0), roof_color
	)
	roof_right.rotation_degrees.z = 25

	_box(house, Vector3(5.8, 0.25, 2.0),
		Vector3(0, 0.15, 3.3),
		Color(0.45, 0.29, 0.15), true)


func _make_village() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2058

	for z in [-5.0, -22.0, -39.0, -55.0]:
		for x in [-18.0, 0.0, 18.0]:
			_house(Vector3(x, 0.5, z))

	_box(
		self,
		Vector3(4.0, 0.05, 70.0),
		Vector3(0, 0.53, -10),
		Color(0.47, 0.32, 0.18)
	)

	for i in range(160):
		var x := random.randf_range(-75, 75)
		var z := random.randf_range(-100, 45)

		if abs(x) < 26 and z < 5 and z > -63:
			continue

		if Vector2(x, z + 25).length() > 82:
			continue

		if Vector2(x - 48, z + 65).length() < 35:
			continue

		_tree(Vector3(x, 0.5, z))


func _mountain_height(radius: float, angle: float) -> float:
	var t := clampf(1.0 - radius / 32.0, 0.0, 1.0)
	var height := 0.5 + 24.0 * pow(t, 1.35)

	var noise := (
		sin(angle * 7.0 + radius * 0.35)
		+ cos(angle * 11.0 - radius * 0.2)
	) * 0.6 * t

	var trail_angle := radius * 0.42
	var difference := absf(
		atan2(
			sin(angle - trail_angle),
			cos(angle - trail_angle)
		)
	)

	if difference * maxf(radius, 1.0) < 1.8:
		noise = -0.2

	return height + noise


func _mountain_point(radius: float, angle: float) -> Vector3:
	return Vector3(
		sin(angle) * radius,
		_mountain_height(radius, angle),
		cos(angle) * radius
	)


func _make_mountain() -> void:
	var mountain := StaticBody3D.new()
	mountain.position = Vector3(48, 0, -65)
	add_child(mountain)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings := 64
	var segments := 128

	for r in range(rings):
		var r0 := float(r) / rings * 32.0
		var r1 := float(r + 1) / rings * 32.0

		for s in range(segments):
			var a0 := float(s) / segments * TAU
			var a1 := float(s + 1) / segments * TAU
			var middle := (a0 + a1) * 0.5

			# Membuka bagian depan gunung untuk pintu gua.
			if r1 > 25.0 and absf(middle) < 0.15:
				continue

			var p00 := _mountain_point(r0, a0)
			var p01 := _mountain_point(r0, a1)
			var p10 := _mountain_point(r1, a0)
			var p11 := _mountain_point(r1, a1)

			var trail_angle := r1 * 0.42
			var diff := absf(
				atan2(
					sin(middle - trail_angle),
					cos(middle - trail_angle)
				)
			)

			var color := Color(0.24, 0.43, 0.18)

			if diff * maxf(r1, 1.0) < 1.8:
				color = Color(0.45, 0.30, 0.16)
			elif r1 < 9:
				color = Color(0.43, 0.44, 0.42)

			surface.set_color(color)
			surface.add_vertex(p00)
			surface.add_vertex(p11)
			surface.add_vertex(p01)

			surface.add_vertex(p00)
			surface.add_vertex(p10)
			surface.add_vertex(p11)

	surface.generate_normals()

	var terrain_mesh := surface.commit()

	var visual := MeshInstance3D.new()
	visual.mesh = terrain_mesh
	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = terrain_material
	mountain.add_child(visual)

	var collision := CollisionShape3D.new()
	var terrain_shape := terrain_mesh.create_trimesh_shape()
	terrain_shape.backface_collision = true
	collision.shape = terrain_shape
	mountain.add_child(collision)

	# Lantai gua sejajar dengan tanah.
	_box(
		mountain,
		Vector3(7, 0.2, 12),
		Vector3(0, 0.5, 25),
		Color(0.27, 0.25, 0.22),
		true
	)

	_box(
		mountain,
		Vector3(0.5, 5, 12),
		Vector3(-3.5, 2.8, 25),
		Color(0.35, 0.34, 0.31),
		true
	)

	_box(
		mountain,
		Vector3(0.5, 5, 12),
		Vector3(3.5, 2.8, 25),
		Color(0.35, 0.34, 0.31),
		true
	)

	_box(
		mountain,
		Vector3(7, 0.5, 12),
		Vector3(0, 5.2, 25),
		Color(0.35, 0.34, 0.31),
		true
	)

	var random := RandomNumberGenerator.new()
	random.seed = 607

	for i in range(100):
		var angle := random.randf_range(0, TAU)
		var radius := random.randf_range(12, 30)

		var trail_diff := absf(
			atan2(
				sin(angle - radius * 0.42),
				cos(angle - radius * 0.42)
			)
		)

		if trail_diff * radius < 3:
			continue

		if radius > 23 and absf(angle) < 0.25:
			continue

		var point := _mountain_point(radius, angle)
		point.y -= 0.5
		_tree(mountain.to_global(point))


func _make_dock() -> void:
	var wood := Color(0.45, 0.29, 0.14)

	_box(
		self,
		Vector3(5, 0.3, 22),
		Vector3(0, 0.45, 62),
		wood,
		true
	)

	_box(
		self,
		Vector3(10, 0.3, 6),
		Vector3(0, 0.45, 72),
		wood,
		true
	)

	for z in [53.0, 58.0, 63.0, 68.0, 72.0]:
		for x in [-2.0, 2.0]:
			_box(
				self,
				Vector3(0.5, 2.0, 0.5),
				Vector3(x, -0.3, z),
				wood
			)


func _make_ship() -> void:
	ship = CharacterBody3D.new()

	# Kapal berada di laut, bukan di dalam pulau.
	ship.position = Vector3(8, 0.0, 78)
	add_child(ship)

	_box(
		ship,
		Vector3(4.5, 1.0, 10),
		Vector3(0, 0.4, 0),
		Color(0.30, 0.15, 0.07)
	)

	_box(
		ship,
		Vector3(4.0, 0.3, 8),
		Vector3(0, 1.0, 0),
		Color(0.55, 0.35, 0.17)
	)

	_box(
		ship,
		Vector3(0.3, 7, 0.3),
		Vector3(0, 4.0, 0),
		Color(0.42, 0.28, 0.15)
	)

	_box(
		ship,
		Vector3(0.15, 3.5, 4.5),
		Vector3(0.2, 4.2, 0),
		Color(0.92, 0.89, 0.77)
	)


func _make_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.5, 66)
	player.floor_max_angle = deg_to_rad(65)
	add_child(player)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)

	var model := Node3D.new()
	model.name = "Model"
	model.position.y = -0.9
	player.add_child(model)

	var shirt := Color(0.12, 0.36, 0.72)
	var skin := Color(0.85, 0.61, 0.42)
	var pants := Color(0.15, 0.17, 0.22)

	_box(model, Vector3(0.75, 0.9, 0.4),
		Vector3(0, 1.0, 0), shirt)

	_box(model, Vector3(0.55, 0.55, 0.55),
		Vector3(0, 1.75, 0), skin)

	for x in [-0.55, 0.55]:
		_box(model, Vector3(0.25, 0.8, 0.25),
			Vector3(x, 1.0, 0), skin)

	for x in [-0.2, 0.2]:
		_box(model, Vector3(0.28, 0.7, 0.3),
			Vector3(x, 0.35, 0), pants)

	player.visible = false


func _make_chest() -> void:
	chest = Node3D.new()
	chest.position = Vector3(12, 0.5, -25)
	add_child(chest)

	_box(
		chest,
		Vector3(1.4, 0.7, 0.9),
		Vector3(0, 0.35, 0),
		Color(0.40, 0.22, 0.08)
	)

	_box(
		chest,
		Vector3(1.4, 0.35, 0.9),
		Vector3(0, 0.85, 0),
		Color(0.58, 0.34, 0.12)
	)

	_box(
		chest,
		Vector3(0.18, 0.25, 0.12),
		Vector3(0, 0.70, 0.46),
		Color(1.0, 0.78, 0.12)
	)


func _make_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 65
	camera.near = 0.1
	camera.far = 500
	add_child(camera)


func _physics_process(delta: float) -> void:
	if bag_open:
		return

	if on_ship:
		_move_ship(delta)
	else:
		_move_player(delta)


func _move_player(delta: float) -> void:
	var direction := Vector3(
		joystick.x, 0, joystick.y
	).rotated(Vector3.UP, camera_yaw)

	var speed := 5.0

	if running:
		speed = 9.0

	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed

	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	elif player.velocity.y < 0:
		player.velocity.y = 0

	# Lompat bisa dilakukan tanpa harus berjalan.
	if jump_requested:
		if player.is_on_floor():
			player.velocity.y = 8.0
		jump_requested = false

	if direction.length() > 0.1:
		var model := player.get_node("Model") as Node3D
		var target_angle := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(
			model.rotation.y,
			target_angle,
			delta * 12.0
		)

	player.move_and_slide()


func _move_ship(delta: float) -> void:
	if joystick.y < -0.15:
		ship_speed = move_toward(ship_speed, 10.0, delta * 4.0)
	elif joystick.y > 0.15:
		ship_speed = move_toward(ship_speed, -4.0, delta * 4.0)
	else:
		ship_speed = move_toward(ship_speed, 0.0, delta * 3.0)

	ship_yaw -= joystick.x * delta * 1.8
	ship.rotation.y = ship_yaw

	ship.velocity = Vector3(
		-sin(ship_yaw) * ship_speed,
		0,
		-cos(ship_yaw) * ship_speed
	)

	ship.move_and_slide()


func _process(_delta: float) -> void:
	_update_camera()
	_update_ui()


func _update_camera() -> void:
	var focus := player.global_position + Vector3.UP

	if on_ship:
		focus = ship.global_position + Vector3.UP * 1.5

	var offset := Vector3(
		sin(camera_yaw) * cos(camera_pitch),
		sin(camera_pitch),
		cos(camera_yaw) * cos(camera_pitch)
	) * camera_zoom

	var desired := focus + offset

	var query := PhysicsRayQueryParameters3D.create(focus, desired)
	query.exclude = [player.get_rid(), ship.get_rid()]

	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	if not hit.is_empty():
		desired = hit["position"] + hit["normal"] * 0.2

	camera.global_position = desired
	camera.look_at(focus, Vector3.UP)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick = Vector2.ZERO
				_update_stick()

			if event.index == camera_touch:
				camera_touch = -1

	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			camera_yaw -= event.relative.x * 0.005

			# Mouse ke atas = kamera melihat ke atas.
			camera_pitch -= event.relative.y * 0.005
			camera_pitch = clampf(camera_pitch, -0.65, 1.1)


func _unhandled_input(event: InputEvent) -> void:
	if bag_open:
		return

	var screen_size := get_viewport().get_visible_rect().size

	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen_size.x * 0.5:
				joystick_touch = event.index
				_set_joystick(event.position)
			else:
				camera_touch = event.index
				camera_last = event.position

	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			_set_joystick(event.position)

		elif event.index == camera_touch:
			var movement := event.position - camera_last

			camera_yaw -= movement.x * 0.006

			# Usap ke atas = kamera melihat ke atas.
			camera_pitch -= movement.y * 0.006
			camera_pitch = clampf(camera_pitch, -0.65, 1.1)

			camera_last = event.position


func _set_joystick(pos: Vector2) -> void:
	var center := stick_base.global_position + stick_base.size * 0.5
	joystick = ((pos - center) / 45.0).limit_length(1.0)

	if joystick.length() < 0.12:
		joystick = Vector2.ZERO

	_update_stick()


func _update_stick() -> void:
	stick_knob.position = (
		stick_base.size * 0.5
		- stick_knob.size * 0.5
		+ joystick * 35.0
	)


func _circle_style(
	color: Color,
	border_color: Color
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(100)
	style.set_border_width_all(2)
	style.border_color = border_color
	return style


func _button(
	label: String,
	offset: Vector2,
	callback: Callable
) -> Button:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)

	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + 68
	button.offset_bottom = offset.y + 68

	button.add_theme_font_size_override("font_size", 15)

	button.add_theme_stylebox_override(
		"normal",
		_circle_style(
			Color(0.08, 0.13, 0.18, 0.68),
			Color(1, 1, 1, 0.6)
		)
	)

	button.add_theme_stylebox_override(
		"pressed",
		_circle_style(
			Color(0.18, 0.65, 0.35, 0.95),
			Color.WHITE
		)
	)

	button.pressed.connect(callback)
	ui.add_child(button)
	return button


func _make_ui() -> void:
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(20, 15)
	status_label.add_theme_font_size_override("font_size", 18)
	ui.add_child(status_label)

	speed_label = Label.new()
	speed_label.position = Vector2(20, 45)
	ui.add_child(speed_label)

	inventory_label = Label.new()
	inventory_label.position = Vector2(20, 70)
	ui.add_child(inventory_label)

	stick_base = Panel.new()
	stick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick_base.offset_left = 25
	stick_base.offset_top = -155
	stick_base.offset_right = 135
	stick_base.offset_bottom = -45
	stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick_base.add_theme_stylebox_override(
		"panel",
		_circle_style(
			Color(0.1, 0.1, 0.1, 0.35),
			Color(1, 1, 1, 0.3)
		)
	)
	ui.add_child(stick_base)

	stick_knob = Panel.new()
	stick_knob.size = Vector2(50, 50)
	stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick_knob.add_theme_stylebox_override(
		"panel",
		_circle_style(
			Color(1, 1, 1, 0.5),
			Color(1, 1, 1, 0.8)
		)
	)
	stick_base.add_child(stick_knob)
	_update_stick()

	run_button = _button(
		"LARI",
		Vector2(-240, -160),
		_start_run
	)

	walk_button = _button(
		"JALAN",
		Vector2(-240, -80),
		_start_walk
	)

	jump_button = _button(
		"↑",
		Vector2(-80, -160),
		_request_jump
	)

	bag_button = _button(
		"TAS",
		Vector2(-80, -80),
		_toggle_bag
	)

	board_button = _button(
		"NAIK",
		Vector2(-160, -240),
		_toggle_board
	)

	chest_button = _button(
		"BUKA",
		Vector2(-160, -240),
		_open_chest
	)

	bag_panel = Panel.new()
	bag_panel.set_anchors_preset(Control.PRESET_CENTER)
	bag_panel.offset_left = -150
	bag_panel.offset_top = -100
	bag_panel.offset_right = 150
	bag_panel.offset_bottom = 100
	bag_panel.visible = false
	ui.add_child(bag_panel)

	var bag_label := Label.new()
	bag_label.text = "TAS PEMAIN"
	bag_label.position = Vector2(90, 20)
	bag_panel.add_child(bag_label)

	var close_button := Button.new()
	close_button.text = "TUTUP"
	close_button.position = Vector2(100, 140)
	close_button.size = Vector2(100, 40)
	close_button.pressed.connect(_toggle_bag)
	bag_panel.add_child(close_button)


func _start_run() -> void:
	running = true


func _start_walk() -> void:
	running = false


func _request_jump() -> void:
	if not on_ship and not bag_open:
		jump_requested = true


func _toggle_bag() -> void:
	bag_open = not bag_open
	bag_panel.visible = bag_open
	joystick = Vector2.ZERO
	joystick_touch = -1
	camera_touch = -1
	_update_stick()


func _toggle_board() -> void:
	if on_ship:
		on_ship = false
		player.position = Vector3(0, 1.5, 68)
		player.velocity = Vector3.ZERO
		player.visible = true
		ship_speed = 0
		camera_zoom = 7
	else:
		on_ship = true
		player.visible = false
		ship_speed = 0
		camera_zoom = 9

	running = false
	jump_requested = false
	joystick = Vector2.ZERO
	_update_stick()


func _open_chest() -> void:
	if chest_opened:
		return

	chest_opened = true
	egg_count += 1
	chest_button.visible = false

	var lid := chest.get_child(1) as Node3D
	lid.position.y = 1.05
	lid.rotation_degrees.x = -65


func _update_ui() -> void:
	if on_ship:
		status_label.text = "Sedang berlayar"
		speed_label.text = "Kecepatan kapal: %.1f" % absf(ship_speed)
	else:
		status_label.text = "Pulau petualangan"

		if running:
			speed_label.text = "Mode: Lari"
		else:
			speed_label.text = "Mode: Jalan"

	inventory_label.text = "Telur: %d" % egg_count

	if on_ship:
		board_button.visible = true
		board_button.text = "TURUN"
	else:
		board_button.visible = (
			player.global_position.distance_to(
				ship.global_position
			) < 12.0
		)
		board_button.text = "NAIK"

	chest_button.visible = (
		not on_ship
		and not chest_opened
		and player.global_position.distance_to(
			chest.global_position
		) < 3.0
	)

	run_button.visible = not on_ship and not running
	walk_button.visible = not on_ship and running
	jump_button.visible = not on_ship