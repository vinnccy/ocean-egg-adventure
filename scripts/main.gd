extends Node3D

# OCEAN EGG ADVENTURE 0.5.2

var player: CharacterBody3D
var ship: CharacterBody3D
var camera: Camera3D
var chest: Node3D

var body_model: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D

var status_label: Label
var inventory_label: Label
var speed_label: Label
var interact_button: Button
var run_button: Button
var joystick_base: Panel
var joystick_knob: Panel

var joystick_vector := Vector2.ZERO
var joystick_center := Vector2.ZERO
var joystick_touch := -1
var camera_touch := -1

var camera_yaw := 0.0
var camera_pitch := 0.3
var camera_distance := 10.0

var running := false
var on_ship := false
var chest_opened := false
var egg_count := 0
var animation_time := 0.0
var ship_speed := 0.0


func _ready() -> void:
	_create_world()
	_create_island()
	_create_dock()
	_create_ship()
	_create_player()
	_create_chest()
	_create_camera()
	_create_ui()


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	return mat


func _box(
	parent: Node3D,
	position: Vector3,
	dimensions: Vector3,
	color: Color,
	collision: bool = false,
	rotation_value: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()

	box.size = dimensions
	mesh.mesh = box
	mesh.material_override = _material(color)
	mesh.position = position
	mesh.rotation = rotation_value

	parent.add_child(mesh)

	if collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()

		box_shape.size = dimensions
		shape.shape = box_shape
		body.add_child(shape)
		mesh.add_child(body)

	return mesh


func _sphere(
	parent: Node3D,
	position: Vector3,
	radius: float,
	color: Color
) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()

	sphere.radius = radius
	sphere.height = radius * 2.0

	mesh.mesh = sphere
	mesh.material_override = _material(color)
	mesh.position = position
	parent.add_child(mesh)

	return mesh


func _cylinder(
	parent: Node3D,
	position: Vector3,
	top_radius: float,
	bottom_radius: float,
	height: float,
	color: Color,
	collision: bool = false
) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()

	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height

	mesh.mesh = cylinder
	mesh.material_override = _material(color)
	mesh.position = position
	parent.add_child(mesh)

	if collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cylinder_shape := CylinderShape3D.new()

		cylinder_shape.radius = max(top_radius, bottom_radius)
		cylinder_shape.height = height
		shape.shape = cylinder_shape

		body.add_child(shape)
		mesh.add_child(body)

	return mesh


func _create_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.9

	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	add_child(sun)

	_box(
		self,
		Vector3(0, -0.6, 0),
		Vector3(2000, 0.2, 2000),
		Color(0.08, 0.48, 0.72)
	)


func _create_island() -> void:
	var island_center := Vector3(0, -1.5, -25)

	_cylinder(
		self,
		island_center,
		80.0,
		77.0,
		3.0,
		Color(0.31, 0.65, 0.22),
		true
	)

	# Pasir di sekitar pantai
	_cylinder(
		self,
		Vector3(0, -1.65, -25),
		84.0,
		81.0,
		1.2,
		Color(0.83, 0.72, 0.48)
	)

	# Jalan desa
	_box(
		self,
		Vector3(0, 0.04, -25),
		Vector3(7, 0.08, 135),
		Color(0.65, 0.52, 0.35)
	)

	_box(
		self,
		Vector3(0, 0.05, -25),
		Vector3(85, 0.08, 6),
		Color(0.65, 0.52, 0.35)
	)

	# Rumah desa
	_create_house(Vector3(-13, 0, 10))
	_create_house(Vector3(13, 0, 10))
	_create_house(Vector3(-14, 0, -15))
	_create_house(Vector3(14, 0, -15))
	_create_house(Vector3(-13, 0, -40))
	_create_house(Vector3(13, 0, -40))

	# Pohon
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	for i in range(48):
		var x := rng.randf_range(-70, 70)
		var z := rng.randf_range(-90, 40)

		if Vector2(x, z + 25).length() > 73:
			continue

		if abs(x) < 20:
			continue

		_create_tree(Vector3(x, 0, z))

	# Gunung
	_cylinder(
		self,
		Vector3(-40, 5, -60),
		0.0,
		17.0,
		10.0,
		Color(0.40, 0.43, 0.45),
		true
	)

	# Pintu gua
	_box(
		self,
		Vector3(-40, 1.7, -43),
		Vector3(4, 3.4, 0.3),
		Color(0.08, 0.08, 0.09)
	)

	_status("Jelajahi pulau dan cari telur!")


func _create_tree(position: Vector3) -> void:
	_cylinder(
		self,
		position + Vector3(0, 2, 0),
		0.45,
		0.55,
		4.0,
		Color(0.36, 0.21, 0.10),
		true
	)

	_sphere(
		self,
		position + Vector3(0, 5, 0),
		2.2,
		Color(0.12, 0.48, 0.13)
	)

	_sphere(
		self,
		position + Vector3(-0.8, 5.7, 0),
		1.5,
		Color(0.16, 0.57, 0.17)
	)


func _create_house(position: Vector3) -> void:
	var house := Node3D.new()
	house.position = position
	add_child(house)

	var wall_color := Color(0.82, 0.70, 0.53)
	var wood_color := Color(0.30, 0.17, 0.09)
	var roof_color := Color(0.48, 0.16, 0.10)
	var glass_color := Color(0.34, 0.72, 0.84)

	# Fondasi
	_box(
		house,
		Vector3(0, 0.35, 0),
		Vector3(8.5, 0.7, 7.5),
		Color(0.47, 0.47, 0.45),
		true
	)

	# Dinding utama
	_box(
		house,
		Vector3(0, 2.4, 0),
		Vector3(8, 4, 6.8),
		wall_color,
		true
	)

	# Atap miring kanan dan kiri
	_box(
		house,
		Vector3(-2.0, 5.45, 0),
		Vector3(4.8, 0.35, 8.2),
		roof_color,
		true,
		Vector3(0, 0, 0.55)
	)

	_box(
		house,
		Vector3(2.0, 5.45, 0),
		Vector3(4.8, 0.35, 8.2),
		roof_color,
		true,
		Vector3(0, 0, -0.55)
	)

	# Penutup sisi segitiga depan dan belakang.
	# Tidak menggunakan satu kotak persegi besar
	# supaya bentuknya mengikuti kemiringan atap.
	for side in [-1, 1]:
		for i in range(20):
			var x := -3.8 + float(i) * 0.4
			var height := 2.45 * (1.0 - abs(x) / 4.0)

			if height > 0.0:
				_box(
					house,
					Vector3(
						x,
						4.4 + height * 0.5,
						float(side) * 3.35
					),
					Vector3(0.43, height, 0.2),
					wall_color
				)

	# Pintu
	_box(
		house,
		Vector3(0, 1.7, 3.46),
		Vector3(1.5, 2.7, 0.18),
		wood_color
	)

	_box(
		house,
		Vector3(0.48, 1.65, 3.57),
		Vector3(0.08, 0.08, 0.08),
		Color(0.95, 0.75, 0.20)
	)

	# Jendela depan
	for x in [-2.5, 2.5]:
		_box(
			house,
			Vector3(x, 2.5, 3.46),
			Vector3(1.5, 1.5, 0.16),
			wood_color
		)

		_box(
			house,
			Vector3(x, 2.5, 3.56),
			Vector3(1.25, 1.25, 0.08),
			glass_color
		)

		_box(
			house,
			Vector3(x, 2.5, 3.62),
			Vector3(0.08, 1.3, 0.08),
			wood_color
		)

		_box(
			house,
			Vector3(x, 2.5, 3.62),
			Vector3(1.3, 0.08, 0.08),
			wood_color
		)

	# Teras
	_box(
		house,
		Vector3(0, 0.35, 4.8),
		Vector3(7, 0.4, 3.0),
		wood_color,
		true
	)

	for x in [-3.0, 3.0]:
		_box(
			house,
			Vector3(x, 1.9, 5.8),
			Vector3(0.25, 3.2, 0.25),
			wood_color
		)

	_box(
		house,
		Vector3(0, 3.6, 4.8),
		Vector3(7.5, 0.25, 3.5),
		roof_color
	)

	# Cerobong
	_box(
		house,
		Vector3(2.4, 6.0, -1.0),
		Vector3(0.8, 2.0, 0.8),
		Color(0.50, 0.50, 0.48)
	)


func _create_dock() -> void:
	var dock_color := Color(0.43, 0.27, 0.12)

	# Dermaga dari pantai menuju laut
	_box(
		self,
		Vector3(0, 0.5, 59),
		Vector3(5, 0.5, 34),
		dock_color,
		true
	)

	# Papan-papan dermaga
	for z in range(43, 76, 2):
		_box(
			self,
			Vector3(0, 0.78, float(z)),
			Vector3(5.1, 0.12, 1.8),
			Color(0.52, 0.34, 0.17)
		)

	# Tiang dermaga
	for z in range(44, 76, 6):
		for x in [-2.2, 2.2]:
			_cylinder(
				self,
				Vector3(x, -0.4, float(z)),
				0.25,
				0.25,
				2.5,
				dock_color
			)

	# Tangga menuju kapal
	_box(
		self,
		Vector3(3.1, 0.3, 67),
		Vector3(2.0, 0.2, 1.2),
		dock_color,
		true
	)


func _create_ship() -> void:
	ship = CharacterBody3D.new()
	ship.name = "Ship"
	ship.position = Vector3(6, 0.1, 67)
	add_child(ship)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()

	box_shape.size = Vector3(3.5, 1.5, 7.5)
	shape.shape = box_shape
	shape.position = Vector3(0, 0.7, 0)
	ship.add_child(shape)

	# Badan kapal
	_box(
		ship,
		Vector3(0, 0.5, 0),
		Vector3(3.5, 1.0, 7.5),
		Color(0.40, 0.20, 0.08)
	)

	# Geladak
	_box(
		ship,
		Vector3(0, 1.1, 0),
		Vector3(3.6, 0.25, 7.6),
		Color(0.65, 0.42, 0.20)
	)

	# Ujung kapal
	_box(
		ship,
		Vector3(0, 0.7, -4.0),
		Vector3(2.0, 1.0, 1.5),
		Color(0.40, 0.20, 0.08)
	)

	# Tiang layar
	_cylinder(
		ship,
		Vector3(0, 3.0, 0),
		0.18,
		0.18,
		4.0,
		Color(0.32, 0.20, 0.10)
	)

	# Layar
	_box(
		ship,
		Vector3(0, 3.5, 0),
		Vector3(2.8, 2.5, 0.12),
		Color(0.94, 0.91, 0.78)
	)

	# Kabin kapal
	_box(
		ship,
		Vector3(0, 1.8, 2.2),
		Vector3(2.5, 1.5, 2.0),
		Color(0.73, 0.54, 0.30)
	)


func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.8, 60)
	add_child(player)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()

	capsule.radius = 0.4
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)

	body_model = Node3D.new()
	player.add_child(body_model)

	var skin := Color(0.90, 0.68, 0.47)
	var shirt := Color(0.15, 0.48, 0.85)
	var pants := Color(0.13, 0.20, 0.35)
	var shoes := Color(0.12, 0.12, 0.13)
	var hair := Color(0.16, 0.10, 0.06)

	# Badan
	_box(
		body_model,
		Vector3(0, 0, 0),
		Vector3(0.75, 0.8, 0.38),
		shirt
	)

	# Kepala
	_sphere(
		body_model,
		Vector3(0, 0.72, 0),
		0.32,
		skin
	)

	# Rambut
	_box(
		body_model,
		Vector3(0, 0.94, 0),
		Vector3(0.58, 0.20, 0.48),
		hair
	)

	# Mata
	for x in [-0.12, 0.12]:
		_sphere(
			body_model,
			Vector3(x, 0.75, -0.27),
			0.045,
			Color.BLACK
		)

	# Tangan kiri
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.48, 0.30, 0)
	body_model.add_child(left_arm)

	_box(
		left_arm,
		Vector3(0, -0.28, 0),
		Vector3(0.25, 0.65, 0.28),
		shirt
	)

	_box(
		left_arm,
		Vector3(0, -0.62, 0),
		Vector3(0.24, 0.15, 0.25),
		skin
	)

	# Tangan kanan
	right_arm = Node3D.new()
	right_arm.position = Vector3(0.48, 0.30, 0)
	body_model.add_child(right_arm)

	_box(
		right_arm,
		Vector3(0, -0.28, 0),
		Vector3(0.25, 0.65, 0.28),
		shirt
	)

	_box(
		right_arm,
		Vector3(0, -0.62, 0),
		Vector3(0.24, 0.15, 0.25),
		skin
	)

	# Kaki kiri
	left_leg = Node3D.new()
	left_leg.position = Vector3(-0.20, -0.38, 0)
	body_model.add_child(left_leg)

	_box(
		left_leg,
		Vector3(0, -0.30, 0),
		Vector3(0.32, 0.65, 0.35),
		pants
	)

	_box(
		left_leg,
		Vector3(0, -0.65, -0.08),
		Vector3(0.34, 0.18, 0.48),
		shoes
	)

	# Kaki kanan
	right_leg = Node3D.new()
	right_leg.position = Vector3(0.20, -0.38, 0)
	body_model.add_child(right_leg)

	_box(
		right_leg,
		Vector3(0, -0.30, 0),
		Vector3(0.32, 0.65, 0.35),
		pants
	)

	_box(
		right_leg,
		Vector3(0, -0.65, -0.08),
		Vector3(0.34, 0.18, 0.48),
		shoes
	)


func _create_chest() -> void:
	chest = Node3D.new()
	chest.position = Vector3(8, 0, -25)
	add_child(chest)

	_box(
		chest,
		Vector3(0, 0.5, 0),
		Vector3(1.8, 1.0, 1.2),
		Color(0.48, 0.26, 0.08)
	)

	_box(
		chest,
		Vector3(0, 1.05, 0),
		Vector3(1.9, 0.4, 1.3),
		Color(0.62, 0.35, 0.12)
	)

	_box(
		chest,
		Vector3(0, 0.7, -0.65),
		Vector3(0.25, 0.4, 0.15),
		Color(0.95, 0.75, 0.15)
	)


func _create_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70
	camera.near = 0.1
	camera.far = 1000
	add_child(camera)


func _process(delta: float) -> void:
	if player == null or camera == null:
		return

	_update_camera(delta)
	_update_interaction()
	_update_inventory()

	if on_ship:
		speed_label.text = "Kecepatan kapal: %.1f" % ship_speed
	elif running:
		speed_label.text = "Mode: Lari"
	else:
		speed_label.text = "Mode: Jalan"


func _physics_process(delta: float) -> void:
	if player == null:
		return

	if on_ship:
		_control_ship(delta)
		return

	var input_direction := joystick_vector

	if input_direction.length() < 0.1:
		input_direction = Input.get_vector(
			"ui_left",
			"ui_right",
			"ui_up",
			"ui_down"
		)

	var forward := -camera.global_basis.z
	var right := camera.global_basis.x

	forward.y = 0
	right.y = 0

	forward = forward.normalized()
	right = right.normalized()

	var direction := (
		right * input_direction.x
		- forward * input_direction.y
	).normalized()

	var move_speed := 5.0

	if running:
		move_speed = 9.0

	player.velocity.x = direction.x * move_speed
	player.velocity.z = direction.z * move_speed

	if not player.is_on_floor():
		player.velocity.y -= 25.0 * delta
	else:
		player.velocity.y = 0.0

	player.move_and_slide()

	if direction.length() > 0.1:
		var target_angle := atan2(direction.x, direction.z)

		body_model.rotation.y = lerp_angle(
			body_model.rotation.y,
			target_angle,
			delta * 12.0
		)

		animation_time += delta * move_speed

		var swing := sin(animation_time * 2.0) * 0.65

		left_arm.rotation.x = swing
		right_arm.rotation.x = -swing
		left_leg.rotation.x = -swing
		right_leg.rotation.x = swing

	else:
		left_arm.rotation.x = lerp(
			left_arm.rotation.x, 0.0, delta * 8.0
		)
		right_arm.rotation.x = lerp(
			right_arm.rotation.x, 0.0, delta * 8.0
		)
		left_leg.rotation.x = lerp(
			left_leg.rotation.x, 0.0, delta * 8.0
		)
		right_leg.rotation.x = lerp(
			right_leg.rotation.x, 0.0, delta * 8.0
		)


func _control_ship(delta: float) -> void:
	var steering := joystick_vector.x
	var acceleration := -joystick_vector.y

	ship_speed = move_toward(
		ship_speed,
		acceleration * 14.0,
		delta * 7.0
	)

	ship.rotation.y -= steering * delta * 1.5

	var forward := -ship.global_basis.z

	ship.velocity = forward * ship_speed
	ship.move_and_slide()

	player.global_position = (
		ship.global_position + Vector3(0, 3, 1)
	)


func _update_camera(delta: float) -> void:
	var target: Vector3

	if on_ship:
		target = ship.global_position + Vector3(0, 2, 0)
	else:
		target = player.global_position + Vector3(0, 0.6, 0)

	var offset := Vector3(
		sin(camera_yaw) * cos(camera_pitch),
		sin(camera_pitch),
		cos(camera_yaw) * cos(camera_pitch)
	) * camera_distance

	var desired_position := target + offset

	# Raycast agar kamera tidak menembus rumah atau pohon.
	var query := PhysicsRayQueryParameters3D.create(
		target,
		desired_position
	)

	query.collision_mask = 1
	query.exclude = [player.get_rid(), ship.get_rid()]

	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if not result.is_empty():
		desired_position = result.position + result.normal * 0.25

	camera.global_position = camera.global_position.lerp(
		desired_position,
		delta * 12.0
	)

	camera.look_at(target, Vector3.UP)


func _update_interaction() -> void:
	if on_ship:
		interact_button.text = "TURUN"
		interact_button.show()
		return

	var ship_distance := player.global_position.distance_to(
		ship.global_position
	)

	var chest_distance := player.global_position.distance_to(
		chest.global_position
	)

	if ship_distance < 8.0:
		interact_button.text = "NAIK KAPAL"
		interact_button.show()

	elif chest_distance < 4.0 and not chest_opened:
		interact_button.text = "BUKA PETI"
		interact_button.show()

	else:
		interact_button.hide()


func _interact() -> void:
	if on_ship:
		on_ship = false
		ship_speed = 0.0

		player.global_position = (
			ship.global_position
			+ ship.global_basis.x * -3.0
			+ Vector3(0, 2.0, 0)
		)

		_status("Turun dari kapal")
		return

	if player.global_position.distance_to(
		ship.global_position
	) < 8.0:
		on_ship = true
		_status("Mengendalikan kapal")
		return

	if not chest_opened and player.global_position.distance_to(
		chest.global_position
	) < 4.0:
		chest_opened = true
		egg_count += 1
		chest.hide()
		_status("Kamu mendapatkan 1 telur!")


func _create_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	canvas.add_child(ui)

	# Status
	status_label = Label.new()
	status_label.position = Vector2(25, 20)
	status_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(status_label)

	# Inventaris
	inventory_label = Label.new()
	inventory_label.position = Vector2(25, 55)
	inventory_label.add_theme_font_size_override("font_size", 20)
	ui.add_child(inventory_label)

	# Kecepatan
	speed_label = Label.new()
	speed_label.position = Vector2(25, 85)
	speed_label.add_theme_font_size_override("font_size", 18)
	ui.add_child(speed_label)

	# Joystick
	joystick_base = Panel.new()
	joystick_base.position = Vector2(35, 500)
	joystick_base.size = Vector2(160, 160)
	joystick_base.modulate = Color(1, 1, 1, 0.35)
	ui.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.position = Vector2(55, 55)
	joystick_knob.size = Vector2(50, 50)
	joystick_knob.modulate = Color(1, 1, 1, 0.8)
	joystick_base.add_child(joystick_knob)

	joystick_center = Vector2(115, 580)

	# Tombol interaksi
	interact_button = Button.new()
	interact_button.text = "INTERAKSI"
	interact_button.position = Vector2(1000, 460)
	interact_button.size = Vector2(220, 65)
	interact_button.pressed.connect(_interact)
	ui.add_child(interact_button)

	# Tombol lari
	run_button = Button.new()
	run_button.text = "LARI"
	run_button.position = Vector2(1000, 540)
	run_button.size = Vector2(220, 65)
	run_button.pressed.connect(_toggle_run)
	ui.add_child(run_button)

	# Tombol tas
	var bag_button := Button.new()
	bag_button.text = "TAS"
	bag_button.position = Vector2(1000, 620)
	bag_button.size = Vector2(220, 65)
	bag_button.pressed.connect(_show_bag)
	ui.add_child(bag_button)

	_status("Selamat datang di Ocean Egg Adventure!")


func _toggle_run() -> void:
	running = not running

	if running:
		run_button.text = "JALAN"
		_status("Mode lari aktif")
	else:
		run_button.text = "LARI"
		_status("Mode jalan aktif")


func _update_inventory() -> void:
	inventory_label.text = "Telur: %d" % egg_count


func _show_bag() -> void:
	_status("Tas | Telur: %d" % egg_count)


func _status(message: String) -> void:
	if status_label != null:
		status_label.text = message


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(
				joystick_center
			) < 100.0:
				joystick_touch = event.index
				_update_joystick(event.position)
			else:
				camera_touch = event.index

		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_vector = Vector2.ZERO
				joystick_knob.position = Vector2(55, 55)

			if event.index == camera_touch:
				camera_touch = -1

	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			_update_joystick(event.position)

		elif event.index == camera_touch:
			camera_yaw -= event.relative.x * 0.008
			camera_pitch += event.relative.y * 0.008
			camera_pitch = clamp(camera_pitch, -0.1, 1.2)

	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(
			MOUSE_BUTTON_RIGHT
		):
			camera_yaw -= event.relative.x * 0.008
			camera_pitch += event.relative.y * 0.008
			camera_pitch = clamp(camera_pitch, -0.1, 1.2)

	elif event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_SHIFT:
				_toggle_run()

			if event.keycode == KEY_E:
				_interact()


func _update_joystick(position: Vector2) -> void:
	var offset := position - joystick_center

	offset = offset.limit_length(60.0)

	joystick_vector = offset / 60.0

	joystick_knob.position = (
		Vector2(55, 55) + offset
	)
