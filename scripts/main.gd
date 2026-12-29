extends Node3D

var player: CharacterBody3D
var ship: CharacterBody3D
var camera: Camera3D
var chest: StaticBody3D

var status_label: Label
var action_button: Button
var joystick_base: Panel
var joystick_knob: Panel

var joystick := Vector2.ZERO
var joystick_touch := -1
var camera_touch := -1

var camera_yaw := 0.0
var camera_pitch := -0.25
var camera_distance := 7.0
var ship_speed := 0.0

var in_ship := false
var egg_owned := false
var near_chest := false
var near_ship := false


func _ready() -> void:
	_make_world()
	_make_mountain()
	_make_cave()
	_make_ship()
	_make_player()
	_make_camera()
	_make_ui()


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size

	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = _material(color)
	parent.add_child(obj)

	return obj


func _collision_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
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


func _make_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("79bce5")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.9

	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.4
	add_child(sun)

	_box(self, Vector3(1000, 0.2, 1000), Vector3(0, -1, 0), Color("1689b5"))

	var island := StaticBody3D.new()
	island.position = Vector3(0, 0, -25)
	island.collision_layer = 3
	add_child(island)

	var mesh := CylinderMesh.new()
	mesh.top_radius = 48
	mesh.bottom_radius = 48
	mesh.height = 1

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(Color("579b48"))
	island.add_child(visual)

	var shape := CylinderShape3D.new()
	shape.radius = 48
	shape.height = 1

	var collision := CollisionShape3D.new()
	collision.shape = shape
	island.add_child(collision)

	_collision_box(self, Vector3(4, 0.4, 30), Vector3(0, 0.2, 30), Color("91623a"))

	_make_house(Vector3(-12, 0.5, -20))
	_make_house(Vector3(12, 0.5, -20))
	_make_house(Vector3(-12, 0.5, -35))
	_make_house(Vector3(12, 0.5, -35))

	for i in range(12):
		var angle := float(i) * TAU / 12.0

		_make_tree(Vector3(
			cos(angle) * 38,
			0.5,
			-25 + sin(angle) * 38
		))

	chest = _collision_box(
		self,
		Vector3(1.5, 1, 1),
		Vector3(0, 1, -25),
		Color("b67a2e")
	)

	_box(chest, Vector3(1.6, 0.15, 1.1), Vector3(0, 0.55, 0), Color("f0c044"))


func _make_house(pos: Vector3) -> void:
	var house := Node3D.new()
	house.position = pos
	add_child(house)

	var wood := Color("bc8957")
	var roof := Color("9b4435")

	_collision_box(house, Vector3(6, 3.5, 0.4), Vector3(0, 1.75, 2.5), wood)
	_collision_box(house, Vector3(0.4, 3.5, 5), Vector3(-3, 1.75, 0), wood)
	_collision_box(house, Vector3(0.4, 3.5, 5), Vector3(3, 1.75, 0), wood)
	_collision_box(house, Vector3(2, 3.5, 0.4), Vector3(-2, 1.75, -2.5), wood)
	_collision_box(house, Vector3(2, 3.5, 0.4), Vector3(2, 1.75, -2.5), wood)
	_collision_box(house, Vector3(6.5, 0.4, 6), Vector3(0, 4.1, 0), roof)


func _make_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)

	_collision_box(
		tree,
		Vector3(0.8, 5, 0.8),
		Vector3(0, 2.5, 0),
		Color("75462a")
	)

	for i in range(3):
		var leaves := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 2.5 - i * 0.4
		mesh.height = 4 - i * 0.4
		leaves.mesh = mesh
		leaves.position = Vector3(0, 4 + i, 0)
		leaves.material_override = _material(Color("398744"))
		tree.add_child(leaves)


# GUNUNG

func _make_mountain() -> void:
	var mountain := Node3D.new()
	mountain.position = Vector3(0, 0.5, -68)
	add_child(mountain)

	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.0
	mesh.bottom_radius = 18.0
	mesh.height = 34.0
	mesh.radial_segments = 16

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 17.0
	visual.material_override = _material(Color("737b72"))
	mountain.add_child(visual)

	var peak_mesh := CylinderMesh.new()
	peak_mesh.top_radius = 0.2
	peak_mesh.bottom_radius = 5.0
	peak_mesh.height = 9.0
	peak_mesh.radial_segments = 12

	var peak := MeshInstance3D.new()
	peak.mesh = peak_mesh
	peak.position.y = 34.0
	peak.material_override = _material(Color("e6e9e8"))
	mountain.add_child(peak)

	for i in range(8):
		_collision_box(
			self,
			Vector3(5, 1, 3),
			Vector3(0, 1 + float(i), -46 - float(i) * 1.8),
			Color("8b8974")
		)


# GUA

func _make_cave() -> void:
	var cave := Node3D.new()
	cave.position = Vector3(25, 0.5, -35)
	add_child(cave)

	var rock := Color("626969")

	_collision_box(cave, Vector3(2, 6, 12), Vector3(-4, 3, 0), rock)
	_collision_box(cave, Vector3(2, 6, 12), Vector3(4, 3, 0), rock)
	_collision_box(cave, Vector3(10, 2, 12), Vector3(0, 7, 0), rock)
	_collision_box(cave, Vector3(10, 6, 2), Vector3(0, 3, -6), rock)

	_box(
		cave,
		Vector3(6, 5, 0.2),
		Vector3(0, 3, -4.9),
		Color("353a3a")
	)

	_box(
		cave,
		Vector3(0.3, 1.5, 0.3),
		Vector3(-2, 2.5, -4),
		Color("ffd27a")
	)


# KAPAL

func _make_ship() -> void:
	ship = CharacterBody3D.new()
	ship.position = Vector3(6, 0.2, 42)
	ship.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(ship)

	_box(ship, Vector3(2.4, 1, 5), Vector3.ZERO, Color("754321"))
	_box(ship, Vector3(2, 0.2, 4.5), Vector3(0, 0.6, 0), Color("b98449"))
	_box(ship, Vector3(0.2, 5, 0.2), Vector3(0, 3, 0), Color("50301b"))
	_box(ship, Vector3(0.05, 2.5, 2), Vector3(0.2, 3.3, -0.4), Color("f2eee2"))

	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 1, 5)

	var collision := CollisionShape3D.new()
	collision.shape = shape
	ship.add_child(collision)


# PEMAIN

func _make_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.3, 35)
	add_child(player)

	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6

	var collision := CollisionShape3D.new()
	collision.shape = shape
	player.add_child(collision)

	_box(player, Vector3(0.7, 0.9, 0.4), Vector3.ZERO, Color("347bc4"))

	var head := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.7
	head.mesh = mesh
	head.position = Vector3(0, 0.65, 0)
	head.material_override = _material(Color("e3aa78"))
	player.add_child(head)

	for side in [-1, 1]:
		_box(
			player,
			Vector3(0.22, 0.65, 0.25),
			Vector3(side * 0.2, -0.6, 0),
			Color("344458")
		)

	_box(
		player,
		Vector3(0.5, 0.6, 0.25),
		Vector3(0, 0, 0.3),
		Color("a97536")
	)


# KAMERA

func _make_camera() -> void:
	camera = Camera3D.new()
	add_child(camera)

	camera.position = player.position + Vector3(0, 3, 7)
	camera.current = true
	camera.look_at(player.position)


func _process(delta: float) -> void:
	if in_ship:
		_move_ship(delta)
	else:
		_move_player(delta)

	_update_camera(delta)
	_check_interaction()


func _move_player(delta: float) -> void:
	var direction := Vector3(
		joystick.x,
		0,
		joystick.y
	).rotated(Vector3.UP, camera_yaw)

	if direction.length() > 0.05:
		player.velocity.x = direction.x * 5
		player.velocity.z = direction.z * 5

		var angle := atan2(direction.x, direction.z)

		player.rotation.y = lerp_angle(
			player.rotation.y,
			angle,
			min(delta * 10, 1.0)
		)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, delta * 20)
		player.velocity.z = move_toward(player.velocity.z, 0, delta * 20)

	if not player.is_on_floor():
		player.velocity.y -= 18 * delta
	else:
		player.velocity.y = 0

	player.move_and_slide()

	if player.position.y < -4:
		player.position = Vector3(0, 2, 35)
		player.velocity = Vector3.ZERO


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


func _update_camera(delta: float) -> void:
	var target: Node3D = player

	if in_ship:
		target = ship

	var focus := target.global_position + Vector3.UP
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
		min(delta * 12, 1.0)
	)

	camera.look_at(focus)


# INTERAKSI

func _check_interaction() -> void:
	near_ship = false
	near_chest = false

	if in_ship:
		near_ship = true
	else:
		near_ship = player.position.distance_to(ship.position) < 5

		if not egg_owned and is_instance_valid(chest):
			near_chest = player.position.distance_to(chest.position) < 3

	action_button.visible = near_ship or near_chest

	if near_chest:
		action_button.text = "Buka peti"
	elif in_ship:
		action_button.text = "Turun"
	else:
		action_button.text = "Naik kapal"


func _interact() -> void:
	if near_chest:
		egg_owned = true
		chest.queue_free()
		status_label.text = "Telur: 1"
		return

	if near_ship:
		in_ship = not in_ship
		player.visible = not in_ship

		if in_ship:
			player.position = ship.position + Vector3.UP * 3
		else:
			player.position = ship.position + ship.global_basis.x * 4
			player.position.y = 2
			player.velocity = Vector3.ZERO

		ship_speed = 0


# TAMPILAN DAN TOMBOL

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(20, 20)
	status_label.text = "Ocean Egg Adventure 0.5 | Telur: 0"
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

	action_button = Button.new()
	action_button.position = Vector2(1050, 550)
	action_button.size = Vector2(180, 80)
	action_button.visible = false
	action_button.pressed.connect(_interact)
	ui.add_child(action_button)


func _unhandled_input(event: InputEvent) -> void:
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