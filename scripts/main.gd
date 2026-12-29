extends Node3D

# OCEAN EGG ADVENTURE 0.6.8
# Jalan dirapikan, akses bangunan diperbaiki,
# pintu arena dibuka, kapal dijauhkan dari kayu dermaga,
# dan peti pertama ditempatkan di dalam gua.

var ship: CharacterBody3D
var player: CharacterBody3D
var camera: Camera3D
var chest: Node3D
var summit_chest: Node3D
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
var bag_content: Label
var profile_button: Button
var profile_panel: Panel
var profile_name_input: LineEdit
var profile_info: Label
var profile_open := false
var player_name := "Petualang"
var player_level := 1
var player_exp := 0
const SAVE_PATH = "user://ocean_egg_save.cfg"
var on_island := false
var chest_opened := false
var summit_chest_opened := false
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

const ISLAND_CENTER = Vector3(0,0,-25)
const ISLAND_RADIUS = 215.0
const MOUNTAIN_CENTER = Vector3(60,0,-65)
const MOUNTAIN_RADIUS = 65.0
const MOUNTAIN_HEIGHT = 46.0
const ROUTE_SEGMENTS = 96
const ROUTE_WIDTH = 12.0
const JUMP_POWER = 8.0
const GRAVITY = 20.0
const DOCK_Z = 191.0
const DOCK_POINT = Vector3(7,0,192)
const PLAYER_SPAWN = Vector3(0,1.8,182)
const SHIP_SPAWN = Vector3(9,-0.35,199)

var route_points: Array[Vector3] = []
var route_active := false
var route_progress := 0
var route_highest := 0
var route_checkpoint := 0


func _ready() -> void:
    _world()
    _island()
    _village()
    _lake()
    _farm()
    _forest_area()
    _town()
    _mountain()
    _dock()
    _fishing_village()
    _windmill_area()
    _arena_area()
    _road_network()
    _ship()
    _player()
    _chest()
    _camera()
    _load_progress()
    _ui()
    _status("Selamat datang di Ocean Egg Adventure 0.6.8!")


func _physics_process(delta: float) -> void:
    if bag_open or profile_open:
        return
    if on_island:
        _move_player(delta)
        _check_mountain_route()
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
    n.material_override = _mat(color)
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


func _ground(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
    _cylinder(parent,pos,radius,height,color)
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    var cs := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = radius
    shape.height = height
    cs.shape = shape
    body.add_child(cs)


# =========================================================
# DUNIA DAN PULAU
# =========================================================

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


func _island() -> void:
    var island := Node3D.new()
    island.name = "Pulau_Besar"
    add_child(island)
    _ground(island,ISLAND_CENTER,ISLAND_RADIUS,1.0,Color(0.76,0.66,0.39))
    _cylinder(island,ISLAND_CENTER+Vector3(0,0.54,0),ISLAND_RADIUS-10.0,0.08,Color(0.25,0.48,0.18))

    for i in range(160):
        var angle := TAU * float(i) / 160.0
        var distance := ISLAND_RADIUS - 30.0 - float(i % 5)*3.0
        var p := ISLAND_CENTER+Vector3(cos(angle)*distance,0.55,sin(angle)*distance)
        if _distance(p,MOUNTAIN_CENTER) < MOUNTAIN_RADIUS+10.0:
            continue
        if p.z > 150.0 and absf(p.x)<15.0:
            continue
        _tree(island,p,0.8+float(i%4)*0.12)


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


# =========================================================
# DESA
# =========================================================

func _village() -> void:
    var village := Node3D.new()
    village.name = "Desa_Nelayan"
    add_child(village)

    for z in [-12,-27,-42]:
        _house(village,Vector3(-42,0.6,z),false)
        _house(village,Vector3(-57,0.6,z),false)


func _approach_road(parent: Node3D, a: Vector3, b: Vector3, color: Color) -> void:
    var length := a.distance_to(b)
    if length<0.01:
        return
    var road := _box(parent,(a+b)*0.5,Vector3(10.0,0.07,length+0.25),color)
    road.rotation.y = atan2(b.x-a.x,b.z-a.z)


# Jalan dibuat sebagai satu pita dengan sambungan sudut yang menyatu.
func _road_path(parent: Node3D, points: Array[Vector3], width: float, color: Color) -> void:
    if points.size()<2:
        return

    var left_points: Array[Vector3] = []
    var right_points: Array[Vector3] = []
    var half_width := width*0.5

    for i in range(points.size()):
        var side := Vector3.ZERO

        if i==0:
            var d := points[1]-points[0]
            d.y = 0.0
            if d.length()<0.001:
                continue
            d = d.normalized()
            side = Vector3(-d.z,0,d.x)

        elif i==points.size()-1:
            var d := points[i]-points[i-1]
            d.y = 0.0
            if d.length()<0.001:
                continue
            d = d.normalized()
            side = Vector3(-d.z,0,d.x)

        else:
            var before := points[i]-points[i-1]
            var after := points[i+1]-points[i]
            before.y = 0.0
            after.y = 0.0

            if before.length()<0.001 or after.length()<0.001:
                continue

            before = before.normalized()
            after = after.normalized()

            var side_a := Vector3(-before.z,0,before.x)
            var side_b := Vector3(-after.z,0,after.x)
            var average := side_a+side_b

            if average.length()<0.001:
                side = side_a
            else:
                average = average.normalized()
                var denominator := absf(average.dot(side_b))
                var miter := half_width
                if denominator>0.25:
                    miter = minf(half_width/denominator,half_width*1.8)
                side = average*(miter/half_width)

        left_points.append(points[i]-side*half_width)
        right_points.append(points[i]+side*half_width)

    if left_points.size()<2:
        return

    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    for i in range(left_points.size()-1):
        st.set_color(color)
        st.add_vertex(left_points[i])
        st.set_color(color)
        st.add_vertex(left_points[i+1])
        st.set_color(color)
        st.add_vertex(right_points[i+1])

        st.set_color(color)
        st.add_vertex(left_points[i])
        st.set_color(color)
        st.add_vertex(right_points[i+1])
        st.set_color(color)
        st.add_vertex(right_points[i])

    st.generate_normals()
    var mesh := st.commit()

    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    var material := _mat(color)
    material.vertex_color_use_as_albedo = true
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    visual.material_override = material
    parent.add_child(visual)

    var body := StaticBody3D.new()
    body.name = "Collision_Jalan"
    parent.add_child(body)

    var collision := CollisionShape3D.new()
    collision.shape = mesh.create_trimesh_shape()
    body.add_child(collision)


func _house(parent: Node3D, p: Vector3, face_left: bool) -> void:
    var h := Node3D.new()
    h.name = "Rumah"
    h.position = p
    h.rotation.y = -PI/2.0 if face_left else PI/2.0
    parent.add_child(h)

    var wall := Color(0.79,0.69,0.49)
    var wood := Color(0.32,0.17,0.08)
    var roof := Color(0.43,0.18,0.10)
    var glass := Color(0.30,0.69,0.82)

    _solid(h,Vector3(0,0.3,0),Vector3(7,0.6,6),Color(0.43,0.42,0.39))
    _solid(h,Vector3(0,2.5,0),Vector3(6.6,3.8,5.6),wall)

    var a := _box(h,Vector3(-1.7,4.8,0),Vector3(4.2,0.3,7),roof)
    a.rotation.z = 0.6
    var b := _box(h,Vector3(1.7,4.8,0),Vector3(4.2,0.3,7),roof)
    b.rotation.z = -0.6

    for side in [-1,1]:
        for i in range(18):
            var x := -3.2+i*0.38
            var height := 1.85*(1.0-absf(x)/3.5)
            if height>0:
                _box(h,Vector3(x,4.4+height/2.0,side*2.82),Vector3(0.4,height,0.2),wall)

    _box(h,Vector3(0,1.9,2.86),Vector3(1.3,2.5,0.15),wood)

    for x in [-2.1,2.1]:
        _box(h,Vector3(x,2.5,2.86),Vector3(1.1,1.1,0.15),glass)
        _box(h,Vector3(x,2.5,2.96),Vector3(0.08,1.1,0.1),wood)
        _box(h,Vector3(x,2.5,2.96),Vector3(1.1,0.08,0.1),wood)

    _solid(h,Vector3(0,0.45,3.7),Vector3(6.6,0.3,1.8),Color(0.55,0.34,0.17))
    _box(h,Vector3(0,3.7,3.8),Vector3(7,0.2,2),roof)


# =========================================================
# DANAU
# =========================================================

func _lake() -> void:
    var area := Node3D.new()
    area.name = "Danau"
    add_child(area)
    var center := Vector3(-120,0.62,-80)
    _cylinder(area,center,20.0,0.12,Color(0.05,0.42,0.62))

    for i in range(24):
        var angle := TAU*float(i)/24.0
        var p := center+Vector3(cos(angle)*22.0,0.85,sin(angle)*22.0)
        _cylinder(area,p,1.2,0.8,Color(0.40,0.39,0.32))

    for i in range(14):
        var angle := TAU*float(i)/14.0
        var p := center+Vector3(cos(angle)*29.0,0.58,sin(angle)*29.0)
        _tree(area,p,0.85+float(i%3)*0.12)

    _solid(area,center+Vector3(0,0.85,27),Vector3(5,0.25,1.2),Color(0.42,0.23,0.10))
    for x in [-2.0,2.0]:
        _solid(area,center+Vector3(x,1.8,27),Vector3(0.2,2.0,0.2),Color(0.30,0.16,0.07))

    for i in range(8):
        var angle := TAU*float(i)/8.0
        var p := center+Vector3(cos(angle)*17.0,0.9,sin(angle)*17.0)
        _cylinder(area,p,0.7,0.45,Color(0.42,0.43,0.39))


# =========================================================
# PERTANIAN
# =========================================================

func _farm() -> void:
    var area := Node3D.new()
    area.name = "Pertanian"
    add_child(area)
    var center := Vector3(-125,0.63,55)
    _box(area,center,Vector3(44,0.08,34),Color(0.40,0.30,0.16))

    for x in range(-20,21,4):
        for z in range(-13,14,4):
            var p := center+Vector3(float(x),0.5,float(z))
            _box(area,p+Vector3(0,0.45,0),Vector3(0.45,0.9,0.45),Color(0.20,0.42,0.10))
            _box(area,p+Vector3(0,0.95,0),Vector3(0.9,0.25,0.9),Color(0.30,0.58,0.14))

    _solid(area,Vector3(-155,1.0,55),Vector3(9,0.8,8),Color(0.36,0.24,0.12))
    _solid(area,Vector3(-155,3.4,55),Vector3(8.5,4.0,7.5),Color(0.67,0.48,0.27))
    _box(area,Vector3(-155,5.7,55),Vector3(10,0.35,9),Color(0.38,0.16,0.09))

    for x in [-180,-174,-168,-162]:
        _solid(area,Vector3(x,1.1,75),Vector3(0.25,1.0,0.25),Color(0.30,0.17,0.08))
    for x in [-180,-174,-168]:
        _box(area,Vector3(x+3,1.1,75),Vector3(6,0.15,0.15),Color(0.42,0.25,0.12))

    _house(area,Vector3(-165,0.6,25),false)


# =========================================================
# HUTAN DAN AREA KEMAH
# =========================================================

func _forest_area() -> void:
    var area := Node3D.new()
    area.name = "Hutan_Pulau"
    add_child(area)
    var rng := RandomNumberGenerator.new()
    rng.seed = 9021

    for i in range(48):
        var x := rng.randf_range(115.0,175.0)
        var z := rng.randf_range(10.0,85.0)
        if Vector2(x-145.0,z-45.0).length()<13.0:
            continue
        _tree(area,Vector3(x,0.58,z),rng.randf_range(0.75,1.25))

    _box(area,Vector3(145,0.63,45),Vector3(18,0.08,16),Color(0.42,0.32,0.19))
    var tent := _box(area,Vector3(145,2.0,45),Vector3(6,3.0,6),Color(0.70,0.35,0.12))
    tent.rotation.z = 0.45
    _cylinder(area,Vector3(145,0.85,36),1.0,0.25,Color(0.22,0.17,0.10))

    var fire := OmniLight3D.new()
    fire.position = Vector3(145,2.0,36)
    fire.light_color = Color(1.0,0.40,0.10)
    fire.light_energy = 1.2
    fire.omni_range = 9.0
    area.add_child(fire)

    for i in range(6):
        var angle := TAU*float(i)/6.0
        var p := Vector3(145,0.85,45)+Vector3(cos(angle)*9.0,0,sin(angle)*9.0)
        _cylinder(area,p,0.8,0.6,Color(0.35,0.35,0.31))


# =========================================================
# KOTA DAN PASAR
# =========================================================

func _town() -> void:
    var area := Node3D.new()
    area.name = "Kota_Kecil"
    add_child(area)

    _box(area,Vector3(-80,0.63,-55),Vector3(42,0.08,34),Color(0.62,0.53,0.36))

    _house(area,Vector3(-101,0.6,-42),false)
    _house(area,Vector3(-101,0.6,-57),false)
    _house(area,Vector3(-101,0.6,-72),false)
    _house(area,Vector3(-82,0.6,-42),false)
    _house(area,Vector3(-82,0.6,-72),false)

    _shop(area,Vector3(-62,0.6,-62),"TOKO UMUM",Color(0.20,0.48,0.72))
    _shop(area,Vector3(-62,0.6,-82),"PASAR",Color(0.65,0.35,0.15))

    for z in [-42,-57,-72]:
        _solid(area,Vector3(-45,2.0,z),Vector3(0.25,3.0,0.25),Color(0.25,0.18,0.10))
        _box(area,Vector3(-45,3.5,z),Vector3(1.0,0.25,1.0),Color(0.95,0.75,0.35))

    _cylinder(area,Vector3(-80,0.9,-55),3.0,0.5,Color(0.42,0.42,0.39))
    _cylinder(area,Vector3(-80,1.25,-55),2.2,0.2,Color(0.08,0.48,0.70))
    _cylinder(area,Vector3(-80,2.0,-55),0.5,1.5,Color(0.75,0.75,0.70))


func _shop(parent: Node3D, p: Vector3, shop_name: String, shop_color: Color) -> void:
    var shop := Node3D.new()
    shop.name = shop_name
    shop.position = p
    parent.add_child(shop)
    var wall := Color(0.78,0.69,0.52)
    var wood := Color(0.30,0.17,0.08)

    _solid(shop,Vector3(0,0.35,0),Vector3(10,0.7,8),Color(0.42,0.40,0.35))
    _solid(shop,Vector3(0,2.75,0),Vector3(9.4,4.1,7.4),wall)

    var roof_left := _box(shop,Vector3(-2.5,5.0,0),Vector3(5.8,0.3,8.5),shop_color.darkened(0.2))
    roof_left.rotation.z = 0.35
    var roof_right := _box(shop,Vector3(2.5,5.0,0),Vector3(5.8,0.3,8.5),shop_color.darkened(0.2))
    roof_right.rotation.z = -0.35

    _box(shop,Vector3(0,1.8,3.76),Vector3(1.5,2.8,0.15),wood)
    for x in [-3.0,3.0]:
        _box(shop,Vector3(x,2.8,3.8),Vector3(1.6,1.5,0.15),Color(0.25,0.65,0.78))
        _box(shop,Vector3(x,2.8,3.9),Vector3(0.12,1.5,0.1),wood)
        _box(shop,Vector3(x,2.8,3.9),Vector3(1.6,0.12,0.1),wood)

    _solid(shop,Vector3(0,4.0,4.7),Vector3(10.5,0.25,2.2),shop_color)
    for x in [-4.5,4.5]:
        _solid(shop,Vector3(x,2.1,5.4),Vector3(0.25,3.0,0.25),wood)

    _box(shop,Vector3(0,5.8,3.9),Vector3(7.0,1.0,0.25),shop_color.darkened(0.15))
    var sign := Label3D.new()
    sign.text = shop_name
    sign.position = Vector3(0,5.8,4.08)
    sign.font_size = 48
    sign.pixel_size = 0.012
    sign.modulate = Color.WHITE
    shop.add_child(sign)


# =========================================================
# DESA NELAYAN
# =========================================================

func _fishing_village() -> void:
    var area := Node3D.new()
    area.name = "Desa_Nelayan_Timur"
    add_child(area)
    var wood := Color(0.38,0.20,0.09)

    _box(area,Vector3(-150,0.62,-130),Vector3(48,0.08,38),Color(0.66,0.53,0.34))
    _house(area,Vector3(-169,0.6,-119),false)
    _house(area,Vector3(-153,0.6,-119),false)
    _house(area,Vector3(-169,0.6,-142),false)
    _house(area,Vector3(-153,0.6,-142),false)
    _shop(area,Vector3(-130,0.6,-130),"PASAR IKAN",Color(0.15,0.48,0.62))
    _box(area,Vector3(-150,0.68,-130),Vector3(12,0.10,9),Color(0.53,0.43,0.28))

    for i in range(5):
        var x := -172.0+float(i)*3.0
        _box(area,Vector3(x,1.3,-151),Vector3(2.0,1.6,0.12),Color(0.24,0.38,0.35))

    for i in range(3):
        var boat := Node3D.new()
        boat.position = Vector3(-174.0+float(i)*8.0,0.75,-155.0)
        area.add_child(boat)
        _box(boat,Vector3.ZERO,Vector3(2.5,0.45,5.0),wood)
        _box(boat,Vector3(0,0.35,0),Vector3(1.8,0.12,3.8),Color(0.55,0.32,0.13))

    for p in [Vector3(-177,0.6,-130),Vector3(-123,0.6,-130),Vector3(-150,0.6,-111)]:
        _lamp_post(area,p)


# =========================================================
# KINCIR ANGIN DAN LADANG
# =========================================================

func _windmill_area() -> void:
    var area := Node3D.new()
    area.name = "Desa_Kincir_Angin"
    add_child(area)
    var wood := Color(0.42,0.24,0.12)

    _box(area,Vector3(-170,0.62,100),Vector3(42,0.08,35),Color(0.43,0.38,0.22))
    var mill := Node3D.new()
    mill.position = Vector3(-170,0.65,100)
    area.add_child(mill)
    _solid(mill,Vector3(0,5.0,0),Vector3(7,10,7),Color(0.72,0.65,0.48))
    _cylinder(mill,Vector3(0,10.0,0),4.0,0.5,Color(0.48,0.34,0.20))

    var hub := Node3D.new()
    hub.position = Vector3(0,8.0,4.0)
    mill.add_child(hub)
    _cylinder(hub,Vector3.ZERO,0.8,0.8,wood)

    for i in range(4):
        var blade := _box(hub,Vector3(0,3.0,0),Vector3(0.7,6.0,0.25),Color(0.82,0.75,0.58))
        blade.rotation.z = float(i)*PI/2.0

    _solid(area,Vector3(-187,1.0,100),Vector3(9,0.8,8),wood)
    _solid(area,Vector3(-187,3.3,100),Vector3(8.5,4.0,7.5),Color(0.67,0.49,0.29))
    _box(area,Vector3(-187,5.6,100),Vector3(10,0.3,9),Color(0.38,0.17,0.10))
    _house(area,Vector3(-155,0.6,113),false)
    _box(area,Vector3(-170,0.70,123),Vector3(25,0.10,8),Color(0.35,0.27,0.13))

    for x in range(-180,-159,3):
        for z in range(120,127,3):
            _box(area,Vector3(float(x),1.2,float(z)),Vector3(0.45,1.0,0.45),Color(0.22,0.45,0.12))


# =========================================================
# ARENA
# =========================================================

func _arena_area() -> void:
    var area := Node3D.new()
    area.name = "Arena_Pulau"
    add_child(area)
    var stone := Color(0.47,0.45,0.39)
    var floor_color := Color(0.60,0.52,0.38)

    _cylinder(area,Vector3(145,0.65,-45),23.0,0.25,floor_color)

    for i in range(20):
        if i==5:
            continue
        var angle := TAU*float(i)/20.0
        var x := 145.0+cos(angle)*21.0
        var z := -45.0+sin(angle)*21.0
        var wall := _solid(area,Vector3(x,2.0,z),Vector3(7.0,3.0,1.0),stone)
        wall.rotation.y = -angle

    # Gerbang arena terbuka di tengah, tidak tertutup tembok.
    _solid(area,Vector3(141.5,2.0,-24),Vector3(1.5,4.0,1.2),stone)
    _solid(area,Vector3(148.5,2.0,-24),Vector3(1.5,4.0,1.2),stone)
    _solid(area,Vector3(145,4.4,-24),Vector3(8.5,0.8,1.4),Color(0.34,0.22,0.12))

    _cylinder(area,Vector3(145,1.1,-45),4.0,0.8,Color(0.34,0.33,0.29))
    _cylinder(area,Vector3(145,2.0,-45),2.0,1.2,Color(0.52,0.50,0.42))

    for i in range(8):
        var angle := TAU*float(i)/8.0
        var p := Vector3(145,0.65,-45)+Vector3(cos(angle)*16.0,0,sin(angle)*16.0)
        _lamp_post(area,p)


# =========================================================
# JARINGAN JALAN PULAU
# =========================================================

func _road_network() -> void:
    var area := Node3D.new()
    area.name = "Jaringan_Jalan_Pulau"
    add_child(area)

    var dirt := Color(0.61,0.46,0.27)
    var main := Color(0.57,0.42,0.24)

    # Jalan utama dari dermaga ke pusat pulau.
    _road_path(area,[
        Vector3(0,0.68,181),
        Vector3(0,0.68,160),
        Vector3(0,0.68,135),
        Vector3(0,0.68,110),
        Vector3(0,0.68,85),
        Vector3(0,0.68,60),
        Vector3(-5,0.68,35),
        Vector3(-18,0.68,10),
        Vector3(-18,0.68,-20),
        Vector3(-18,0.68,-45),
        Vector3(-18,0.68,-75),
        Vector3(-18,0.68,-95)
    ],11.0,main)

    # DESA: jalan tidak lagi melewati badan rumah.
    _road_path(area,[
        Vector3(-18,0.69,-20),
        Vector3(-30,0.69,-20),
        Vector3(-30,0.69,-27),
        Vector3(-30,0.69,-42)
    ],7.0,dirt)

    # Jalur akses menuju teras rumah sisi pertama.
    for z in [-12,-27,-42]:
        _road_path(area,[
            Vector3(-30,0.70,z),
            Vector3(-35.5,0.70,z)
        ],5.0,dirt)

        _road_path(area,[
            Vector3(-30,0.70,z),
            Vector3(-50.5,0.70,z)
        ],5.0,dirt)

    # Jalan penghubung sisi kedua desa.
    _road_path(area,[
        Vector3(-50.5,0.70,-12),
        Vector3(-50.5,0.70,-42)
    ],5.0,dirt)

    # KOTA: jalan utama berada di luar halaman rumah.
    _road_path(area,[
        Vector3(-18,0.69,-45),
        Vector3(-35,0.69,-48),
        Vector3(-50,0.69,-55),
        Vector3(-68,0.69,-55),
        Vector3(-75,0.69,-55)
    ],8.0,dirt)

    # Jalur depan rumah-rumah kota.
    _road_path(area,[
        Vector3(-75,0.70,-42),
        Vector3(-75,0.70,-57),
        Vector3(-75,0.70,-72)
    ],6.0,dirt)

    _road_path(area,[
        Vector3(-75,0.70,-42),
        Vector3(-94.5,0.70,-42)
    ],5.0,dirt)

    _road_path(area,[
        Vector3(-75,0.70,-57),
        Vector3(-94.5,0.70,-57)
    ],5.0,dirt)

    _road_path(area,[
        Vector3(-75,0.70,-72),
        Vector3(-94.5,0.70,-72)
    ],5.0,dirt)

    # Akses toko dan pasar dari sisi depan bangunan.
    _road_path(area,[
        Vector3(-68,0.70,-55),
        Vector3(-62,0.70,-55),
        Vector3(-62,0.70,-56.5)
    ],6.0,dirt)

    _road_path(area,[
        Vector3(-62,0.70,-56.5),
        Vector3(-62,0.70,-76.5)
    ],5.0,dirt)

    # JALAN MENUJU DANAU DAN DESA NELAYAN.
    _road_path(area,[
        Vector3(-18,0.69,-75),
        Vector3(-45,0.69,-82),
        Vector3(-75,0.69,-90),
        Vector3(-100,0.69,-100),
        Vector3(-120,0.69,-115),
        Vector3(-140,0.69,-130),
        Vector3(-143,0.69,-130)
    ],9.0,dirt)

    # Jalan tengah desa nelayan.
    _road_path(area,[
        Vector3(-143,0.70,-130),
        Vector3(-143,0.70,-119),
        Vector3(-143,0.70,-142)
    ],6.0,dirt)

    # Cabang ke pintu rumah nelayan.
    _road_path(area,[
        Vector3(-143,0.71,-119),
        Vector3(-147.5,0.71,-119)
    ],4.5,dirt)

    _road_path(area,[
        Vector3(-143,0.71,-142),
        Vector3(-147.5,0.71,-142)
    ],4.5,dirt)

    _road_path(area,[
        Vector3(-143,0.71,-119),
        Vector3(-163.5,0.71,-119)
    ],4.5,dirt)

    _road_path(area,[
        Vector3(-143,0.71,-142),
        Vector3(-163.5,0.71,-142)
    ],4.5,dirt)

    # Akses pasar ikan dari sisi depan.
    _road_path(area,[
        Vector3(-143,0.71,-130),
        Vector3(-130,0.71,-130),
        Vector3(-130,0.71,-124.5)
    ],5.0,dirt)

    # JALAN MENUJU PERTANIAN.
    # Jalur utama memutari sisi utara lahan pertanian.
    _road_path(area,[
        Vector3(0,0.69,60),
        Vector3(-25,0.69,60),
        Vector3(-50,0.69,60),
        Vector3(-75,0.69,60),
        Vector3(-95,0.69,76),
        Vector3(-120,0.69,78),
        Vector3(-145,0.69,78)
    ],9.0,dirt)

    # Akses ke tepi lahan pertanian, tidak memotong bangunan.
    _road_path(area,[
        Vector3(-120,0.70,78),
        Vector3(-120,0.70,73)
    ],6.0,dirt)

    _road_path(area,[
        Vector3(-145,0.70,78),
        Vector3(-145,0.70,68)
    ],6.0,dirt)

    # JALAN MENUJU DESA KINCIR ANGIN.
    _road_path(area,[
        Vector3(-75,0.69,60),
        Vector3(-95,0.69,78),
        Vector3(-120,0.69,92),
        Vector3(-145,0.69,100),
        Vector3(-145,0.69,113)
    ],8.0,dirt)

    # Cabang menuju rumah di desa kincir angin.
    _road_path(area,[
        Vector3(-145,0.70,113),
        Vector3(-148.5,0.70,113)
    ],5.0,dirt)

    # Jalan sisi bangunan ladang kincir, tidak menembus bangunan.
    _road_path(area,[
        Vector3(-145,0.69,100),
        Vector3(-178,0.69,100)
    ],6.0,dirt)

    # JALAN MENUJU HUTAN DAN AREA KEMAH.
    _road_path(area,[
        Vector3(0,0.69,85),
        Vector3(30,0.69,85),
        Vector3(60,0.69,80),
        Vector3(90,0.69,70),
        Vector3(115,0.69,58),
        Vector3(130,0.69,45),
        Vector3(145,0.69,45)
    ],10.0,dirt)

    # JALAN MENUJU ARENA.
    _road_path(area,[
        Vector3(0,0.69,-20),
        Vector3(25,0.69,-30),
        Vector3(50,0.69,-38),
        Vector3(80,0.69,-40),
        Vector3(105,0.69,-42),
        Vector3(125,0.69,-45),
        Vector3(145,0.69,-45)
    ],9.0,dirt)

    # JALAN DARI DERMAGA KE TOKO DERMAGA.
    _road_path(area,[
        Vector3(0,0.70,160),
        Vector3(-10,0.70,160),
        Vector3(-22,0.70,155),
        Vector3(-22,0.70,160)
    ],7.0,dirt)

    # JALAN MENUJU KAKI GUNUNG DAN PINTU PENDAKIAN.
    var entrance := MOUNTAIN_CENTER+_mountain_point(
        MOUNTAIN_RADIUS-1.0,
        _trail_angle(MOUNTAIN_RADIUS-1.0)
    )

    _road_path(area,[
        Vector3(0,0.70,35),
        Vector3(20,0.70,35),
        Vector3(40,0.70,25),
        Vector3(60,0.70,12),
        Vector3(75,0.70,0),
        Vector3(entrance.x,entrance.y+0.12,entrance.z)
    ],11.0,dirt)


func _lamp_post(parent: Node3D,p: Vector3) -> void:
    _solid(parent,p+Vector3(0,1.5,0),Vector3(0.25,3.0,0.25),Color(0.25,0.17,0.09))
    _box(parent,p+Vector3(0,3.1,0),Vector3(1.0,0.35,1.0),Color(0.92,0.72,0.30))
    var light := OmniLight3D.new()
    light.position = p+Vector3(0,3.3,0)
    light.light_color = Color(1.0,0.75,0.42)
    light.light_energy = 0.65
    light.omni_range = 8.0
    parent.add_child(light)


# =========================================================
# GUNUNG
# =========================================================

func _trail_angle(radius: float) -> float:
    var t := (MOUNTAIN_RADIUS-radius)/(MOUNTAIN_RADIUS-3.0)
    return 0.5+t*TAU*1.9


func _trail_distance(radius: float, angle: float) -> float:
    var t := (MOUNTAIN_RADIUS-radius)/(MOUNTAIN_RADIUS-3.0)
    var best := 1000.0
    for turn in range(3):
        var center_angle := 0.5+t*TAU*1.9-TAU*turn
        var diff := absf(wrapf(angle-center_angle,-PI,PI))
        best = minf(best,diff*maxf(radius,3.0))
    return best


func _mountain_height(r: float, angle: float = 0.0) -> float:
    var t := clampf(1.0-r/MOUNTAIN_RADIUS,0.0,1.0)
    var base := 0.5+MOUNTAIN_HEIGHT*pow(t,1.3)
    base = lerpf(0.5+MOUNTAIN_HEIGHT,base,smoothstep(7.0,12.0,r))
    var noise := sin(angle*5.0+r*0.4)*0.8+cos(angle*9.0-r*0.3)*0.45+sin(angle*13.0+r*0.7)*0.2
    var trail := 1.0-smoothstep(ROUTE_WIDTH*0.35,ROUTE_WIDTH*0.65,_trail_distance(r,angle))
    var edge := smoothstep(0.0,5.0,MOUNTAIN_RADIUS-r)
    var summit_flat := smoothstep(0.0,7.0,r)
    return base+noise*edge*(1.0-trail*0.8)*summit_flat


func _mountain_point(r: float, angle: float) -> Vector3:
    return Vector3(sin(angle)*r,_mountain_height(r,angle),cos(angle)*r)


func _mountain_color(r: float, angle: float) -> Color:
    var dirt := Color(0.49,0.36,0.20)
    var grass := Color(0.25,0.43,0.17)
    var rock := Color(0.39,0.40,0.32)
    var trail := 1.0-smoothstep(ROUTE_WIDTH*0.40,ROUTE_WIDTH*0.65,_trail_distance(r,angle))
    var height_mix := smoothstep(20.0,38.0,_mountain_height(r,angle))
    return grass.lerp(rock,height_mix).lerp(dirt,trail)


func _mountain_vertex(st: SurfaceTool, r: float, angle: float) -> void:
    st.set_color(_mountain_color(r,angle))
    st.add_vertex(_mountain_point(r,angle))


func _cave_cut(p: Vector3) -> bool:
    return absf(p.x)<3.7 and p.z>48.0 and p.y<5.0


func _mountain_triangle(st: SurfaceTool, p0: Vector3,p1: Vector3,p2: Vector3,r0: float,a0: float,r1: float,a1: float,r2: float,a2: float) -> void:
    if _cave_cut(p0) and _cave_cut(p1) and _cave_cut(p2):
        return
    _mountain_vertex(st,r0,a0)
    _mountain_vertex(st,r1,a1)
    _mountain_vertex(st,r2,a2)


func _mountain() -> void:
    var mountain := Node3D.new()
    mountain.name = "Gunung_Hutan"
    mountain.position = MOUNTAIN_CENTER
    add_child(mountain)

    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings := 80
    var segments := 160

    for ring in range(rings):
        var r0 := MOUNTAIN_RADIUS*float(ring)/rings
        var r1 := MOUNTAIN_RADIUS*float(ring+1)/rings
        for i in range(segments):
            var a0 := -PI+TAU*float(i)/segments
            var a1 := -PI+TAU*float(i+1)/segments
            var p00 := _mountain_point(r0,a0)
            var p01 := _mountain_point(r0,a1)
            var p10 := _mountain_point(r1,a0)
            var p11 := _mountain_point(r1,a1)
            _mountain_triangle(st,p00,p11,p01,r0,a0,r1,a1,r0,a1)
            _mountain_triangle(st,p00,p10,p11,r0,a0,r1,a0,r1,a1)

    st.generate_normals()
    var mesh := st.commit()
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    visual.material_override = material
    mountain.add_child(visual)

    var body := StaticBody3D.new()
    body.name = "Collision_Gunung"
    mountain.add_child(body)
    var terrain_shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
    terrain_shape.backface_collision = true
    var cs := CollisionShape3D.new()
    cs.shape = terrain_shape
    body.add_child(cs)

    var rng := RandomNumberGenerator.new()
    rng.seed = 5056

    for i in range(230):
        var r := rng.randf_range(8.0,MOUNTAIN_RADIUS-2.0)
        var angle := rng.randf_range(-PI,PI)
        var p := _mountain_point(r,angle)
        if _trail_distance(r,angle)<ROUTE_WIDTH*0.5+2.0 or _cave_cut(p):
            continue
        if absf(p.x)<10.0 and p.z>25.0:
            continue
        _tree(mountain,p,rng.randf_range(0.55,0.9))

    for i in range(75):
        var r := rng.randf_range(8.0,MOUNTAIN_RADIUS-2.0)
        var angle := rng.randf_range(-PI,PI)
        var p := _mountain_point(r,angle)
        if _trail_distance(r,angle)<ROUTE_WIDTH*0.5+2.0 or _cave_cut(p):
            continue
        if absf(p.x)<10.0 and p.z>25.0:
            continue
        var size_value := rng.randf_range(0.3,0.9)
        var stone := MeshInstance3D.new()
        var stone_mesh := SphereMesh.new()
        stone_mesh.radius = size_value
        stone_mesh.height = size_value*1.2
        stone.mesh = stone_mesh
        stone.position = p+Vector3.UP*size_value*0.4
        stone.scale = Vector3(1.3,0.8,1.0)
        stone.material_override = _mat(Color(0.36,0.37,0.32))
        mountain.add_child(stone)

    var summit := _mountain_point(0.0,0.0)
    _box(mountain,summit+Vector3(0,2.0,0),Vector3(0.15,4.0,0.15),Color(0.85,0.85,0.85))
    _box(mountain,summit+Vector3(0.8,3.7,0),Vector3(1.5,0.8,0.12),Color(0.95,0.18,0.15))
    _cave(mountain)
    _create_mountain_route(mountain)
    _create_grass(mountain)


func _cave(parent: Node3D) -> void:
    var dark := Color(0.18,0.18,0.16)
    var stone := Color(0.35,0.35,0.30)
    _solid(parent,Vector3(0,0.55,47),Vector3(8,0.12,28),dark)

    for x in [-4.0,4.0]:
        _solid(parent,Vector3(x,2.8,47),Vector3(0.5,4.6,28),dark)

    _solid(parent,Vector3(0,5.1,47),Vector3(8.5,0.6,28),dark)
    _solid(parent,Vector3(0,2.8,33),Vector3(8,4.6,0.5),dark)

    for x in [-5.5,5.5]:
        _solid(parent,Vector3(x,3.5,61),Vector3(3,7,12),stone)
    _solid(parent,Vector3(0,6.2,61),Vector3(14,1.6,12),stone)

    for x in [-5.5,5.5]:
        _solid(parent,Vector3(x,2.8,59),Vector3(3,4.6,2),stone)
    _solid(parent,Vector3(0,5.5,59),Vector3(14,1.2,3),stone)

    for z in [36,44,52]:
        var light := OmniLight3D.new()
        light.position = Vector3(0,4.3,z)
        light.light_color = Color(1.0,0.65,0.28)
        light.light_energy = 0.8
        light.omni_range = 9.0
        parent.add_child(light)


func _create_mountain_route(parent: Node3D) -> void:
    route_points.clear()
    var dirt := Color(0.49,0.36,0.20)

    for i in range(ROUTE_SEGMENTS+1):
        var t := float(i)/ROUTE_SEGMENTS
        var radius := lerpf(MOUNTAIN_RADIUS-1.0,3.0,t)
        var angle := _trail_angle(radius)
        route_points.append(_mountain_point(radius,angle))

    route_points.append(_mountain_point(0.0,0.0))

    for i in range(route_points.size()-1):
        _route_piece(parent,route_points[i],route_points[i+1],dirt)

    var start := route_points[0]
    _box(parent,start+Vector3(5.0,1.5,0),Vector3(0.2,3,0.2),Color(0.30,0.17,0.08))
    _box(parent,start+Vector3(5.0,2.8,0),Vector3(2.2,0.9,0.2),Color(0.68,0.45,0.20))

    for index in [24,48,72,96]:
        var p := route_points[index]
        _cylinder(parent,p+Vector3.UP*0.25,0.35,0.15,Color(0.95,0.75,0.25))


func _route_piece(parent: Node3D,a: Vector3,b: Vector3,color: Color) -> void:
    var pivot := Node3D.new()
    pivot.position = (a+b)*0.5
    parent.add_child(pivot)
    var length := a.distance_to(b)
    if length<0.01:
        return
    pivot.look_at(pivot.global_position+(b-a),Vector3.UP)
    var body := StaticBody3D.new()
    pivot.add_child(body)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(ROUTE_WIDTH,0.12,length+0.35)
    cs.shape = shape
    cs.position.y = 0.03
    body.add_child(cs)


func _create_grass(parent: Node3D) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 6201
    var transforms: Array[Transform3D] = []

    for i in range(6500):
        var r := rng.randf_range(2.0,MOUNTAIN_RADIUS-0.6)
        var angle := rng.randf_range(-PI,PI)
        var p := _mountain_point(r,angle)
        var d := _trail_distance(r,angle)
        if _cave_cut(p) or (absf(p.x)<10.0 and p.z>25.0):
            continue
        var size_value := rng.randf_range(0.22,0.65)
        if d<ROUTE_WIDTH*0.5+0.5:
            continue
        elif d<ROUTE_WIDTH*0.5+3.0:
            size_value = rng.randf_range(0.35,0.85)
        var yaw := rng.randf_range(0.0,TAU)
        var basis := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size_value)
        transforms.append(Transform3D(basis,p+Vector3.UP*0.03))

    var grass_mesh := BoxMesh.new()
    grass_mesh.size = Vector3(0.12,1.0,0.12)
    grass_mesh.center_offset = Vector3(0,0.5,0)
    var grass_mat := _mat(Color(0.18,0.52,0.12))
    grass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = grass_mesh
    mm.instance_count = transforms.size()
    for i in range(transforms.size()):
        mm.set_instance_transform(i,transforms[i])

    var instance := MultiMeshInstance3D.new()
    instance.name = "Rumput_Jalur_dan_Lereng"
    instance.multimesh = mm
    instance.material_override = grass_mat
    parent.add_child(instance)


func _check_mountain_route() -> void:
    if not on_island or route_points.is_empty() or summit_chest_opened:
        return
    var local := player.global_position-MOUNTAIN_CENTER
    var radius := Vector2(local.x,local.z).length()

    if radius>MOUNTAIN_RADIUS+3.0:
        if route_active:
            route_active = false
            route_progress = 0
            route_highest = 0
            route_checkpoint = 0
        return

    if absf(local.x)<4.0 and local.z>48.0 and local.y<5.5:
        return

    var nearest := -1
    var nearest_distance := 9999.0
    var start_index := maxi(0,route_progress-8)
    var end_index := mini(route_points.size()-1,route_progress+10)

    for i in range(start_index,end_index+1):
        var p := route_points[i]
        var horizontal := Vector2(local.x-p.x,local.z-p.z).length()
        if horizontal<nearest_distance:
            nearest_distance = horizontal
            nearest = i

    if not route_active:
        if nearest==0 and nearest_distance<ROUTE_WIDTH*0.5+2.0:
            route_active = true
            route_progress = 0
            route_highest = 0
            route_checkpoint = 0
            _status("Ikuti jalur tanah menuju puncak gunung!")
        elif local.y>4.0:
            route_active = true
            _return_to_checkpoint()
        return

    if nearest_distance>ROUTE_WIDTH*0.5+2.5 and local.y>3.5:
        _return_to_checkpoint()
        return

    if nearest>=0 and nearest_distance<ROUTE_WIDTH*0.5:
        route_progress = nearest
        route_highest = maxi(route_highest,route_progress)
        var new_checkpoint := mini(int(route_highest/24)*24,96)
        if new_checkpoint>route_checkpoint:
            route_checkpoint = new_checkpoint
            if route_checkpoint<96:
                _status("Checkpoint pendakian %d / 4" % int(route_checkpoint/24))


func _return_to_checkpoint() -> void:
    if route_points.is_empty():
        return
    var index := clampi(route_checkpoint,0,route_points.size()-1)
    player.global_position = MOUNTAIN_CENTER+route_points[index]+Vector3.UP*1.2
    player.velocity = Vector3.ZERO
    route_progress = index
    _status("Ikuti jalur tanah! Kembali ke checkpoint.")


func _mountain_route_complete() -> bool:
    return route_highest>=96


# =========================================================
# DERMAGA
# =========================================================

func _dock() -> void:
    var wood := Color(0.52,0.30,0.14)
    var dark_wood := Color(0.30,0.16,0.07)

    _solid(self,Vector3(0,0.72,181),Vector3(5.0,0.24,10.0),wood)
    _solid(self,Vector3(0,0.82,193),Vector3(6.0,0.24,15.0),wood)

    for z in [187,192,197,202]:
        for x in [-2.5,2.5]:
            _solid(self,Vector3(x,-0.15,z),Vector3(0.45,1.7,0.45),dark_wood)

    for z in [188,193,198]:
        _box(self,Vector3(-3.0,1.25,z),Vector3(0.2,0.2,4.5),dark_wood)

    for x in [-2.5,2.5]:
        _solid(self,Vector3(x,2.0,193),Vector3(0.25,2.5,0.25),dark_wood)
        var lamp := OmniLight3D.new()
        lamp.position = Vector3(x,3.3,193)
        lamp.light_color = Color(1.0,0.75,0.38)
        lamp.light_energy = 0.8
        lamp.omni_range = 8.0
        add_child(lamp)

    _shop(self,Vector3(-22,0.6,155),"TOKO DERMAGA",Color(0.18,0.48,0.68))
    _box(self,Vector3(-11,0.64,160),Vector3(22,0.08,4),wood)


# =========================================================
# KAPAL
# =========================================================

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
# PEMAIN
# =========================================================

func _player() -> void:
    player = CharacterBody3D.new()
    player.position = PLAYER_SPAWN
    player.floor_max_angle = deg_to_rad(65.0)
    player.floor_snap_length = 0.4
    add_child(player)

    var cs := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.35
    shape.height = 1.6
    cs.shape = shape
    player.add_child(cs)

    var model := Node3D.new()
    player.add_child(model)
    var skin := Color(0.86,0.64,0.44)
    var shirt := Color(0.18,0.42,0.85)
    var pants := Color(0.12,0.20,0.35)

    _box(model,Vector3(0,0.05,0),Vector3(0.65,0.65,0.32),shirt)
    _box(model,Vector3(0,0.45,0),Vector3(0.18,0.18,0.18),skin)

    var head := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.25
    sphere.height = 0.5
    head.mesh = sphere
    head.position = Vector3(0,0.65,0)
    head.material_override = _mat(skin)
    model.add_child(head)
    _box(model,Vector3(0,0.86,0),Vector3(0.45,0.15,0.38),Color(0.15,0.09,0.05))

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.42,0.32,0)
    model.add_child(left_arm)
    right_arm = Node3D.new()
    right_arm.position = Vector3(0.42,0.32,0)
    model.add_child(right_arm)

    for arm in [left_arm,right_arm]:
        _box(arm,Vector3(0,-0.2,0),Vector3(0.2,0.4,0.22),shirt)
        _box(arm,Vector3(0,-0.48,0),Vector3(0.18,0.2,0.2),skin)

    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.17,-0.25,0)
    model.add_child(left_leg)
    right_leg = Node3D.new()
    right_leg.position = Vector3(0.17,-0.25,0)
    model.add_child(right_leg)

    for leg in [left_leg,right_leg]:
        _box(leg,Vector3(0,-0.23,0),Vector3(0.28,0.5,0.3),pants)
        _box(leg,Vector3(0,-0.52,-0.06),Vector3(0.3,0.14,0.42),Color(0.1,0.1,0.12))

    player.visible = false


func _move_player(delta: float) -> void:
    var direction := Vector3(joystick.x,0,joystick.y).rotated(Vector3.UP,camera_yaw)
    var speed := 9.0 if running else 5.0
    player.velocity.x = direction.x*speed
    player.velocity.z = direction.z*speed
    jump_buffer = maxf(0.0,jump_buffer-delta)

    if player.is_on_floor():
        if jump_buffer>0.0:
            player.velocity.y = JUMP_POWER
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
        if route_active:
            _return_to_checkpoint()
        else:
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


# =========================================================
# KAMERA
# =========================================================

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
# PETI
# =========================================================

func _chest() -> void:
    # Peti pertama berada di dalam gua dan dinaikkan agar tidak tertanam lantai.
    chest = _make_chest(
        MOUNTAIN_CENTER+Vector3(0,1.05,47),
        Color(0.58,0.32,0.08)
    )
    summit_chest = _make_chest(
        MOUNTAIN_CENTER+Vector3(1.8,_mountain_height(1.8,PI/2.0),0),
        Color(0.85,0.62,0.12)
    )


func _make_chest(position_value: Vector3,lid_color: Color) -> Node3D:
    var c := Node3D.new()
    c.position = position_value
    add_child(c)
    _box(c,Vector3(0,0.4,0),Vector3(1.8,0.8,1.2),Color(0.35,0.17,0.06))
    _box(c,Vector3(0,0.9,0),Vector3(1.9,0.25,1.3),lid_color)
    _box(c,Vector3(0,0.6,0.65),Vector3(0.25,0.35,0.1),Color(0.95,0.72,0.12))
    return c


func _open_chest() -> void:
    if not on_island:
        return

    if not chest_opened and _distance(player.global_position,chest.global_position)<3.0:
        chest_opened = true
        egg_count += 1
        chest.scale.y = 0.75
        _add_exp(50)
        _update_bag()
        _update_inventory()
        _status("Kamu mendapatkan Telur Common! +50 EXP")
        _save_progress()
        return

    if not summit_chest_opened and _distance(player.global_position,summit_chest.global_position)<3.5:
        if not _mountain_route_complete():
            _status("Selesaikan jalur pendakian dahulu!")
            return
        summit_chest_opened = true
        egg_count += 1
        summit_chest.scale.y = 0.75
        _add_exp(100)
        _update_bag()
        _update_inventory()
        _status("Peti puncak ditemukan! Telur Common +100 EXP")
        _save_progress()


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

    if chest_opened:
        chest.scale.y = 0.75
    if summit_chest_opened:
        summit_chest.scale.y = 0.75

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
    for b in [board_button,chest_button,run_button,walk_button,jump_button,bag_button,profile_button]:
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
        run_button.visible = true
        walk_button.visible = true
        jump_button.visible = true
        if _distance(player.global_position,MOUNTAIN_CENTER)<5.0 and player.position.y>30.0 and _mountain_route_complete():
            if not summit_chest_opened:
                status_label.text = "Kamu mencapai puncak! Buka peti!"
    else:
        board_button.text = "TURUN KAPAL"
        board_button.visible = _distance(ship.global_position,DOCK_POINT)<8.0
        run_button.visible = false
        walk_button.visible = false
        jump_button.visible = false

    var near_first_chest := not chest_opened and _distance(player.global_position,chest.global_position)<3.0
    var near_summit_chest := not summit_chest_opened and _distance(player.global_position,summit_chest.global_position)<3.5 and _mountain_route_complete()
    chest_button.visible = on_island and (near_first_chest or near_summit_chest)
    speed_label.visible = not on_island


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
        route_active = false
        route_progress = 0
        route_highest = 0
        route_checkpoint = 0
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


func _update_bag() -> void:
    if bag_content==null:
        return
    if egg_count==0:
        bag_content.text = "Tas masih kosong.\nCari peti telur di pulau!"
    else:
        bag_content.text = "TELUR COMMON\nJumlah: %d\nKekuatan: Angin" % egg_count


func _update_inventory() -> void:
    if inventory_label!=null:
        inventory_label.text = "Tas telur: %d" % egg_count


func _status(message: String) -> void:
    if status_label!=null:
        status_label.text = message


# =========================================================
# PROFIL DAN PENYIMPANAN
# =========================================================

func _create_profile() -> void:
    profile_button = _button("PROFIL",Vector2(110,55))
    profile_button.pressed.connect(_toggle_profile)
    profile_panel = Panel.new()
    profile_panel.size = Vector2(420,300)
    profile_panel.visible = false
    ui.add_child(profile_panel)

    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.06,0.16,0.24,0.97)
    style.border_color = Color(0.35,0.75,0.95)
    style.set_border_width_all(2)
    style.set_corner_radius_all(20)
    profile_panel.add_theme_stylebox_override("panel",style)

    var heading := Label.new()
    heading.text = "PROFIL PEMAIN"
    heading.position = Vector2(25,15)
    heading.add_theme_font_size_override("font_size",26)
    profile_panel.add_child(heading)

    profile_name_input = LineEdit.new()
    profile_name_input.position = Vector2(25,60)
    profile_name_input.size = Vector2(370,45)
    profile_name_input.max_length = 20
    profile_name_input.placeholder_text = "Masukkan nama"
    profile_panel.add_child(profile_name_input)

    profile_info = Label.new()
    profile_info.position = Vector2(25,120)
    profile_info.size = Vector2(370,70)
    profile_panel.add_child(profile_info)

    var save_button := Button.new()
    save_button.text = "SIMPAN NAMA"
    save_button.position = Vector2(25,220)
    save_button.size = Vector2(170,50)
    save_button.pressed.connect(_save_profile_name)
    profile_panel.add_child(save_button)

    var close_button := Button.new()
    close_button.text = "TUTUP"
    close_button.position = Vector2(225,220)
    close_button.size = Vector2(170,50)
    close_button.pressed.connect(_toggle_profile)
    profile_panel.add_child(close_button)
    profile_panel.position = (get_viewport().get_visible_rect().size-profile_panel.size)*0.5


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


func _refresh_profile() -> void:
    if profile_info!=null:
        profile_info.text = ("Level: %d\n"+"EXP: %d / %d\n"+"Telur Common: %d") % [player_level,player_exp,player_level*100,egg_count]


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


func _save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("profile","name",player_name)
    cfg.set_value("profile","level",player_level)
    cfg.set_value("profile","exp",player_exp)
    cfg.set_value("inventory","eggs",egg_count)
    cfg.set_value("inventory","chest_opened",chest_opened)
    cfg.set_value("inventory","summit_chest_opened",summit_chest_opened)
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
    egg_count = maxi(0,int(cfg.get_value("inventory","eggs",0)))
    chest_opened = bool(cfg.get_value("inventory","chest_opened",false))
    summit_chest_opened = bool(cfg.get_value("inventory","summit_chest_opened",false))