extends Node3D

# OCEAN EGG ADVENTURE 0.8.0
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


func _ready() -> void:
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
    _status("Selamat datang di Ocean Egg Adventure 0.8.0!")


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
func _house(p: Vector3,turn: float,wall: Color,roof: Color) -> void:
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
func _human(parent: Node3D,shirt: Color,pants: Color) -> Array[Node3D]:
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


func _move_villagers(delta: float) -> void:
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


func _talk() -> void:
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


func _monsters() -> void:
    for p in [Vector3(-85,0,-22),Vector3(-100,0,-30),Vector3(-88,0,-48),Vector3(-104,0,-48),Vector3(-96,0,-60),Vector3(-80,0,-38)]:
        var node := Node3D.new()
        node.position = p+Vector3(0,GROUND_Y,0)
        add_child(node)
        _sphere(node,Vector3(0,0.45,0),0.55,Color(0.45,0.8,0.3))
        for x in [-0.2,0.2]:
            _sphere(node,Vector3(x,0.62,-0.47),0.12,Color.WHITE)
            _sphere(node,Vector3(x,0.62,-0.57),0.05,Color.BLACK)
        monsters.append({"node":node,"home":node.position,"wait":0.0,"time":p.x})


func _move_monsters(delta: float) -> void:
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


func _attack() -> void:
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

func _chests() -> void:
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


func _open_chest() -> void:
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


func _use_power(i: int) -> void:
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

func _move_player(delta: float) -> void:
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

func _input(event: InputEvent) -> void:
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


func _button(label_text: String,button_size: Vector2) -> Button:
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


func _round_button(symbol: String,color: Color,diameter: float) -> Button:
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


func _layout_ui() -> void:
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


func _touch_button(p: Vector2) -> bool:
    for b in [board_button,chest_button,run_button,walk_button,jump_button,bag_button,profile_button,talk_button,attack_button]:
        if b.visible and b.get_global_rect().has_point(p):
            return true
    return false


func _distance(a: Vector3,b: Vector3) -> float:
    return Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))


func _interactions() -> void:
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


func _toggle_bag() -> void:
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


func _load_progress() -> void:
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


func _update_bag() -> void:
    if bag_content==null:
        return
    var lines: Array[String] = []
    for i in range(5):
        if eggs_found[i]:
            lines.append("%s - Kekuatan %s" % [EGG_NAMES[i],EGG_POWERS[i]])
    bag_content.text = "Tas masih kosong.\nTanya warga untuk petunjuk!" if lines.is_empty() else "\n".join(lines)


func _update_power_buttons() -> void:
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