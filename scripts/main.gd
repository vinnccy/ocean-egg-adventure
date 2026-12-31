extends Node3D

# OCEAN EGG ADVENTURE 0.9.0
# Pulau pertama baru: pemukiman, pasar, pertanian, dermaga besar,
# gunung berpuncak rata, NPC, monster kecil, dan 5 tingkat telur.

var ship: CharacterBody3D
var player: CharacterBody3D
var camera: Camera3D
var ui: Control
var status_label: Label
var inventory_label: Label
var speed_label: Label
var hp_label: Label
var board_button: Button
var chest_button: Button
var talk_button: Button
var attack_button: Button
var run_button: Button
var walk_button: Button
var jump_button: Button
var bag_button: Button
var bag_panel: Panel
var bag_content: Label
var profile_button: Button
var profile_panel: Panel
var profile_name_input: LineEdit
var profile_info: Label
var exp_bar: ProgressBar
var power_buttons: Array[Button] = []
var profile_open := false
var player_name := "Petualang"
var player_level := 1
var player_exp := 0
const SAVE_PATH = "user://ocean_egg_save.cfg"
var on_island := false
var bag_open := false
var running := false
var egg_count := 0
var jump_requested := false
var jump_buffer := 0.0
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var walk_time := 0.0
var joystick := Vector2.ZERO
var joy_center := Vector2.ZERO
var joy_touch := -1
var camera_touches := {}
var camera_yaw := 0.0
var camera_pitch := -0.25
var zoom_distance := 6.0
var target_zoom := 6.0
var ship_speed := 0.0
var last_screen := Vector2.ZERO

const ISLAND_RADIUS = 150.0
const GROUND_Y = 0.6
const MOUNTAIN_CENTER = Vector3(0,0,-75)
const MOUNTAIN_RADIUS = 55.0
const SUMMIT_RADIUS = 13.0
const MOUNTAIN_HEIGHT = 22.0
const JUMP_POWER = 8.0
const GRAVITY = 20.0
const DOCK_POINT = Vector3(18,0,177)
const PLAYER_SPAWN = Vector3(12,1.8,177)
const SHIP_SPAWN = Vector3(22,-0.35,177)

const EGG_NAMES = ["Common","Uncommon","Rare","Epic","Legendaris"]
const EGG_POWERS = ["Angin","Daun","Air","Api","Petir"]
const EGG_EXP = [50,75,100,150,300]
const EGG_COLORS = [Color(0.85,0.85,0.85),Color(0.3,0.85,0.35),Color(0.25,0.55,1.0),Color(0.75,0.35,0.95),Color(1.0,0.75,0.15)]

var eggs_found := [false,false,false,false,false]
var chests: Array[Node3D] = []
var villagers: Array[Dictionary] = []
var guides: Array[Dictionary] = []
var monsters: Array[Dictionary] = []
var hp := 100
var hurt_wait := 0.0
var speed_time := 0.0
var leap_time := 0.0
var road_tool: SurfaceTool
var materials := {}


func _dasar_ready() -> void:
    _world()
    _island()
    _mountain()
    _roads()
    _village()
    _market()
    _farm()
    _dock()
    _nature()
    _ship()
    _player()
    _chests()
    _people()
    _monsters()
    _camera()
    _load_progress()
    _ui()
    _status("Selamat datang di Ocean Egg Adventure 0.9.0!")


func _physics_process(delta: float) -> void:
    if bag_open or profile_open:
        return
    _move_villagers(delta)
    if on_island:
        _move_player(delta)
        _move_monsters(delta)
    else:
        _move_ship(delta)


func _process(delta: float) -> void:
    _camera_follow(delta)
    _interactions()
    if ui != null:
        var screen := get_viewport().get_visible_rect().size
        if screen != last_screen:
            last_screen = screen
            _layout_ui()
        ui.queue_redraw()


func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    return m


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    n.mesh = mesh
    n.position = pos
    if not materials.has(color):
        materials[color] = _mat(color)
    n.material_override = materials[color]
    parent.add_child(n)
    return n


func _solid(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var n := _box(parent,pos,size,color)
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    cs.shape = shape
    body.add_child(cs)
    return n


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    n.mesh = mesh
    n.position = pos
    n.material_override = _mat(color)
    parent.add_child(n)
    return n


func _world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.48,0.72,0.95)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.75,0.85,1.0)
    e.ambient_light_energy = 0.9
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55,-25,0)
    sun.light_energy = 1.4
    add_child(sun)

    var ocean := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(900,900)
    ocean.mesh = plane
    ocean.position.y = -0.4
    var water := _mat(Color(0.025,0.32,0.53))
    water.roughness = 0.25
    water.metallic = 0.15
    ocean.material_override = water
    add_child(ocean)


func _tree(parent: Node3D, p: Vector3, scale_value: float) -> void:
    var tree := Node3D.new()
    tree.position = p
    tree.scale = Vector3.ONE*scale_value
    parent.add_child(tree)
    _solid(tree,Vector3(0,2.2,0),Vector3(0.55,4.4,0.55),Color(0.32,0.17,0.07))
    var colors := [
        Color(0.07,0.30,0.09),
        Color(0.10,0.39,0.12),
        Color(0.16,0.48,0.14)
    ]
    for i in range(3):
        _cylinder(tree,Vector3(0,3.5+i*0.85,0),1.65-i*0.32,1.6,colors[i])


func _ship() -> void:
    ship = CharacterBody3D.new()
    ship.position = SHIP_SPAWN
    ship.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
    add_child(ship)

    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.2,0.8,4.2)
    cs.shape = shape
    cs.position.y = 0.4
    ship.add_child(cs)

    _box(ship,Vector3(0,0.4,0),Vector3(2.2,0.65,4.2),Color(0.36,0.16,0.07))
    _box(ship,Vector3(0,0.78,0),Vector3(1.85,0.12,3.7),Color(0.55,0.31,0.13))
    _box(ship,Vector3(0,1.9,-0.3),Vector3(0.18,3.2,0.18),Color(0.25,0.12,0.05))
    _box(ship,Vector3(0,2,-0.3),Vector3(1.8,1.8,0.1),Color(0.93,0.88,0.69))


# =========================================================
# PULAU DAN GUNUNG
# =========================================================

func _island() -> void:
    _cylinder(self,Vector3(0,0.05,0),ISLAND_RADIUS,1.0,Color(0.76,0.66,0.39))
    _cylinder(self,Vector3(0,0.56,0),ISLAND_RADIUS-6.0,0.08,Color(0.27,0.52,0.20))
    var body := StaticBody3D.new()
    body.position = Vector3(0,0.1,0)
    add_child(body)
    var cs := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = ISLAND_RADIUS
    shape.height = 1.0
    cs.shape = shape
    body.add_child(cs)


# Tinggi tanah: datar, lereng landai (bisa didaki), lalu puncak rata.
func _ground_height(x: float,z: float) -> float:
    var r := Vector2(x-MOUNTAIN_CENTER.x,z-MOUNTAIN_CENTER.z).length()
    var t := clampf((MOUNTAIN_RADIUS-r)/(MOUNTAIN_RADIUS-SUMMIT_RADIUS),0.0,1.0)
    return GROUND_Y+MOUNTAIN_HEIGHT*t


func _mountain_vertex(st: SurfaceTool,r: float,a: float) -> void:
    var x := MOUNTAIN_CENTER.x+sin(a)*r
    var z := MOUNTAIN_CENTER.z+cos(a)*r
    var y := _ground_height(x,z)
    var color := Color(0.27,0.50,0.20).lerp(Color(0.45,0.44,0.36),smoothstep(10.0,20.0,y))
    if r<=SUMMIT_RADIUS:
        color = Color(0.55,0.53,0.45)
    st.set_color(color)
    st.add_vertex(Vector3(x,y,z))


func _mountain() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var radii: Array[float] = [0.0]
    for i in range(1,25):
        if i<=4:
            radii.append(SUMMIT_RADIUS*float(i)/4.0)
        else:
            radii.append(lerpf(SUMMIT_RADIUS,MOUNTAIN_RADIUS,float(i-4)/20.0))
    for k in range(radii.size()-1):
        for i in range(96):
            var a0 := TAU*float(i)/96.0
            var a1 := TAU*float(i+1)/96.0
            var r0 := radii[k]
            var r1 := radii[k+1]
            for v in [[r0,a0],[r1,a1],[r1,a0],[r0,a0],[r0,a1],[r1,a1]]:
                _mountain_vertex(st,v[0],v[1])
    st.generate_normals()
    var mesh := st.commit()
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    visual.material_override = material
    add_child(visual)

    var body := StaticBody3D.new()
    add_child(body)
    var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
    shape.backface_collision = true
    var cs := CollisionShape3D.new()
    cs.shape = shape
    body.add_child(cs)


# =========================================================
# JALAN (menempel mengikuti tinggi tanah, semua tersambung)
# =========================================================

func _road_vertex(p: Vector2) -> void:
    road_tool.set_normal(Vector3.UP)
    road_tool.add_vertex(Vector3(p.x,_ground_height(p.x,p.y)+0.14,p.y))


func _road_quad(a: Vector2,b: Vector2,c: Vector2,d: Vector2) -> void:
    for p in [a,b,c,a,c,d]:
        _road_vertex(p)


func _road(a: Vector2,b: Vector2,width: float) -> void:
    var steps := maxi(1,int(ceil(a.distance_to(b)/1.5)))
    var side := (b-a).normalized().orthogonal()*width*0.5
    for i in range(steps):
        var p := a.lerp(b,float(i)/steps)
        var q := a.lerp(b,float(i+1)/steps)
        for k in range(4):
            var s0 := side*(float(k)/2.0-1.0)
            var s1 := side*(float(k+1)/2.0-1.0)
            _road_quad(p+s0,q+s0,q+s1,p+s1)
    for end in [a,b]:
        for i in range(16):
            var a0 := TAU*float(i)/16.0
            var a1 := TAU*float(i+1)/16.0
            _road_vertex(end)
            _road_vertex(end+Vector2(cos(a0),sin(a0))*width*0.5)
            _road_vertex(end+Vector2(cos(a1),sin(a1))*width*0.5)


func _summit_path() -> Array[Vector2]:
    var points: Array[Vector2] = []
    for i in range(81):
        var t := float(i)/80.0
        var r := lerpf(MOUNTAIN_RADIUS,SUMMIT_RADIUS-4.0,t)
        var a := t*TAU
        points.append(Vector2(sin(a)*r,MOUNTAIN_CENTER.z+cos(a)*r))
    points.append(Vector2(0,MOUNTAIN_CENTER.z))
    return points


func _roads() -> void:
    road_tool = SurfaceTool.new()
    road_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

    # Jalan utama dermaga -> kaki gunung.
    _road(Vector2(0,146),Vector2(0,-20),9.0)
    # Jalan ke puncak.
    var summit := _summit_path()
    for i in range(summit.size()-1):
        _road(summit[i],summit[i+1],6.0)

    # Jalan pemukiman dan jalur ke setiap pintu rumah.
    for z in [30.0,62.0,94.0]:
        _road(Vector2(0,z),Vector2(-70,z),6.0)
        for x in [-20.0,-36.0,-52.0,-68.0]:
            _road(Vector2(x,z-5.0),Vector2(x,z+5.0),2.4)

    # Pasar.
    _road(Vector2(0,62),Vector2(66,62),7.0)
    for x in [20.0,35.0,50.0,65.0]:
        _road(Vector2(x,55),Vector2(x,69),3.0)

    # Pertanian dan lumbung.
    _road(Vector2(0,30),Vector2(86,30),6.0)
    _road(Vector2(86,30),Vector2(86,23),3.0)
    for x in [34.0,64.0]:
        _road(Vector2(x,30),Vector2(x,24),3.0)

    # Rumah pelabuhan.
    _road(Vector2(0,128),Vector2(-23.5,128),4.0)

    # Padang monster.
    _road(Vector2(-70,30),Vector2(-92,4),5.0)
    _road(Vector2(-92,4),Vector2(-92,-35),5.0)

    var visual := MeshInstance3D.new()
    visual.name = "Jaringan_Jalan_Pulau"
    visual.mesh = road_tool.commit()
    var material := _mat(Color(0.62,0.47,0.29))
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    visual.material_override = material
    add_child(visual)


# =========================================================
# BANGUNAN
# =========================================================

func _sign(parent: Node3D,p: Vector3,text_value: String,size := 48) -> void:
    var label := Label3D.new()
    label.text = text_value
    label.position = p
    label.font_size = size
    label.pixel_size = 0.01
    label.outline_size = 10
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)


# Bagian depan rumah menghadap sumbu +Z lokal.
func _dasar_house(p: Vector3,turn: float,wall: Color,roof: Color) -> void:
    var h := Node3D.new()
    h.position = p
    h.rotation.y = turn
    add_child(h)
    _solid(h,Vector3(0,1.9,0),Vector3(7,3.8,6),wall)
    var a := _box(h,Vector3(-1.8,4.5,0),Vector3(4.4,0.25,6.8),roof)
    a.rotation.z = 0.5
    var b := _box(h,Vector3(1.8,4.5,0),Vector3(4.4,0.25,6.8),roof)
    b.rotation.z = -0.5
    _box(h,Vector3(0,4.3,0),Vector3(3.4,1.0,5.8),wall)
    _box(h,Vector3(0,1.2,3.03),Vector3(1.3,2.4,0.1),Color(0.32,0.17,0.08))
    for x in [-2.2,2.2]:
        _box(h,Vector3(x,2.2,3.03),Vector3(1.3,1.1,0.1),Color(0.35,0.72,0.85))


func _village() -> void:
    var walls := [Color(0.82,0.72,0.52),Color(0.75,0.80,0.82),Color(0.86,0.66,0.52)]
    var roofs := [Color(0.55,0.20,0.12),Color(0.20,0.34,0.50),Color(0.30,0.40,0.20)]
    var n := 0
    for z in [30.0,62.0,94.0]:
        for x in [-20.0,-36.0,-52.0,-68.0]:
            _house(Vector3(x,GROUND_Y,z-9.0),0.0,walls[n%3],roofs[(n+1)%3])
            _house(Vector3(x,GROUND_Y,z+9.0),PI,walls[(n+2)%3],roofs[n%3])
            n += 1
    _sign(self,Vector3(-8,4,40),"DESA NELAYAN")


func _market() -> void:
    var goods := [Color(0.95,0.45,0.1),Color(0.85,0.15,0.15),Color(0.95,0.85,0.2),Color(0.35,0.65,0.2)]
    var n := 0
    for z in [51.5,72.5]:
        for x in [20.0,35.0,50.0,65.0]:
            var base := Vector3(x,GROUND_Y,z)
            _solid(self,base+Vector3(0,0.6,0),Vector3(5,1.2,2.2),Color(0.45,0.27,0.12))
            for px in [-2.4,2.4]:
                _box(self,base+Vector3(px,1.6,0),Vector3(0.2,3.2,0.2),Color(0.30,0.17,0.08))
            _box(self,base+Vector3(0,3.3,0),Vector3(6,0.25,3.6),goods[(n+1)%4])
            for k in range(4):
                _box(self,base+Vector3(-1.8+k*1.2,1.4,0),Vector3(0.8,0.4,1.2),goods[(n+k)%4])
            n += 1
    _sign(self,Vector3(9,5,62),"PASAR",80)


func _farm() -> void:
    for x in [34.0,64.0]:
        _box(self,Vector3(x,GROUND_Y+0.04,13),Vector3(24,0.06,20),Color(0.42,0.29,0.15))
        for i in range(9):
            for k in range(6):
                var p := Vector3(x-10.0+i*2.5,GROUND_Y+0.45,6.0+k*2.8)
                _box(self,p,Vector3(0.6,0.8,0.6),Color(0.30,0.62,0.15) if k%2==0 else Color(0.85,0.72,0.2))
    _house(Vector3(86,GROUND_Y,18),0.0,Color(0.62,0.22,0.15),Color(0.35,0.22,0.12))
    _sign(self,Vector3(49,4,27),"LAHAN PERTANIAN")


func _dock() -> void:
    var wood := Color(0.52,0.32,0.15)
    var dark := Color(0.30,0.16,0.07)
    # Lantai dermaga sedikit di atas tanah agar bisa dilangkahi.
    _solid(self,Vector3(0,0.55,159),Vector3(12,0.3,30),wood)
    _solid(self,Vector3(0,0.55,177),Vector3(36,0.3,10),wood)
    for x in [-17.5,-9.0,9.0,17.5]:
        for z in [172.5,181.5]:
            _solid(self,Vector3(x,0.4,z),Vector3(0.6,1.8,0.6),dark)
    for z in [150.0,160.0]:
        for x in [-5.7,5.7]:
            _solid(self,Vector3(x,1.2,z),Vector3(0.5,1.4,0.5),dark)
    for p in [Vector3(-12,1.2,175),Vector3(-9,1.2,178),Vector3(-14,1.2,179)]:
        _solid(self,p,Vector3(1.4,1.0,1.4),Color(0.62,0.42,0.2))
    _sign(self,Vector3(0,5,150),"DERMAGA BESAR",64)
    _house(Vector3(-28,GROUND_Y,128),PI/2.0,Color(0.80,0.78,0.68),Color(0.15,0.42,0.62))
    _sign(self,Vector3(-28,7,128),"KANTOR PELABUHAN")


func _nature() -> void:
    for i in range(90):
        var a := TAU*float(i)/90.0
        var r := 137.0+float(i%3)*3.0
        var p := Vector3(sin(a)*r,GROUND_Y,cos(a)*r)
        if p.z>105.0 and absf(p.x)<50.0:
            continue
        _tree(self,p,0.8+float(i%4)*0.1)

    var path := _summit_path()
    var rng := RandomNumberGenerator.new()
    rng.seed = 77
    for i in range(90):
        var a := rng.randf_range(0.0,TAU)
        var r := rng.randf_range(SUMMIT_RADIUS+3.0,MOUNTAIN_RADIUS-2.0)
        var p := Vector2(sin(a)*r,MOUNTAIN_CENTER.z+cos(a)*r)
        var clear := absf(p.x)>7.0 or p.y<MOUNTAIN_CENTER.z
        for q in path:
            if p.distance_to(q)<6.0:
                clear = false
        if clear:
            _tree(self,Vector3(p.x,_ground_height(p.x,p.y)-0.2,p.y),0.7)
    _sign(self,Vector3(7,4,-20),"JALAN KE PUNCAK")
    _sign(self,Vector3(-92,4,-8),"AWAS MONSTER KECIL")


# =========================================================
# KARAKTER, NPC, MONSTER
# =========================================================

func _sphere(parent: Node3D,pos: Vector3,radius: float,color: Color) -> void:
    var n := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius*2.0
    mesh.radial_segments = 16
    mesh.rings = 8
    n.mesh = mesh
    n.position = pos
    n.material_override = _mat(color)
    parent.add_child(n)


# Model orang. Wajah menghadap -Z. Tinggi kaki ada di y = -0.82.
func _dasar_human(parent: Node3D,shirt: Color,pants: Color) -> Array[Node3D]:
    var skin := Color(0.86,0.64,0.44)
    _box(parent,Vector3(0,0.05,0),Vector3(0.65,0.65,0.32),shirt)
    _box(parent,Vector3(0,0.45,0),Vector3(0.18,0.18,0.18),skin)
    _sphere(parent,Vector3(0,0.68,0),0.26,skin)
    _box(parent,Vector3(0,0.92,0.02),Vector3(0.48,0.16,0.46),Color(0.15,0.09,0.05))
    for x in [-0.09,0.09]:
        _box(parent,Vector3(x,0.72,-0.25),Vector3(0.06,0.06,0.04),Color(0.05,0.05,0.05))
    _box(parent,Vector3(0,0.58,-0.245),Vector3(0.14,0.03,0.04),Color(0.55,0.25,0.2))
    var limbs: Array[Node3D] = []
    for x in [-0.42,0.42]:
        var arm := Node3D.new()
        arm.position = Vector3(x,0.32,0)
        parent.add_child(arm)
        _box(arm,Vector3(0,-0.2,0),Vector3(0.2,0.4,0.22),shirt)
        _box(arm,Vector3(0,-0.48,0),Vector3(0.18,0.2,0.2),skin)
        limbs.append(arm)
    for x in [-0.17,0.17]:
        var leg := Node3D.new()
        leg.position = Vector3(x,-0.25,0)
        parent.add_child(leg)
        _box(leg,Vector3(0,-0.23,0),Vector3(0.28,0.5,0.3),pants)
        _box(leg,Vector3(0,-0.5,-0.06),Vector3(0.3,0.14,0.42),Color(0.1,0.1,0.12))
        limbs.append(leg)
    return limbs


func _player() -> void:
    player = CharacterBody3D.new()
    player.position = PLAYER_SPAWN
    player.floor_max_angle = deg_to_rad(55.0)
    player.floor_snap_length = 0.5
    add_child(player)
    var cs := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.35
    shape.height = 1.6
    cs.shape = shape
    player.add_child(cs)
    var model := Node3D.new()
    player.add_child(model)
    var limbs := _human(model,Color(0.18,0.42,0.85),Color(0.12,0.20,0.35))
    left_arm = limbs[0]
    right_arm = limbs[1]
    left_leg = limbs[2]
    right_leg = limbs[3]
    player.visible = false


func _swing(limbs: Array,amount: float) -> void:
    limbs[0].rotation.x = amount
    limbs[1].rotation.x = -amount
    limbs[2].rotation.x = -amount
    limbs[3].rotation.x = amount


func _people() -> void:
    # Warga berjalan bolak-balik mengikuti jalan.
    var routes := [
        [Vector3(-66,0,31),Vector3(-4,0,31)],
        [Vector3(-4,0,61),Vector3(-66,0,61)],
        [Vector3(-66,0,95),Vector3(-4,0,95)],
        [Vector3(4,0,62),Vector3(62,0,62)],
        [Vector3(80,0,30),Vector3(8,0,30)],
        [Vector3(-2,0,30),Vector3(-2,0,125)],
        [Vector3(2,0,120),Vector3(2,0,0)]
    ]
    var shirts := [Color(0.8,0.3,0.25),Color(0.2,0.6,0.4),Color(0.9,0.65,0.2),Color(0.5,0.35,0.7)]
    for i in range(routes.size()):
        var node := Node3D.new()
        node.position = routes[i][0]+Vector3(0,GROUND_Y+0.82,0)
        add_child(node)
        var limbs := _human(node,shirts[i%4],Color(0.22,0.2,0.25))
        villagers.append({"node":node,"limbs":limbs,"a":routes[i][0],"b":routes[i][1],"forward":true,"time":float(i)})

    _guide("Pak Nelayan",Vector3(6,0,170),Color(0.1,0.5,0.55))
    _guide("Bu Pedagang",Vector3(8,0,58),Color(0.75,0.25,0.5))
    _guide("Penjaga Gunung",Vector3(6,0,-15),Color(0.35,0.4,0.2))


func _guide(guide_name: String,p: Vector3,shirt: Color) -> void:
    var node := Node3D.new()
    node.position = p+Vector3(0,GROUND_Y+0.92,0)
    add_child(node)
    _human(node,shirt,Color(0.2,0.2,0.22))
    _sign(node,Vector3(0,1.6,0),guide_name+"\n(petunjuk)",40)
    guides.append({"node":node,"name":guide_name})


func _face(node: Node3D,direction: Vector3,delta: float) -> void:
    if Vector2(direction.x,direction.z).length()>0.05:
        node.rotation.y = lerp_angle(node.rotation.y,atan2(-direction.x,-direction.z),minf(delta*8.0,1.0))


func _dasar_move_villagers(delta: float) -> void:
    for v in villagers:
        var node: Node3D = v.node
        # Berhenti dan menoleh kalau pemain dekat.
        if on_island and _distance(node.position,player.position)<2.2:
            _face(node,player.position-node.position,delta)
            _swing(v.limbs,0.0)
            continue
        var target: Vector3 = v.b if v.forward else v.a
        var to := Vector3(target.x-node.position.x,0,target.z-node.position.z)
        if to.length()<0.2:
            v.forward = not v.forward
            continue
        node.position += to.normalized()*minf(1.8*delta,to.length())
        _face(node,to,delta)
        v.time += delta*6.0
        _swing(v.limbs,sin(v.time)*0.45)
    for g in guides:
        if on_island and _distance(g.node.position,player.position)<8.0:
            _face(g.node,player.position-g.node.position,delta)


func _near_guide() -> int:
    if on_island:
        for i in range(guides.size()):
            if _distance(player.global_position,guides[i].node.position)<3.0:
                return i
    return -1


func _dasar_talk() -> void:
    var i := _near_guide()
    if i<0:
        return
    var hints := [
        "Telur Common: di ujung kiri dermaga besar, dekat peti-peti kayu.",
        "Telur Uncommon: cari di belakang lumbung merah pertanian.",
        "Telur Rare: ada di ujung timur pasar.",
        "Telur Epic: di padang monster. Ikuti jalan barat, tekan SERANG!",
        "Telur Legendaris: di puncak gunung. Ikuti jalan tanah melingkar."
    ]
    var next := eggs_found.find(false)
    var text: String = "Hebat! Semua telur sudah kamu temukan." if next<0 else hints[next]
    _status(guides[i].name+": "+text)


func _dasar_monsters() -> void:
    for p in [Vector3(-85,0,-22),Vector3(-100,0,-30),Vector3(-88,0,-48),Vector3(-104,0,-48),Vector3(-96,0,-60),Vector3(-80,0,-38)]:
        var node := Node3D.new()
        node.position = p+Vector3(0,GROUND_Y,0)
        add_child(node)
        _sphere(node,Vector3(0,0.45,0),0.55,Color(0.45,0.8,0.3))
        for x in [-0.2,0.2]:
            _sphere(node,Vector3(x,0.62,-0.47),0.12,Color.WHITE)
            _sphere(node,Vector3(x,0.62,-0.57),0.05,Color.BLACK)
        monsters.append({"node":node,"home":node.position,"wait":0.0,"time":p.x})


func _dasar_move_monsters(delta: float) -> void:
    hurt_wait = maxf(0.0,hurt_wait-delta)
    for m in monsters:
        var node: Node3D = m.node
        if m.wait>0.0:
            m.wait -= delta
            if m.wait<=0.0:
                node.position = m.home
                node.visible = true
            continue
        m.time += delta
        var home: Vector3 = m.home
        var target := home+Vector3(sin(m.time*0.7)*4.0,0,cos(m.time*0.5)*4.0)
        var chasing := _distance(player.position,node.position)<9.0 and _distance(player.position,home)<18.0
        if chasing:
            target = player.position
        var to := Vector3(target.x-node.position.x,0,target.z-node.position.z)
        if to.length()>0.7:
            node.position += to.normalized()*(2.6 if chasing else 1.2)*delta
        _face(node,to,delta)
        node.scale.y = 1.0+sin(m.time*6.0)*0.1
        if hurt_wait<=0.0 and _distance(player.position,node.position)<1.1 and absf(player.position.y-node.position.y)<1.6:
            hurt_wait = 1.2
            hp -= 10
            _status("Aduh! Diserang monster.")
            if hp<=0:
                hp = 100
                player.position = PLAYER_SPAWN
                player.velocity = Vector3.ZERO
                _status("Kamu pingsan dan dibawa kembali ke dermaga.")


func _defeat_near(radius: float) -> int:
    var count := 0
    for m in monsters:
        if m.wait<=0.0 and _distance(player.global_position,m.node.position)<radius:
            m.wait = 25.0
            m.node.visible = false
            count += 1
    if count>0:
        _add_exp(10*count)
    return count


func _dasar_attack() -> void:
    if not on_island or bag_open or profile_open:
        return
    var tween := create_tween()
    tween.tween_property(right_arm,"rotation:x",2.2,0.1)
    tween.tween_property(right_arm,"rotation:x",0.0,0.15)
    if _defeat_near(2.8)>0:
        _status("Monster dikalahkan! +EXP")


# =========================================================
# PETI DAN TELUR
# =========================================================

func _dasar_chests() -> void:
    var spots := [
        Vector3(-16,0.7,177),
        Vector3(86,GROUND_Y,11),
        Vector3(73,GROUND_Y,62),
        Vector3(-96,GROUND_Y,-42),
        Vector3(0,GROUND_Y+MOUNTAIN_HEIGHT,MOUNTAIN_CENTER.z)
    ]
    for i in range(spots.size()):
        var c := Node3D.new()
        c.position = spots[i]
        add_child(c)
        _box(c,Vector3(0,0.4,0),Vector3(1.8,0.8,1.2),Color(0.35,0.17,0.06))
        _box(c,Vector3(0,0.9,0),Vector3(1.9,0.25,1.3),EGG_COLORS[i])
        _box(c,Vector3(0,0.6,0.65),Vector3(0.25,0.35,0.1),Color(0.95,0.72,0.12))
        chests.append(c)


func _near_chest() -> int:
    if on_island:
        for i in range(chests.size()):
            if not eggs_found[i] and player.global_position.distance_to(chests[i].global_position)<3.2:
                return i
    return -1


func _dasar_open_chest() -> void:
    var i := _near_chest()
    if i<0:
        return
    eggs_found[i] = true
    egg_count = eggs_found.count(true)
    chests[i].scale.y = 0.75
    _add_exp(EGG_EXP[i])
    _update_bag()
    _update_inventory()
    _update_power_buttons()
    _status("Telur %s! Kekuatan %s terbuka." % [EGG_NAMES[i],EGG_POWERS[i]])


func _dasar_use_power(i: int) -> void:
    if not on_island or bag_open or profile_open or not eggs_found[i]:
        return
    match i:
        0:
            speed_time = 10.0
            _status("Angin: lari lebih cepat 10 detik!")
        1:
            leap_time = 10.0
            _status("Daun: lompatan tinggi 10 detik!")
        2:
            hp = 100
            _status("Air: nyawa pulih penuh!")
        3:
            _status("Api: %d monster terbakar!" % _defeat_near(8.0))
        4:
            speed_time = 10.0
            leap_time = 10.0
            _status("Petir: %d monster tersambar, kamu jadi cepat!" % _defeat_near(20.0))


# =========================================================
# GERAK DAN KAMERA
# =========================================================

func _dasar_move_player(delta: float) -> void:
    var direction := Vector3(joystick.x,0,joystick.y).rotated(Vector3.UP,camera_yaw)
    speed_time = maxf(0.0,speed_time-delta)
    leap_time = maxf(0.0,leap_time-delta)
    var speed := 9.0 if running else 5.0
    if speed_time>0.0:
        speed *= 1.6
    player.velocity.x = direction.x*speed
    player.velocity.z = direction.z*speed
    jump_buffer = maxf(0.0,jump_buffer-delta)

    if player.is_on_floor():
        if jump_buffer>0.0:
            player.velocity.y = JUMP_POWER*(1.6 if leap_time>0.0 else 1.0)
            jump_buffer = 0.0
        else:
            player.velocity.y = -0.1
    else:
        player.velocity.y -= GRAVITY*delta

    jump_requested = false

    if direction.length()>0.1:
        player.rotation.y = lerp_angle(player.rotation.y,atan2(-direction.x,-direction.z),minf(delta*10.0,1.0))
        walk_time += delta*speed
        var swing := sin(walk_time*2.0)*0.65
        left_arm.rotation.x = swing
        right_arm.rotation.x = -swing
        left_leg.rotation.x = -swing
        right_leg.rotation.x = swing
    else:
        for limb in [left_arm,right_arm,left_leg,right_leg]:
            limb.rotation.x = lerpf(limb.rotation.x,0.0,minf(delta*8.0,1.0))

    player.move_and_slide()

    if player.global_position.y< -3.0:
        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO


func _jump() -> void:
    if on_island and not bag_open and not profile_open:
        jump_requested = true
        jump_buffer = 0.18


func _set_run() -> void:
    running = true
    _update_mode_buttons()


func _set_walk() -> void:
    running = false
    _update_mode_buttons()


func _update_mode_buttons() -> void:
    if run_button==null or walk_button==null:
        return
    if running:
        run_button.modulate = Color(0.6,1.0,0.7)
        walk_button.modulate = Color.WHITE
    else:
        run_button.modulate = Color.WHITE
        walk_button.modulate = Color(0.6,1.0,0.7)


func _move_ship(delta: float) -> void:
    var throttle := -joystick.y
    if throttle>0.05:
        ship_speed = move_toward(ship_speed,throttle*12.0,5.0*delta)
    elif throttle< -0.05:
        ship_speed = move_toward(ship_speed,throttle*4.0,7.0*delta)
    else:
        ship_speed = move_toward(ship_speed,0.0,3.0*delta)

    if absf(ship_speed)>0.2:
        ship.rotate_y(-joystick.x*1.8*delta)

    ship.velocity = -ship.global_basis.z*ship_speed
    ship.velocity.y = 0.0
    ship.move_and_slide()

    if ship.get_slide_collision_count()>0:
        ship_speed = 0.0

    ship.position.y = -0.35+sin(Time.get_ticks_msec()*0.0018)*0.12
    ship.position.x = clampf(ship.position.x,-430.0,430.0)
    ship.position.z = clampf(ship.position.z,-430.0,430.0)
    speed_label.text = "Kecepatan: %d" % int(absf(ship_speed)*10.0)


func _camera() -> void:
    camera = Camera3D.new()
    camera.position = SHIP_SPAWN+Vector3(0,5,13)
    camera.far = 1000.0
    add_child(camera)
    camera.current = true


func _camera_follow(delta: float) -> void:
    if camera==null:
        return
    var target: Node3D = ship
    var distance := 13.0

    if on_island:
        target = player
        zoom_distance = lerpf(zoom_distance,target_zoom,minf(delta*10.0,1.0))
        distance = zoom_distance

    var offset := Vector3(0,0,distance).rotated(Vector3.RIGHT,camera_pitch).rotated(Vector3.UP,camera_yaw)
    var focus := target.global_position+Vector3.UP
    var desired := camera.global_position.lerp(focus+offset,minf(delta*7.0,1.0))
    var query := PhysicsRayQueryParameters3D.create(focus,desired)
    query.exclude = [player.get_rid(),ship.get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)

    if not hit.is_empty():
        desired = hit.position+hit.normal*0.35
    if on_island and player.global_position.y<2.0:
        desired.y = maxf(desired.y,0.85)
    camera.global_position = desired

    if desired.distance_to(focus)>0.1:
        camera.look_at(focus,Vector3.UP)


# =========================================================
# INPUT
# =========================================================

func _dasar_input(event: InputEvent) -> void:
    if bag_open or profile_open:
        return
    var screen := get_viewport().get_visible_rect().size

    if event is InputEventScreenTouch:
        if event.pressed:
            if on_island:
                if run_button.visible and run_button.get_global_rect().has_point(event.position):
                    _set_run()
                    get_viewport().set_input_as_handled()
                    return
                if walk_button.visible and walk_button.get_global_rect().has_point(event.position):
                    _set_walk()
                    get_viewport().set_input_as_handled()
                    return
                if jump_button.visible and jump_button.get_global_rect().has_point(event.position):
                    _jump()
                    get_viewport().set_input_as_handled()
                    return

            if on_island:
                if attack_button.visible and attack_button.get_global_rect().has_point(event.position):
                    _attack()
                    get_viewport().set_input_as_handled()
                    return
                for i in range(power_buttons.size()):
                    if power_buttons[i].visible and power_buttons[i].get_global_rect().has_point(event.position):
                        _use_power(i)
                        get_viewport().set_input_as_handled()
                        return

            if _touch_button(event.position):
                return
            if event.position.x<screen.x*0.45:
                if joy_touch==-1:
                    joy_touch = event.index
                    joy_center = event.position
            else:
                camera_touches[event.index] = event.position
        else:
            if event.index==joy_touch:
                joy_touch = -1
                joystick = Vector2.ZERO
            camera_touches.erase(event.index)

    elif event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT and event.pressed and on_island:
            if run_button.get_global_rect().has_point(event.position):
                _set_run()
                get_viewport().set_input_as_handled()
            elif walk_button.get_global_rect().has_point(event.position):
                _set_walk()
                get_viewport().set_input_as_handled()
            elif jump_button.get_global_rect().has_point(event.position):
                _jump()
                get_viewport().set_input_as_handled()
            elif attack_button.get_global_rect().has_point(event.position):
                _attack()
            else:
                for i in range(power_buttons.size()):
                    if power_buttons[i].visible and power_buttons[i].get_global_rect().has_point(event.position):
                        _use_power(i)

    elif event is InputEventScreenDrag:
        if event.index==joy_touch:
            joystick = (event.position-joy_center).limit_length(75.0)/75.0
        elif camera_touches.has(event.index):
            if camera_touches.size()>=2 and on_island:
                var keys := camera_touches.keys()
                var old_distance: float = camera_touches[keys[0]].distance_to(camera_touches[keys[1]])
                camera_touches[event.index] = event.position
                var new_distance: float = camera_touches[keys[0]].distance_to(camera_touches[keys[1]])
                target_zoom = clampf(target_zoom-(new_distance-old_distance)*0.025,2.5,12.0)
            else:
                camera_touches[event.index] = event.position
                camera_yaw -= event.relative.x*0.005
                camera_pitch = clampf(camera_pitch-event.relative.y*0.004,-0.9,0.65)


# =========================================================
# UI
# =========================================================

func _ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)
    ui.draw.connect(_draw_joystick)

    status_label = Label.new()
    status_label.position = Vector2(20,18)
    status_label.size = Vector2(650,45)
    status_label.add_theme_font_size_override("font_size",23)
    ui.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(20,75)
    inventory_label.text = "Tas telur: 0"
    ui.add_child(inventory_label)

    speed_label = Label.new()
    speed_label.position = Vector2(20,110)
    speed_label.text = "Kecepatan: 0"
    ui.add_child(speed_label)

    board_button = _button("TURUN KAPAL",Vector2(180,65))
    board_button.pressed.connect(_toggle_player)
    chest_button = _button("BUKA PETI",Vector2(160,65))
    chest_button.pressed.connect(_open_chest)

    run_button = _round_button("»",Color(0.15,0.55,0.35,0.82),64)
    run_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    walk_button = _round_button("♟",Color(0.20,0.40,0.60,0.82),60)
    walk_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    jump_button = _round_button("↑",Color(0.12,0.40,0.65,0.85),78)
    jump_button.mouse_filter = Control.MOUSE_FILTER_IGNORE

    run_button.visible = false
    walk_button.visible = false
    jump_button.visible = false

    hp_label = Label.new()
    hp_label.position = Vector2(20,110)
    ui.add_child(hp_label)
    speed_label.position = Vector2(20,140)

    talk_button = _button("BICARA",Vector2(160,65))
    talk_button.pressed.connect(_talk)
    attack_button = _round_button("⚔",Color(0.65,0.2,0.18,0.88),72)
    attack_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    attack_button.visible = false
    # Tombol kekuatan telur (muncul setelah telur didapat).
    for i in range(5):
        var power := _button(EGG_POWERS[i],Vector2(96,52))
        power.position = Vector2(20+i*104,175)
        power.add_theme_color_override("font_color",EGG_COLORS[i])
        power.mouse_filter = Control.MOUSE_FILTER_IGNORE
        power.visible = false
        power_buttons.append(power)

    bag_button = _button("TAS",Vector2(110,55))
    bag_button.pressed.connect(_toggle_bag)
    _create_profile()

    bag_panel = Panel.new()
    bag_panel.size = Vector2(520,340)
    ui.add_child(bag_panel)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.06,0.16,0.24,0.96)
    panel_style.set_corner_radius_all(20)
    panel_style.set_border_width_all(2)
    panel_style.border_color = Color(0.35,0.75,0.95)
    bag_panel.add_theme_stylebox_override("panel",panel_style)

    var heading := Label.new()
    heading.text = "TAS INVENTORY"
    heading.position = Vector2(25,20)
    heading.add_theme_font_size_override("font_size",30)
    bag_panel.add_child(heading)

    bag_content = Label.new()
    bag_content.position = Vector2(30,90)
    bag_content.size = Vector2(460,140)
    bag_panel.add_child(bag_content)

    var close_button := Button.new()
    close_button.text = "TUTUP TAS"
    close_button.position = Vector2(140,260)
    close_button.size = Vector2(240,55)
    close_button.pressed.connect(_toggle_bag)
    bag_panel.add_child(close_button)
    bag_panel.visible = false

    _update_inventory()
    _update_bag()
    _update_mode_buttons()
    last_screen = get_viewport().get_visible_rect().size
    _layout_ui()


func _dasar_button(label_text: String,button_size: Vector2) -> Button:
    var b := Button.new()
    b.text = label_text
    b.size = button_size
    b.add_theme_font_size_override("font_size",18)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.06,0.25,0.35,0.85)
    normal.border_color = Color(0.4,0.85,1.0)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(16)
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color(0.1,0.6,0.8,0.95)
    b.add_theme_stylebox_override("normal",normal)
    b.add_theme_stylebox_override("hover",normal)
    b.add_theme_stylebox_override("pressed",pressed)
    b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    ui.add_child(b)
    return b


func _dasar_round_button(symbol: String,color: Color,diameter: float) -> Button:
    var b := Button.new()
    b.text = symbol
    b.size = Vector2(diameter,diameter)
    b.add_theme_font_size_override("font_size",30)
    b.add_theme_color_override("font_color",Color.WHITE)
    var normal := StyleBoxFlat.new()
    normal.bg_color = color
    normal.border_color = Color(1,1,1,0.75)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(int(diameter/2.0))
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = color.lightened(0.2)
    pressed.border_color = Color.WHITE
    pressed.set_border_width_all(4)
    b.add_theme_stylebox_override("normal",normal)
    b.add_theme_stylebox_override("hover",normal)
    b.add_theme_stylebox_override("pressed",pressed)
    b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    ui.add_child(b)
    return b


func _dasar_layout_ui() -> void:
    var screen := get_viewport().get_visible_rect().size
    var w := screen.x
    var h := screen.y
    bag_button.position = Vector2(w-125,20)
    profile_button.position = Vector2(w-245,20)
    jump_button.position = Vector2(w-92,h-92)
    run_button.position = Vector2(w-172,h-88)
    walk_button.position = Vector2(w-170,h-160)
    board_button.position = Vector2(w-310,h-245)
    chest_button.position = Vector2(w-300,h-245)
    attack_button.position = Vector2(w-260,h-90)
    talk_button.position = Vector2(w-300,h-320)
    bag_panel.position = (screen-bag_panel.size)*0.5
    profile_panel.position = (screen-profile_panel.size)*0.5


func _draw_joystick() -> void:
    if bag_open or profile_open:
        return
    var center := Vector2(120,ui.size.y-120)
    if joy_touch!=-1:
        center = joy_center
    ui.draw_circle(center,75,Color(0.02,0.15,0.22,0.45))
    ui.draw_arc(center,75,0,TAU,48,Color(0.5,0.85,1.0),3)
    ui.draw_circle(center+joystick*75,30,Color(0.25,0.75,1.0,0.85))


func _dasar_touch_button(p: Vector2) -> bool:
    for b in [board_button,chest_button,run_button,walk_button,jump_button,bag_button,profile_button,talk_button,attack_button]:
        if b.visible and b.get_global_rect().has_point(p):
            return true
    return false


func _distance(a: Vector3,b: Vector3) -> float:
    return Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))


func _dasar_interactions() -> void:
    if board_button==null:
        return
    if on_island:
        board_button.text = "NAIK KAPAL"
        board_button.visible = _distance(player.global_position,ship.global_position)<7.0
    else:
        board_button.text = "TURUN KAPAL"
        board_button.visible = _distance(ship.global_position,DOCK_POINT)<9.0
    for b in [run_button,walk_button,jump_button,attack_button]:
        b.visible = on_island
    chest_button.visible = _near_chest()>=0
    talk_button.visible = _near_guide()>=0
    speed_label.visible = not on_island
    hp_label.visible = on_island
    hp_label.text = "Nyawa: %d" % hp
    _update_power_buttons()


func _toggle_player() -> void:
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    jump_requested = false
    jump_buffer = 0.0
    on_island = not on_island
    player.visible = on_island

    if on_island:
        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO
        target_zoom = 6.0
        zoom_distance = 6.0
        _status("Jelajahi seluruh pulau dan temukan area baru!")
    else:
        ship_speed = 0.0
        _status("Kamu kembali ke kapal.")


func _dasar_toggle_bag() -> void:
    if profile_open:
        return
    bag_open = not bag_open
    bag_panel.visible = bag_open
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    jump_requested = false
    jump_buffer = 0.0
    if bag_open:
        _update_bag()


func _update_inventory() -> void:
    if inventory_label!=null:
        inventory_label.text = "Tas telur: %d" % egg_count


func _status(message: String) -> void:
    if status_label!=null:
        status_label.text = message


# =========================================================
# PROFIL
# =========================================================

func _style(color: Color,radius: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(radius)
    return s


# Foto karakter: model 3D pemain dirender di layar kecil tersendiri.
func _portrait() -> TextureRect:
    var view := SubViewport.new()
    view.size = Vector2i(360,460)
    view.own_world_3d = true
    view.transparent_bg = true
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    profile_panel.add_child(view)
    var model := Node3D.new()
    model.rotation.y = PI-0.25
    view.add_child(model)
    _human(model,Color(0.18,0.42,0.85),Color(0.12,0.20,0.35))
    var cam := Camera3D.new()
    cam.position = Vector3(0,0.3,2.0)
    cam.fov = 45.0
    view.add_child(cam)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-30,20,0)
    view.add_child(light)
    var picture := TextureRect.new()
    picture.texture = view.get_texture()
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    return picture


func _create_profile() -> void:
    profile_button = _button("PROFIL",Vector2(110,55))
    profile_button.pressed.connect(_toggle_profile)
    profile_panel = Panel.new()
    profile_panel.size = Vector2(580,360)
    profile_panel.visible = false
    var style := _style(Color(0.05,0.10,0.18,0.98),24)
    style.border_color = Color(0.35,0.75,0.95)
    style.set_border_width_all(2)
    profile_panel.add_theme_stylebox_override("panel",style)
    ui.add_child(profile_panel)

    var card := Panel.new()
    card.position = Vector2(20,20)
    card.size = Vector2(190,320)
    card.add_theme_stylebox_override("panel",_style(Color(0.20,0.45,0.70),18))
    profile_panel.add_child(card)
    var picture := _portrait()
    picture.position = Vector2(5,30)
    picture.size = Vector2(180,260)
    card.add_child(picture)

    var heading := Label.new()
    heading.text = "PROFIL PETUALANG"
    heading.position = Vector2(230,20)
    heading.add_theme_font_size_override("font_size",24)
    profile_panel.add_child(heading)

    profile_name_input = LineEdit.new()
    profile_name_input.position = Vector2(230,65)
    profile_name_input.size = Vector2(330,45)
    profile_name_input.max_length = 20
    profile_name_input.placeholder_text = "Masukkan nama"
    profile_panel.add_child(profile_name_input)

    exp_bar = ProgressBar.new()
    exp_bar.position = Vector2(230,125)
    exp_bar.size = Vector2(330,22)
    exp_bar.show_percentage = false
    exp_bar.add_theme_stylebox_override("background",_style(Color(0.15,0.2,0.3),10))
    exp_bar.add_theme_stylebox_override("fill",_style(Color(0.3,0.85,0.6),10))
    profile_panel.add_child(exp_bar)

    profile_info = Label.new()
    profile_info.position = Vector2(230,155)
    profile_info.add_theme_font_size_override("font_size",18)
    profile_panel.add_child(profile_info)

    var data := [["SIMPAN NAMA",Vector2(230,285),_save_profile_name],["TUTUP",Vector2(400,285),_toggle_profile]]
    for d in data:
        var b := Button.new()
        b.text = d[0]
        b.position = d[1]
        b.size = Vector2(160,50)
        b.add_theme_stylebox_override("normal",_style(Color(0.1,0.4,0.6),14))
        b.add_theme_stylebox_override("hover",_style(Color(0.1,0.4,0.6),14))
        b.add_theme_stylebox_override("pressed",_style(Color(0.15,0.6,0.8),14))
        b.pressed.connect(d[2])
        profile_panel.add_child(b)


func _refresh_profile() -> void:
    if profile_info==null:
        return
    exp_bar.max_value = player_level*100
    exp_bar.value = player_exp
    var owned: Array[String] = []
    for i in range(5):
        if eggs_found[i]:
            owned.append(EGG_NAMES[i])
    profile_info.text = "Level %d   EXP %d / %d\nNyawa %d\nTelur %d / 5\n%s" % [player_level,player_exp,player_level*100,hp,egg_count,", ".join(owned)]


func _save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("profile","name",player_name)
    cfg.set_value("profile","level",player_level)
    cfg.set_value("profile","exp",player_exp)
    cfg.set_value("inventory","found",eggs_found)
    var err := cfg.save(SAVE_PATH)
    if err!=OK:
        push_warning("Gagal menyimpan progres: %s" % err)


func _dasar_load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH)!=OK:
        return
    player_name = str(cfg.get_value("profile","name","Petualang"))
    player_level = maxi(1,int(cfg.get_value("profile","level",1)))
    player_exp = maxi(0,int(cfg.get_value("profile","exp",0)))
    var found: Array = cfg.get_value("inventory","found",[])
    for i in range(mini(found.size(),5)):
        eggs_found[i] = bool(found[i])
        if eggs_found[i]:
            chests[i].scale.y = 0.75
    egg_count = eggs_found.count(true)


func _dasar_update_bag() -> void:
    if bag_content==null:
        return
    var lines: Array[String] = []
    for i in range(5):
        if eggs_found[i]:
            lines.append("%s - Kekuatan %s" % [EGG_NAMES[i],EGG_POWERS[i]])
    bag_content.text = "Tas masih kosong.\nTanya warga untuk petunjuk!" if lines.is_empty() else "\n".join(lines)


func _dasar_update_power_buttons() -> void:
    for i in range(power_buttons.size()):
        power_buttons[i].visible = on_island and eggs_found[i]


func _toggle_profile() -> void:
    if bag_open:
        return
    profile_open = not profile_open
    profile_panel.visible = profile_open
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    jump_buffer = 0.0

    if profile_open:
        profile_panel.position = (get_viewport().get_visible_rect().size-profile_panel.size)*0.5
        profile_name_input.text = player_name
        _refresh_profile()
    else:
        profile_name_input.release_focus()


func _save_profile_name() -> void:
    var entered_name := profile_name_input.text.strip_edges()
    if entered_name.is_empty():
        player_name = "Petualang"
    else:
        player_name = entered_name
    profile_name_input.text = player_name
    profile_name_input.release_focus()
    _save_progress()
    _refresh_profile()
    _status("Nama tersimpan: "+player_name)


func _add_exp(amount: int) -> void:
    player_exp += amount
    while player_exp>=player_level*100:
        player_exp -= player_level*100
        player_level += 1
    _save_progress()
    _refresh_profile()



# Nama, telur (0=Common 1=Uncommon), damage, jangkauan, warna, bentuk, jeda
const SKILLS = [
    ["Wind Slash",0,25,7.0,Color(0.7,1.0,0.9),"tebas",2.0],
    ["Quick Punch",0,20,3.0,Color(1.0,0.9,0.7),"pukul",0.8],
    ["Earth Spike",0,30,8.0,Color(0.6,0.4,0.2),"duri",3.0],
    ["Flame Shot",0,28,11.0,Color(1.0,0.4,0.05),"tembak",2.0],
    ["Water Bullet",0,24,12.0,Color(0.2,0.6,1.0),"tembak",1.5],
    ["Thunder Kick",1,45,4.0,Color(1.0,0.95,0.2),"tendang",3.0],
    ["Ice Spear",1,50,13.0,Color(0.6,0.95,1.0),"tombak",3.5],
    ["Fire Spin",1,40,5.0,Color(1.0,0.3,0.0),"putar",4.0],
    ["Wind Cutter",1,35,9.0,Color(0.4,1.0,0.6),"beruntun",3.5],
    ["Rock Smash",1,55,5.0,Color(0.5,0.45,0.4),"hantam",5.0]
]
const MONSTER_HP = 60

var equipped: Array[int] = []
var cooldown := {}
var cast_time := 0.0
var cast_kind := ""
var skill_button: Button
var skill_panel: Panel
var skill_grid: GridContainer
var hp_bar: ProgressBar


func _ready_lama() -> void:
    _dasar_ready()
    for b in power_buttons:
        b.queue_free()
    power_buttons.clear()
    for i in range(3):
        var b := _round_button("+",Color(0.1,0.15,0.3,0.92),76)
        b.add_theme_font_size_override("font_size",13)
        b.mouse_filter = Control.MOUSE_FILTER_IGNORE
        b.visible = false
        power_buttons.append(b)

    hp_bar = ProgressBar.new()
    hp_bar.position = Vector2(20,110)
    hp_bar.size = Vector2(240,24)
    hp_bar.show_percentage = false
    hp_bar.add_theme_stylebox_override("background",_style(Color(0.2,0.05,0.05),12))
    hp_bar.add_theme_stylebox_override("fill",_style(Color(0.9,0.2,0.25),12))
    ui.add_child(hp_bar)

    skill_button = _button("JURUS",Vector2(110,55))
    skill_button.pressed.connect(_toggle_skills)
    skill_panel = Panel.new()
    skill_panel.size = Vector2(520,380)
    skill_panel.add_theme_stylebox_override("panel",_style(Color(0.05,0.08,0.17,0.97),24))
    skill_panel.visible = false
    ui.add_child(skill_panel)
    skill_grid = GridContainer.new()
    skill_grid.columns = 2
    skill_grid.position = Vector2(20,20)
    skill_panel.add_child(skill_grid)
    var close := Button.new()
    close.text = "SELESAI"
    close.position = Vector2(180,320)
    close.size = Vector2(160,45)
    close.pressed.connect(_toggle_skills)
    skill_panel.add_child(close)

    _fences()
    _extras()
    _auto_equip()
    _layout_ui()


func _layout_ui_lama() -> void:
    _dasar_layout_ui()
    if skill_button == null:
        return
    var s := get_viewport().get_visible_rect().size
    skill_button.position = Vector2(s.x-365,20)
    skill_panel.position = (s-skill_panel.size)*0.5
    for i in range(power_buttons.size()):
        power_buttons[i].position = Vector2(s.x-90,s.y-180-i*84)


func _touch_button(p: Vector2) -> bool:
    if take_button.visible and take_button.get_global_rect().has_point(p):
        return true
    if skill_button.visible and skill_button.get_global_rect().has_point(p):
        return true
    return _dasar_touch_button(p)


func _input_lama(event: InputEvent) -> void:
    # Cegah satu sentuhan dihitung dua kali.
    if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
        return
    _dasar_input(event)


# ---------- Pagar dan jalan bukit ----------

func _fences() -> void:
    var path := _summit_path()
    for side in [-3.8,3.8]:
        var last := Vector3.ZERO
        var started := false
        for i in range(4 if side > 0 else 0,81,2):
            var out := (path[i]-Vector2(0,MOUNTAIN_CENTER.z)).normalized()
            var q: Vector2 = path[i]+out*side
            var p := Vector3(q.x,_ground_height(q.x,q.y)+0.6,q.y)
            _box(self,p,Vector3(0.3,1.3,0.3),Color(0.35,0.2,0.08))
            if started:
                var rail := _box(self,p,Vector3(0.15,0.2,last.distance_to(p)),Color(0.5,0.3,0.12))
                rail.look_at_from_position((last+p)*0.5,p,Vector3.UP)
            last = p
            started = true


func _off_path(pos: Vector3) -> bool:
    var p := Vector2(pos.x,pos.z)
    var r := p.distance_to(Vector2(0,MOUNTAIN_CENTER.z))
    if r >= MOUNTAIN_RADIUS or r <= SUMMIT_RADIUS:
        return false
    var path := _summit_path()
    for i in range(path.size()-1):
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1])) < 3.5:
            return false
    return true


func _move_player(delta: float) -> void:
    var before := player.global_position
    _dasar_move_player(delta)
    if _off_path(player.global_position) and not _off_path(before):
        player.global_position.x = before.x
        player.global_position.z = before.z
    _animasi_pemain()
    for k in cooldown.keys():
        cooldown[k] = maxf(0.0,cooldown[k]-delta)
    if cast_time > 0.0:
        cast_time -= delta
        var t := sin(clampf(cast_time/0.35,0.0,1.0)*PI)
        if cast_kind in ["tendang","hantam"]:
            right_leg.rotation.x = t*1.8
        else:
            right_arm.rotation.x = t*2.0
        if cast_kind in ["duri","putar","hantam"]:
            left_arm.rotation.x = t*2.0


# ---------- Peti dan telur ----------

func _chests() -> void:
    _dasar_chests()
    chests[0].position = Vector3(-33.5,GROUND_Y,128)
    chests[1].position = Vector3(0,GROUND_Y+MOUNTAIN_HEIGHT,MOUNTAIN_CENTER.z)
    for i in range(2,5):
        chests[i].position.y = -100.0 # untuk pulau berikutnya


func _load_progress() -> void:
    _dasar_load_progress()
    for i in range(2,5):
        eggs_found[i] = false
    egg_count = eggs_found.count(true)


func _open_chest() -> void:
    var i := _near_chest()
    if i < 0:
        return
    eggs_found[i] = true
    egg_count = eggs_found.count(true)
    chests[i].scale.y = 0.75
    _burst(chests[i].position+Vector3.UP,EGG_COLORS[i])
    _add_exp(EGG_EXP[i])
    _update_inventory()
    _update_bag()
    _auto_equip()
    _status("Telur %s! 5 jurus baru, atur di tombol JURUS." % EGG_NAMES[i])


# ---------- Menu 3 slot jurus ----------

func _auto_equip() -> void:
    for i in range(SKILLS.size()):
        if equipped.size() < 3 and eggs_found[SKILLS[i][1]] and not i in equipped:
            equipped.append(i)


func _toggle_skills() -> void:
    if profile_open or (bag_open and not skill_panel.visible):
        return
    bag_open = not bag_open
    skill_panel.visible = bag_open
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    _fill_skills()


func _fill_skills() -> void:
    for c in skill_grid.get_children():
        c.queue_free()
    for i in range(SKILLS.size()):
        var s: Array = SKILLS[i]
        var b := Button.new()
        b.custom_minimum_size = Vector2(236,52)
        var open: bool = eggs_found[s[1]]
        b.disabled = not open
        b.text = s[0] if open else "Terkunci (%s)" % EGG_NAMES[s[1]]
        if i in equipped:
            b.text = "[%d] %s" % [equipped.find(i)+1,s[0]]
        b.add_theme_color_override("font_color",s[4])
        b.add_theme_stylebox_override("normal",_style(Color(0.12,0.2,0.35),14))
        b.pressed.connect(_pick_skill.bind(i))
        skill_grid.add_child(b)


func _pick_skill(i: int) -> void:
    if i in equipped:
        equipped.erase(i)
    elif equipped.size() < 3:
        equipped.append(i)
    else:
        _status("Slot penuh. Ketuk jurus terpasang untuk melepas.")
    _fill_skills()


func _update_power_buttons_lama() -> void:
    for i in range(power_buttons.size()):
        var b := power_buttons[i]
        b.visible = on_island and i < equipped.size()
        if b.visible:
            var s: Array = SKILLS[equipped[i]]
            var wait: float = cooldown.get(equipped[i],0.0)
            b.text = "%.1f" % wait if wait > 0.0 else str(s[0]).replace(" ","\n")
            b.modulate = Color(0.5,0.5,0.5) if wait > 0.0 else Color.WHITE
            b.add_theme_color_override("font_color",s[4])


# ---------- Bar nyawa dan monster ----------

func _interactions_lama() -> void:
    _dasar_interactions()
    if hp_bar == null:
        return
    hp_bar.visible = on_island
    if on_island:
        board_button.visible = _distance(player.global_position,ship.global_position) < 10.0
    hp_bar.value = hp
    hp_label.position = Vector2(270,110)
    hp_label.text = "%d/100" % hp
    skill_button.visible = on_island
    var near := _near_item()
    take_button.visible = near >= 0
    take_button.position = Vector2(get_viewport().get_visible_rect().size.x-490,get_viewport().get_visible_rect().size.y-90)
    var q := player.position
    wizard_roof.visible = not (on_island and q.x > 35 and q.x < 57 and q.z > 96 and q.z < 114)
    for i in range(2):
        chests[i].visible = eggs_found[i] or player.global_position.distance_to(chests[i].global_position) < 7.0


func _monsters() -> void:
    _dasar_monsters()
    for m in monsters:
        m.hp = MONSTER_HP
        var bar := Label3D.new()
        bar.position.y = 1.5
        bar.pixel_size = 0.008
        bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        bar.modulate = Color(1.0,0.25,0.25)
        m.node.add_child(bar)
        m.bar = bar
        _hit(m,0)


func _hit(m: Dictionary,damage: int) -> void:
    if damage > 0 and "Tongkat Sihir" in owned:
        damage += 10
    if damage > 0 and "Pedang Besi" in owned:
        damage += 8
    m.hp = maxi(0,m.hp-damage)
    m.bar.text = "█".repeat(ceili(m.hp/6.0))
    if m.hp == 0:
        m.wait = 25.0
        m.node.visible = false
        _add_exp(10)


func _move_monsters(delta: float) -> void:
    var old := hp
    _dasar_move_monsters(delta)
    if hp < old and "Jubah Pelindung" in owned:
        hp += 5
    for m in monsters:
        if m.hp == 0 and m.wait <= 0.0:
            m.hp = MONSTER_HP
            _hit(m,0)


func _damage_near(center: Vector3,radius: float,damage: int) -> void:
    for m in monsters:
        if m.wait <= 0.0 and _distance(center,m.node.position) < radius:
            _hit(m,damage)


func _attack() -> void:
    if not on_island or bag_open or profile_open:
        return
    cast_kind = "pukul"
    cast_time = 0.35
    _damage_near(player.position,2.8,20)


# ---------- Jurus dan efek ----------

func _use_power(slot: int) -> void:
    if not on_island or bag_open or profile_open or slot >= equipped.size():
        return
    var id := equipped[slot]
    if cooldown.get(id,0.0) > 0.0:
        return
    var s: Array = SKILLS[id]
    cooldown[id] = s[6]
    cast_kind = s[5]
    cast_time = 0.35

    # Arahkan ke monster terdekat, kalau tidak ada ke depan.
    var forward := -player.global_basis.z
    var target := player.position+forward*minf(s[3],6.0)
    var best: float = s[3]
    for m in monsters:
        var d := _distance(player.position,m.node.position)
        if m.wait <= 0.0 and d < best:
            best = d
            target = m.node.position
    var look := target-player.position
    player.rotation.y = atan2(-look.x,-look.z)
    var start := player.position+Vector3.UP*0.3
    var end := target+Vector3.UP*0.5

    match cast_kind:
        "tembak":
            _shot(start,end,s,Vector3.ONE*0.5,0.0)
        "tombak":
            _shot(start,end,s,Vector3(0.2,0.2,2.0),0.0)
        "tebas":
            _shot(start,end,s,Vector3(2.4,0.12,0.5),0.0)
        "beruntun":
            for i in range(3):
                _shot(start,end+Vector3(i-1,0,0),s,Vector3(1.4,0.1,0.35),i*0.15)
        "duri":
            for i in range(5):
                var p := target+Vector3(randf_range(-1,1),-0.8,randf_range(-1,1))
                var spike := _fx(p,Vector3(0.35,1.8,0.35),s[4])
                var t := create_tween()
                t.tween_property(spike,"position:y",p.y+1.6,0.15)
                t.tween_interval(0.5)
                t.tween_callback(spike.queue_free)
            _damage_near(target,2.5,s[2])
        "putar":
            for i in range(14):
                var a := TAU*i/14.0
                _burst(player.position+Vector3(cos(a),0,sin(a))*2.8,s[4])
            _damage_near(player.position,s[3],s[2])
        _:
            var p := end if cast_kind != "hantam" else player.position+forward*2.0
            _burst(p,s[4])
            _damage_near(p,s[3] if cast_kind == "hantam" else 2.0,s[2])


func _fx(pos: Vector3,size: Vector3,color: Color) -> MeshInstance3D:
    var n := _box(self,pos,size,color)
    var m := _mat(color)
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    n.material_override = m
    return n


func _shot(from: Vector3,to: Vector3,s: Array,size: Vector3,delay: float) -> void:
    var n := _fx(from,size,s[4])
    if not from.is_equal_approx(to):
        n.look_at_from_position(from,to,Vector3.UP)
    var t := create_tween()
    t.tween_interval(delay)
    t.tween_property(n,"position",to,0.3)
    t.tween_callback(func():
        _burst(to,s[4])
        _damage_near(to,1.8,s[2])
        n.queue_free())


func _burst(pos: Vector3,color: Color) -> void:
    for i in range(10):
        var n := _fx(pos,Vector3.ONE*0.25,color)
        var dir := Vector3(randf_range(-1,1),randf_range(0,1.5),randf_range(-1,1))
        var t := create_tween().set_parallel(true)
        t.tween_property(n,"position",pos+dir*1.4,0.4)
        t.tween_property(n,"scale",Vector3.ONE*0.05,0.4)
        t.chain().tween_callback(n.queue_free)

# ---------- Barang, catatan, tas ----------

const ITEMS_SAVE = "user://barang.cfg"
# nama, posisi (x,z), warna, isi
const ITEMS = [
    ["Kertas Dermaga",Vector2(5,166),Color(0.95,0.9,0.7),"Desa ini dulu dibangun para penyihir pelaut. Rumah besar mereka ada di timur."],
    ["Kertas Pasar",Vector2(12,62),Color(0.95,0.9,0.7),"Pedagang berbisik: telur suka disembunyikan di balik bangunan."],
    ["Kertas Gunung",Vector2(-6,-15),Color(0.95,0.9,0.7),"Lereng terlalu curam. Hanya jalan berpagar yang aman menuju puncak."],
    ["Buku Penyihir",Vector2(50,99),Color(0.45,0.2,0.6),"Telur Legendaris disimpan jauh, sebelum pulau Raja Monster."],
    ["Tongkat Sihir",Vector2(53,105),Color(0.4,0.8,1.0),"Senjata: damage +10."],
    ["Jubah Pelindung",Vector2(50,110),Color(0.6,0.2,0.3),"Armor: luka dari monster berkurang 5."],
    ["Pedang Besi",Vector2(91,12),Color(0.75,0.78,0.85),"Senjata: damage +8."]
]
var owned: Array = []
var item_nodes: Array[Node3D] = []
var take_button: Button
var note_panel: Panel
var note_text: Label
var wizard_roof: Node3D

func _extras() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(ITEMS_SAVE) == OK:
        owned = cfg.get_value("tas","barang",[])
    for item in ITEMS:
        var n := Node3D.new()
        n.position = Vector3(item[1].x,GROUND_Y,item[1].y)
        add_child(n)
        _box(n,Vector3(0,0.35,0),Vector3(0.6,0.7,0.6),Color(0.4,0.3,0.2))
        _fx(n.position+Vector3(0,1.0,0),Vector3(0.45,0.08,0.6),item[2]).reparent(n)
        n.visible = not item[0] in owned
        item_nodes.append(n)
    _wizard_house()
    _details()

    take_button = _button("AMBIL / BACA",Vector2(180,65))
    take_button.pressed.connect(_take)
    take_button.visible = false
    note_panel = Panel.new()
    note_panel.size = Vector2(460,300)
    note_panel.add_theme_stylebox_override("panel",_style(Color(0.94,0.87,0.68),10))
    note_panel.visible = false
    ui.add_child(note_panel)
    note_text = Label.new()
    note_text.position = Vector2(30,30)
    note_text.size = Vector2(400,180)
    note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note_text.add_theme_color_override("font_color",Color(0.25,0.15,0.05))
    note_text.add_theme_font_size_override("font_size",22)
    note_panel.add_child(note_text)
    var close := _button("TUTUP",Vector2(160,50))
    close.reparent(note_panel)
    close.position = Vector2(150,230)
    close.pressed.connect(_close_note)

    bag_panel.size = Vector2(540,500)
    bag_content.size = Vector2(480,320)
    bag_content.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    for c in bag_panel.get_children():
        if c is Button:
            c.position = Vector2(150,430)
    _update_bag()

func _near_item() -> int:
    if on_island:
        for i in range(ITEMS.size()):
            if item_nodes[i].visible and _distance(player.position,item_nodes[i].position) < 2.2:
                return i
    return -1

func _take() -> void:
    var i := _near_item()
    if i < 0 or bag_open or profile_open:
        return
    owned.append(ITEMS[i][0])
    item_nodes[i].visible = false
    var cfg := ConfigFile.new()
    cfg.set_value("tas","barang",owned)
    cfg.save(ITEMS_SAVE)
    note_text.text = "%s\n\n%s\n\n(Disimpan di TAS)" % [ITEMS[i][0],ITEMS[i][3]]
    note_panel.position = (get_viewport().get_visible_rect().size-note_panel.size)*0.5
    note_panel.visible = true
    bag_open = true
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    _update_bag()

func _close_note() -> void:
    note_panel.visible = false
    bag_open = false

func _toggle_bag() -> void:
    if not skill_panel.visible and not note_panel.visible:
        _dasar_toggle_bag()

func _update_bag() -> void:
    if bag_content == null:
        return
    var text := "TELUR\n"
    for i in range(5):
        if eggs_found[i]:
            text += "- %s\n" % EGG_NAMES[i]
    text += "\nBARANG DAN CATATAN\n"
    for item in ITEMS:
        if item[0] in owned:
            text += "- %s: %s\n" % [item[0],item[3]]
    bag_content.add_theme_font_size_override("font_size",14)
    bag_content.text = text

func _talk() -> void:
    var i := _near_guide()
    if i >= 0:
        _ucap(i,"Carilah kertas dan barang\ndi sekitar pulau.")

# ---------- Rumah sihir dan detail ----------

func _cone(parent: Node3D,pos: Vector3,radius: float,height: float,color: Color) -> void:
    var n := _cylinder(parent,pos,radius,height,color)
    (n.mesh as CylinderMesh).top_radius = 0.0

func _house(p: Vector3,turn: float,wall: Color,roof: Color) -> void:
    var h := Node3D.new()
    h.position = p
    h.rotation.y = turn
    add_child(h)
    _solid(h,Vector3(0,1.9,0),Vector3(7,3.8,6),wall.darkened(0.3))
    _cone(h,Vector3(0,6.0,0),5.2,4.4,roof.lerp(Color(0.3,0.15,0.5),0.5))
    for x in [-3.5,0.0,3.5]:
        _box(h,Vector3(x,1.9,3.02),Vector3(0.25,3.8,0.12),Color(0.2,0.12,0.08))
    _box(h,Vector3(1.0,1.2,3.05),Vector3(1.3,2.4,0.1),Color(0.25,0.13,0.06))
    _fx(Vector3.ZERO,Vector3(1.1,1.1,0.1),Color(1.0,0.8,0.35)).reparent(h,false)
    h.get_child(h.get_child_count()-1).position = Vector3(-1.8,2.2,3.05)

func _wizard_house() -> void:
    var stone := Color(0.36,0.32,0.45)
    _solid(self,Vector3(56,3.1,105),Vector3(0.6,5,16),stone)
    for z in [97.0,113.0]:
        _solid(self,Vector3(46,3.1,z),Vector3(20,5,0.6),stone)
    for z in [99.75,110.25]:
        _solid(self,Vector3(36,3.1,z),Vector3(0.6,5,5.5),stone)
    _box(self,Vector3(36,5.1,105),Vector3(0.7,1.0,5),stone)
    _box(self,Vector3(18,0.66,105),Vector3(36,0.08,3),Color(0.5,0.45,0.55))
    _box(self,Vector3(46,0.65,105),Vector3(19,0.08,15),Color(0.25,0.12,0.2))
    for z in [98.0,112.0]:
        for x in [40.0,44.0]:
            _solid(self,Vector3(x,2.0,z),Vector3(3,2.8,0.8),Color(0.3,0.17,0.08))
            for k in range(3):
                _box(self,Vector3(x,1.2+k*0.8,105+(z-105)*0.93),Vector3(2.6,0.4,0.2),Color.from_hsv(randf(),0.6,0.7))
    _cylinder(self,Vector3(44,1.2,105),1.0,1.1,Color(0.08,0.08,0.1))
    _cylinder(self,Vector3(44,1.78,105),0.85,0.08,Color(0.3,1.0,0.4))
    wizard_roof = Node3D.new()
    add_child(wizard_roof)
    _cone(wizard_roof,Vector3(46,10.6,105),14.0,10.0,Color(0.24,0.12,0.42))
    _sign(self,Vector3(35,7,105),"RUMAH PENYIHIR",64)

func _details() -> void:
    for z in range(-10,141,18):
        for x in [-5.5,5.5]:
            _box(self,Vector3(x,1.8,z),Vector3(0.15,2.4,0.15),Color(0.15,0.12,0.1))
            _fx(Vector3(x,3.1,z),Vector3(0.4,0.45,0.4),Color(1.0,0.75,0.3))
    var rng := RandomNumberGenerator.new()
    rng.seed = 5
    for i in range(260):
        var p := Vector3(rng.randf_range(-120,120),GROUND_Y+0.15,rng.randf_range(-10,125))
        if absf(p.x) < 8.0 or (p.x > 30 and p.x < 60 and p.z > 92 and p.z < 118):
            continue
        var colors := [Color(0.9,0.4,0.6),Color(0.95,0.85,0.3),Color(0.5,0.5,0.55),Color(0.2,0.45,0.15)]
        _box(self,p,Vector3(0.3,0.3,0.3)*rng.randf_range(0.6,1.6),colors[i%4])

# ---------- Karakter manusia halus ----------

func _cap(parent: Node3D,pos: Vector3,radius: float,height: float,color: Color) -> void:
    var n := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    n.mesh = mesh
    n.position = pos
    n.material_override = _mat(color)
    parent.add_child(n)

func _kapsul(parent: Node3D,shirt: Color,pants: Color) -> Array[Node3D]:
    var skin := Color(0.86,0.64,0.44)
    _cap(parent,Vector3(0,0.08,0),0.24,0.74,shirt)
    _cap(parent,Vector3(0,0.46,0),0.08,0.22,skin)
    _sphere(parent,Vector3(0,0.67,0),0.23,skin)
    _sphere(parent,Vector3(0,0.75,0.05),0.22,Color(0.15,0.09,0.05))
    for x in [-0.08,0.08]:
        _sphere(parent,Vector3(x,0.69,-0.215),0.028,Color(0.08,0.06,0.05))
    _sphere(parent,Vector3(0,0.63,-0.23),0.035,skin.darkened(0.1))
    var limbs: Array[Node3D] = []
    for x in [-0.32,0.32]:
        var arm := Node3D.new()
        arm.position = Vector3(x,0.3,0)
        parent.add_child(arm)
        _cap(arm,Vector3(0,-0.2,0),0.085,0.46,shirt)
        _cap(arm,Vector3(0,-0.46,0),0.065,0.26,skin)
        limbs.append(arm)
    for x in [-0.13,0.13]:
        var leg := Node3D.new()
        leg.position = Vector3(x,-0.22,0)
        parent.add_child(leg)
        _cap(leg,Vector3(0,-0.26,0),0.115,0.62,pants)
        _cap(leg,Vector3(0,-0.54,-0.06),0.09,0.32,Color(0.15,0.1,0.08))
        leg.get_child(1).rotation.x = PI/2.0
        limbs.append(leg)
    return limbs

# ---------- Tombol modern ----------

func _modern(b: Button) -> Button:
    for state in ["normal","pressed"]:
        var st: StyleBoxFlat = b.get_theme_stylebox(state)
        st.shadow_color = Color(0,0,0,0.35)
        st.shadow_size = 6
        st.shadow_offset = Vector2(0,3)
        st.border_color = Color(1,0.85,0.5,0.8)
    return b

func _button(label_text: String,button_size: Vector2) -> Button:
    return _modern(_dasar_button(label_text,button_size))

func _round_button(symbol: String,color: Color,diameter: float) -> Button:
    return _modern(_dasar_round_button(symbol,color,diameter))


# ---------- Karakter KayKit (.glb) ----------

var anim_lib: AnimationLibrary

func _pustaka() -> AnimationLibrary:
    if anim_lib != null:
        return anim_lib
    anim_lib = AnimationLibrary.new()
    for file in ["res://Rig_Medium_General.glb","res://Rig_Medium_MovementBasic.glb"]:
        if not ResourceLoader.exists(file):
            continue
        var scene: Node = load(file).instantiate()
        var source: AnimationPlayer = scene.find_child("AnimationPlayer",true,false)
        for nama in source.get_animation_list():
            var a: Animation = source.get_animation(nama)
            if nama in ["Idle_A","Walking_A","Running_A","Jump_Idle"]:
                a.loop_mode = Animation.LOOP_LINEAR
            if not anim_lib.has_animation(nama):
                anim_lib.add_animation(nama,a)
        scene.free()
    return anim_lib

func _human(parent: Node3D,shirt: Color,pants: Color) -> Array[Node3D]:
    var file := "res://Rogue_Hooded.glb"
    var kaki := 0.82
    if shirt == Color(0.18,0.42,0.85):
        file = "res://Knight.glb"
        kaki = 0.8
    elif pants == Color(0.2,0.2,0.22):
        file = "res://Mage.glb"
        kaki = 0.92
    if not ResourceLoader.exists(file):
        return _kapsul(parent,shirt,pants)
    var model: Node3D = load(file).instantiate()
    model.position.y = -kaki
    model.rotation.y = PI
    model.scale = Vector3.ONE*0.68
    parent.add_child(model)
    var anim := AnimationPlayer.new()
    model.add_child(anim)
    anim.add_animation_library("",_pustaka())
    parent.set_meta("anim",anim)
    _mainkan(parent,"Idle_A")
    # Anggota tubuh kosong agar kode ayunan lama tetap jalan.
    var limbs: Array[Node3D] = []
    for i in range(4):
        var kosong := Node3D.new()
        parent.add_child(kosong)
        limbs.append(kosong)
    return limbs

func _mainkan(node: Node3D,nama: String) -> void:
    if not node.has_meta("anim"):
        return
    var anim: AnimationPlayer = node.get_meta("anim")
    if anim.has_animation(nama) and anim.assigned_animation != nama:
        anim.play(nama,0.15)

func _animasi_pemain() -> void:
    var model: Node3D = player.get_child(1)
    var nama := "Idle_A"
    if cast_time > 0.0:
        nama = "Throw" if cast_kind in ["tembak","tombak","tebas","beruntun"] else "Use_Item"
    elif not player.is_on_floor():
        nama = "Jump_Idle"
    elif joystick.length() > 0.1:
        nama = "Running_A" if running else "Walking_A"
    _mainkan(model,nama)

func _move_villagers(delta: float) -> void:
    var lama: Array[Vector3] = []
    for v in villagers:
        lama.append(v.node.position)
    _dasar_move_villagers(delta)
    for i in range(villagers.size()):
        var node: Node3D = villagers[i].node
        _mainkan(node,"Walking_A" if node.position.distance_to(lama[i]) > 0.001 else "Idle_A")

# ---------- Balon ucapan pemandu ----------

var ucapan_ke := {}

func _ucap(i: int,teks: String) -> void:
    var node: Node3D = guides[i].node
    var label: Label3D = node.get_node_or_null("Ucapan")
    var nama: Label3D = null
    for c in node.get_children():
        if c is Label3D and c != label:
            nama = c
    if label == null:
        label = Label3D.new()
        label.name = "Ucapan"
        label.position.y = 2.0
        label.font_size = 44
        label.pixel_size = 0.008
        label.outline_size = 14
        label.modulate = Color(1.0,0.95,0.75)
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.no_depth_test = true
        node.add_child(label)
    label.text = teks
    label.visible = true
    if nama:
        nama.visible = false
    # Tekan BICARA lagi: hitungan 7 detik mulai dari awal.
    var ke: int = ucapan_ke.get(i,0)+1
    ucapan_ke[i] = ke
    await get_tree().create_timer(7.0).timeout
    if ucapan_ke[i] == ke:
        label.visible = false
        if nama:
            nama.visible = true

# ---------- Tombol modern dan tata letak MOBA ----------

func _ready() -> void:
    _ready_lama()
    _gaya(attack_button,130,Color(1.0,0.35,0.3))
    _gaya(jump_button,92,Color(0.3,0.7,1.0))
    _gaya(run_button,74,Color(0.35,1.0,0.55))
    _gaya(walk_button,74,Color(0.9,0.85,0.5))
    for pasangan in [[attack_button,"pedang"],[jump_button,"lompat"],[run_button,"lari"],[walk_button,"jalan"]]:
        pasangan[0].text = ""
        pasangan[0].draw.connect(_ikon.bind(pasangan[0],pasangan[1]))
    for i in range(3):
        _gaya(power_buttons[i],92,Color(0.75,0.55,1.0))
        power_buttons[i].draw.connect(_jeda.bind(i))
    _hiasan()
    _layout_ui()

func _gaya(b: Button,d: float,cincin: Color) -> void:
    b.size = Vector2(d,d)
    b.pivot_offset = Vector2(d,d)*0.5
    for state in ["normal","hover","pressed"]:
        var st := _style(Color(0.04,0.06,0.12,0.62),int(d*0.5)-2)
        st.set_border_width_all(4)
        st.border_color = cincin
        st.shadow_color = Color(cincin,0.3)
        st.shadow_size = 7
        b.add_theme_stylebox_override(state,st)

func _ikon(b: Button,jenis: String) -> void:
    var u := b.size.x/100.0
    var garis := []
    match jenis:
        "pedang":
            garis = [[Vector2(34,66),Vector2(72,28)],[Vector2(28,52),Vector2(48,72)],[Vector2(26,74),Vector2(36,64)]]
        "lompat":
            garis = [[Vector2(28,48),Vector2(50,26)],[Vector2(50,26),Vector2(72,48)],[Vector2(50,28),Vector2(50,70)],[Vector2(32,78),Vector2(68,78)]]
        "lari":
            garis = [[Vector2(56,34),Vector2(46,56)],[Vector2(46,56),Vector2(66,64)],[Vector2(66,64),Vector2(64,80)],[Vector2(46,56),Vector2(36,70)],[Vector2(36,70),Vector2(22,70)],[Vector2(56,36),Vector2(74,48)],[Vector2(56,36),Vector2(36,36)]]
            b.draw_circle(Vector2(62,23)*u,8*u,Color.WHITE)
        "jalan":
            garis = [[Vector2(50,34),Vector2(50,56)],[Vector2(50,56),Vector2(62,78)],[Vector2(50,56),Vector2(40,78)],[Vector2(50,38),Vector2(64,52)],[Vector2(50,38),Vector2(38,52)]]
            b.draw_circle(Vector2(50,22)*u,8*u,Color.WHITE)
    for g in garis:
        b.draw_line(g[0]*u,g[1]*u,Color.WHITE,7*u,true)

func _jeda(i: int) -> void:
    if i >= equipped.size():
        return
    var sisa: float = cooldown.get(equipped[i],0.0)
    if sisa <= 0.0:
        return
    var b := power_buttons[i]
    var r := b.size.x*0.5
    var bagian := clampf(sisa/float(SKILLS[equipped[i]][6]),0.0,1.0)
    b.draw_arc(b.size*0.5,r*0.5,-PI/2.0,-PI/2.0+TAU*bagian,48,Color(0,0,0,0.72),r)
    b.draw_string(ThemeDB.fallback_font,Vector2(0,r+10),"%.1f" % sisa,HORIZONTAL_ALIGNMENT_CENTER,b.size.x,28)

func _update_power_buttons() -> void:
    _update_power_buttons_lama()
    for i in range(power_buttons.size()):
        var b := power_buttons[i]
        if i < equipped.size() and cooldown.get(equipped[i],0.0) > 0.0:
            b.text = ""
            b.modulate = Color.WHITE
        b.queue_redraw()

func _layout_ui() -> void:
    _layout_ui_lama()
    if skill_button == null:
        return
    var s := get_viewport().get_visible_rect().size
    var pusat := s-Vector2(95,95)
    attack_button.position = pusat-attack_button.size*0.5
    var lengkung := [Vector2(-150,0),Vector2(-106,-106),Vector2(0,-150)]
    for i in range(power_buttons.size()):
        power_buttons[i].position = pusat+lengkung[i]-power_buttons[i].size*0.5
    jump_button.position = s-Vector2(360,70)-jump_button.size*0.5
    run_button.position = s-Vector2(360,180)-run_button.size*0.5
    walk_button.position = s-Vector2(455,70)-walk_button.size*0.5
    board_button.position = s-Vector2(200,375)
    chest_button.position = s-Vector2(190,375)
    talk_button.position = s-Vector2(190,450)

func _interactions() -> void:
    _interactions_lama()
    if take_button != null:
        take_button.position = get_viewport().get_visible_rect().size-Vector2(200,525)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed and not bag_open and not profile_open:
        for b in [attack_button,jump_button,run_button,walk_button]+power_buttons:
            if b.visible and b.get_global_rect().has_point(event.position):
                b.scale = Vector2.ONE*0.86
                create_tween().tween_property(b,"scale",Vector2.ONE,0.18)
        # Jari kedua (saat joystick ditahan) tetap bisa menekan tombol biasa.
        if event.index > 0:
            for b in [talk_button,chest_button,take_button,board_button,skill_button,bag_button,profile_button]:
                if b.visible and b.get_global_rect().has_point(event.position):
                    b.pressed.emit()
                    get_viewport().set_input_as_handled()
                    return
    _input_lama(event)

# ---------- Hiasan zaman sihir (tanpa tabrakan) ----------

const JALUR = [[0,146,0,-20,5.5],[0,30,-70,30,4],[0,62,-70,62,4],[0,94,-70,94,4],[0,62,66,62,4.5],[0,30,86,30,4],[0,128,-24,128,3],[-70,30,-92,4,3.5],[-92,4,-92,-35,3.5],[0,105,36,105,2.5]]

func _bersih(p: Vector2) -> bool:
    if p.length() > 139.0 or p.distance_to(Vector2(0,MOUNTAIN_CENTER.z)) < MOUNTAIN_RADIUS+1.0 or p.y > 142.0:
        return false
    for r in [Rect2(14,47,56,31),Rect2(21,2,56,23),Rect2(35,96,22,18)]:
        if r.has_point(p):
            return false
    for j in JALUR:
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(j[0],j[1]),Vector2(j[2],j[3]))) < j[4]:
            return false
    return true

func _rumput() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in range(3):
        var arah := Vector3(cos(k*2.1),0,sin(k*2.1))
        for v in [arah*0.08,arah*0.26,arah*0.22+Vector3(0,0.5,0)]:
            st.add_vertex(v)
    var shader := Shader.new()
    shader.code = "shader_type spatial;\nrender_mode cull_disabled, unshaded;\nvoid vertex(){ VERTEX.x += sin(TIME*1.8+MODEL_MATRIX[3].x+NODE_POSITION_WORLD.z+float(INSTANCE_ID))*0.25*VERTEX.y; }\nvoid fragment(){ ALBEDO = COLOR.rgb; }"
    var bahan := ShaderMaterial.new()
    bahan.shader = shader
    var mesh := st.commit()
    mesh.surface_set_material(0,bahan)
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    var titik: Array[Vector3] = []
    while titik.size() < 9000:
        var p := Vector2(rng.randf_range(-139,139),rng.randf_range(-139,139))
        if _bersih(p):
            titik.append(Vector3(p.x,GROUND_Y,p.y))
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.mesh = mesh
    mm.instance_count = titik.size()
    for i in range(titik.size()):
        var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.7,1.4))
        mm.set_instance_transform(i,Transform3D(b,titik[i]))
        mm.set_instance_color(i,[Color(0.2,0.45,0.13),Color(0.38,0.66,0.2),Color(0.55,0.72,0.25)][i%3])
    var n := MultiMeshInstance3D.new()
    n.multimesh = mm
    add_child(n)
    # Jamur dan batu kecil di ladang.
    for i in range(140):
        var p := titik[i*31]
        if i%2 == 0:
            _box(self,p+Vector3(0,0.15,0),Vector3(0.1,0.3,0.1),Color(0.9,0.85,0.7))
            _box(self,p+Vector3(0,0.34,0),Vector3(0.36,0.14,0.36),Color(0.75,0.18,0.15))
        else:
            _box(self,p+Vector3(0,0.1,0),Vector3(0.7,0.3,0.5),Color(0.48,0.48,0.52))

func _asap(pos: Vector3,warna: Color,naik: float) -> void:
    var a := CPUParticles3D.new()
    var m := BoxMesh.new()
    m.size = Vector3.ONE*0.22
    var bahan := _mat(Color.WHITE)
    bahan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    bahan.vertex_color_use_as_albedo = true
    m.material = bahan
    a.mesh = m
    a.color = warna
    a.amount = 10
    a.lifetime = 1.6
    a.direction = Vector3.UP
    a.spread = 15.0
    a.gravity = Vector3(0,naik,0)
    a.initial_velocity_min = 0.4
    a.initial_velocity_max = 0.9
    a.position = pos
    add_child(a)

func _tong(p: Vector3) -> void:
    _cylinder(self,p+Vector3(0,0.55,0),0.45,1.1,Color(0.45,0.26,0.1))
    _cylinder(self,p+Vector3(0,0.85,0),0.48,0.12,Color(0.2,0.2,0.22))
    _box(self,p+Vector3(0.95,0.35,0.2),Vector3(0.7,0.7,0.7),Color(0.62,0.42,0.2))

func _obor(p: Vector3) -> void:
    _box(self,p+Vector3(0,0.9,0),Vector3(0.18,1.8,0.18),Color(0.25,0.14,0.06))
    _asap(p+Vector3(0,1.9,0),Color(1.0,0.55,0.1),0.5)

func _hiasan() -> void:
    _rumput()
    var kayu := Color(0.4,0.23,0.1)
    var cahaya := Color(1.0,0.78,0.3)
    # Desa: tong, peti, lentera, cerobong berasap.
    for z in [30.0,62.0,94.0]:
        for x in [-20.0,-36.0,-52.0,-68.0]:
            _tong(Vector3(x+4.2,GROUND_Y,z-7.0))
            _fx(Vector3(x+2.6,3.2,z-5.7),Vector3(0.3,0.4,0.3),cahaya)
            _box(self,Vector3(x-2.0,5.4,z+9.0),Vector3(0.7,2.0,0.7),Color(0.35,0.3,0.3))
        _asap(Vector3(-22,6.6,z+9.0),Color(0.8,0.8,0.82),0.4)
        _asap(Vector3(-54,6.6,z+9.0),Color(0.8,0.8,0.82),0.4)
    # Pasar: panji kain dan botol ramuan.
    var n := 0
    for z in [51.5,72.5]:
        for x in [20.0,35.0,50.0,65.0]:
            var warna := Color.from_hsv(n*0.125,0.7,0.9)
            _box(self,Vector3(x+2.9,3.0,z),Vector3(0.08,1.5,0.9),warna)
            for k in range(3):
                _fx(Vector3(x-1.0+k,2.0,z),Vector3(0.22,0.42,0.22),Color.from_hsv(fmod(n*0.2+k*0.3,1.0),0.8,1.0))
            n += 1
    # Dermaga: obor, gulungan tali, jaring, perahu.
    for z in [146.0,158.0,170.0]:
        _obor(Vector3(-6.6,0.2,z))
        _obor(Vector3(6.6,0.2,z))
    for x in [-15.0,-7.0]:
        _cylinder(self,Vector3(x,0.82,174),0.6,0.22,Color(0.7,0.6,0.35))
    for i in range(7):
        _box(self,Vector3(-7.5+i*0.3,1.3,143),Vector3(0.04,1.4,0.04),Color(0.75,0.68,0.5))
        _box(self,Vector3(-6.6,0.7+i*0.22,143),Vector3(2.0,0.04,0.04),Color(0.75,0.68,0.5))
    _box(self,Vector3(-23,-0.1,186),Vector3(1.6,0.5,3.4),kayu)
    _box(self,Vector3(-23,0.2,186),Vector3(1.2,0.15,2.8),Color(0.6,0.4,0.2))
    # Pertanian: orang-orangan sawah, sumur, jerami, pagar.
    for x in [30.0,68.0]:
        _box(self,Vector3(x,1.8,12),Vector3(0.2,2.4,0.2),kayu)
        _box(self,Vector3(x,2.3,12),Vector3(1.8,0.18,0.18),kayu)
        _sphere(self,Vector3(x,3.2,12),0.35,Color(0.9,0.75,0.4))
        _cylinder(self,Vector3(x,3.55,12),0.55,0.12,Color(0.3,0.2,0.1))
    _cylinder(self,Vector3(16,1.1,18),1.1,1.0,Color(0.5,0.5,0.55))
    _cylinder(self,Vector3(16,1.62,18),0.85,0.05,Color(0.1,0.35,0.6))
    for x in [15.0,17.0]:
        _box(self,Vector3(x,2.3,18),Vector3(0.18,2.4,0.18),kayu)
    _box(self,Vector3(16,3.6,18),Vector3(2.8,0.2,1.6),Color(0.45,0.15,0.35))
    for p in [Vector3(78,1.1,8),Vector3(79.5,1.1,9),Vector3(78.6,2.0,8.4),Vector3(20,1.1,4)]:
        _box(self,p,Vector3(1.4,1.0,1.1),Color(0.88,0.72,0.28))
    for i in range(29):
        _box(self,Vector3(21.0+i*2.0,1.1,1.0),Vector3(0.2,1.1,0.2),kayu)
    _box(self,Vector3(49,1.45,1.0),Vector3(56,0.14,0.12),kayu)
    # Batu rune, kristal, dan pohon mati.
    for p in [Vector3(-10,0.6,-14),Vector3(10,0.6,-14),Vector3(-86,0.6,-10),Vector3(-99,0.6,-12),Vector3(-112,0.6,-40),Vector3(-76,0.6,-58)]:
        _box(self,p+Vector3(0,1.1,0),Vector3(0.9,2.2,0.5),Color(0.33,0.33,0.4))
        _fx(p+Vector3(0,1.4,0.27),Vector3(0.18,0.8,0.05),Color(0.3,0.95,1.0))
        for k in range(3):
            var c := _fx(p+Vector3(1.0+k*0.35,0.35,0.3*k),Vector3(0.22,0.8-k*0.18,0.22),Color(0.7,0.4,1.0))
            c.rotation.z = -0.25*k
    for p in [Vector3(-110,0.6,-22),Vector3(-104,0.6,-68),Vector3(-72,0.6,-24)]:
        _box(self,p+Vector3(0,1.5,0),Vector3(0.4,3.0,0.4),Color(0.22,0.17,0.14))
        for k in [-1,1]:
            var d := _box(self,p+Vector3(k*0.6,2.4,0),Vector3(1.4,0.18,0.18),Color(0.22,0.17,0.14))
            d.rotation.z = k*0.6
    # Rumah penyihir: asap kuali, lilin, bola kristal.
    _asap(Vector3(44,2.0,105),Color(0.4,1.0,0.5),0.3)
    _box(self,Vector3(52,1.2,105),Vector3(2.2,0.2,1.4),kayu)
    _sphere(self,Vector3(51,1.7,105),0.35,Color(0.6,0.85,1.0))
    for p in [Vector3(52.8,1.5,104.6),Vector3(52.8,1.5,105.5),Vector3(38,1.5,99),Vector3(38,1.5,111)]:
        _box(self,p,Vector3(0.14,0.45,0.14),Color(0.95,0.92,0.8))
        _fx(p+Vector3(0,0.33,0),Vector3(0.1,0.18,0.1),cahaya)
    # Api unggun di ladang.
    for p in [Vector3(-40,0.6,115),Vector3(30,0.6,88)]:
        for k in range(8):
            _box(self,p+Vector3(cos(k*0.8),0.12,sin(k*0.8))*Vector3(0.9,1,0.9),Vector3(0.4,0.25,0.4),Color(0.45,0.45,0.48))
        _asap(p+Vector3(0,0.3,0),Color(1.0,0.45,0.05),1.0)
