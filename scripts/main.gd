extends Node3D

# OCEAN EGG ADVENTURE 0.9.0
# Pulau pertama: zaman sihir, quest berurutan, 10 jurus, model 3D (.glb).
# Model 3D: KayKit Adventurers oleh Kay Lousberg (CC0). Simpan di res://models/

var ship: CharacterBody3D
var player: CharacterBody3D
var camera: Camera3D
var ui: Control
var status_label: Label
var quest_label: Label
var inventory_label: Label
var speed_label: Label
var hp_label: Label
var hp_bar: ProgressBar
var board_button: Button
var chest_button: Button
var talk_button: Button
var attack_button: Button
var skills_button: Button
var run_button: Button
var walk_button: Button
var jump_button: Button
var bag_button: Button
var profile_button: Button
var slot_buttons: Array[Button] = []
var bag_panel: Panel
var bag_list: VBoxContainer
var bag_tab := 0
var skill_panel: Panel
var skill_cards: Array[Button] = []
var slot_picks: Array[Button] = []
var picked_slot := 0
var paper_panel: Panel
var paper_title: Label
var paper_text: Label
var profile_panel: Panel
var profile_name_input: LineEdit
var profile_info: Label
var exp_bar: ProgressBar
var profile_open := false
var bag_open := false # true jika tas, menu jurus, atau kertas sedang terbuka
var player_name := "Petualang"
var player_level := 1
var player_exp := 0
const SAVE_PATH = "user://ocean_egg_save.cfg"
var on_island := false
var running := false
var jump_requested := false
var jump_buffer := 0.0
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
const CLIFF_RADIUS = 22.0
const SUMMIT_RADIUS = 13.0
const MOUNTAIN_HEIGHT = 22.0
const PATH_WIDTH = 6.5
const JUMP_POWER = 8.0
const GRAVITY = 20.0
const DOCK_POINT = Vector3(18,0,177)
const PLAYER_SPAWN = Vector3(12,1.8,177)
const SHIP_SPAWN = Vector3(22,-0.35,177)

var road_tool: SurfaceTool
var road_segments: Array = []
var materials := {}


# =========================================================
# DATA JURUS, QUEST, DAN PERLENGKAPAN
# =========================================================

const SKILL_NAMES = ["Wind Slash","Quick Punch","Earth Spike","Flame Shot","Water Bullet","Thunder Kick","Ice Spear","Fire Spin","Wind Cutter","Rock Smash"]
const SKILL_INFO = ["Tebasan angin","Pukulan cepat","Duri tanah","Tembakan api","Peluru air","Tendangan listrik","Tombak es","Putaran api","Bilah angin beruntun","Hantaman batu"]
const SKILL_COLORS = [Color(0.6,1.0,0.9),Color(1.0,0.95,0.7),Color(0.75,0.52,0.28),Color(1.0,0.45,0.1),Color(0.25,0.6,1.0),Color(1.0,0.9,0.2),Color(0.65,0.9,1.0),Color(1.0,0.3,0.05),Color(0.4,1.0,0.6),Color(0.6,0.55,0.5)]

const NPC_NAMES = ["Pak Nelayan","Bu Pedagang","Pak Tani","Penyihir Sora","Penjaga Gunung"]

# type: item = kumpulkan benda, kill = kalahkan monster, torch = obor, climb = puncak
const QUESTS = [
    {"npc":0,"type":"item","need":3,"title":"Keranjang ikan hilang","text":"Tiga keranjang ikanku tercecer di sekitar pantai dan dermaga.","items":[Vector3(-16,0.8,178),Vector3(-48,0.6,118),Vector3(40,0.6,128)],"chest":Vector3(-36,0.6,128),"color":Color(0.75,0.55,0.25)},
    {"npc":1,"type":"item","need":4,"title":"Apel pedagang","text":"Empat apelku terjatuh di belakang rumah-rumah desa.","items":[Vector3(-12,0.6,14),Vector3(-44,0.6,46),Vector3(-60,0.6,78),Vector3(-28,0.6,110)],"chest":Vector3(73,0.6,76),"color":Color(0.9,0.15,0.1)},
    {"npc":2,"type":"kill","need":3,"title":"Usir monster","text":"Monster di padang barat merusak tanaman. Usir tiga ekor! (tombol pedang)","chest":Vector3(92,0.6,8),"color":Color.WHITE},
    {"npc":3,"type":"torch","need":3,"title":"Teka-teki obor","text":"Nyalakan tiga obor di dekatku. Petunjuk urutannya tertulis di kertas.","chest":Vector3(-95,0.6,62),"color":Color.WHITE},
    {"npc":0,"type":"item","need":3,"title":"Kerang biru","text":"Carikan tiga kerang biru di pantai yang jauh.","items":[Vector3(-118,0.6,70),Vector3(110,0.6,90),Vector3(120,0.6,-40)],"chest":Vector3(58,0.6,132),"color":Color(0.3,0.7,1.0)},
    {"npc":2,"type":"kill","need":5,"title":"Sarang monster","text":"Kalahkan lima monster. Jurusmu akan sangat membantu.","chest":Vector3(-112,0.6,-66),"color":Color.WHITE},
    {"npc":4,"type":"climb","need":1,"title":"Penjaga puncak","text":"Daki gunung lewat jalan melingkar. Peti di puncak dijaga golem raksasa. Kalahkan dia!","chest":Vector3(0,22.6,-78),"color":Color.WHITE},
    {"npc":3,"type":"item","need":4,"title":"Kristal sihir","text":"Empat kristal tersebar di kaki gunung.","items":[Vector3(36,0.6,-75),Vector3(-36,0.6,-75),Vector3(20,0.6,-110),Vector3(-24,0.6,-106)],"chest":Vector3(0,0.6,-112),"color":Color(0.8,0.3,1.0)},
    {"npc":1,"type":"item","need":3,"title":"Gulungan rahasia","text":"Tiga gulungan sihir tersembunyi di ujung-ujung pulau.","items":[Vector3(118,0.6,40),Vector3(-92,0.6,100),Vector3(60,0.6,-112)],"chest":Vector3(100,0.6,-78),"color":Color(1.0,0.85,0.45)},
    {"npc":4,"type":"kill","need":8,"title":"Ujian penjaga","text":"Ujian terakhir pulau ini: kalahkan delapan monster.","chest":Vector3(14,0.6,-34),"color":Color.WHITE}
]

const WEAPONS = ["Pedang Kayu","Pedang Besi"]
const WEAPON_POWER = [1,2]
const ARMORS = ["Baju Biasa","Rompi Kulit","Baju Besi"]
const ARMOR_DAMAGE = [10,7,4]

const PAPERS = [
    {"title":"Selamat Datang","pos":Vector3(5,0.6,150),"text":"Temui warga bertanda ! untuk mendapat quest.\nPeti baru muncul setelah quest selesai."},
    {"title":"Catatan Pedagang","pos":Vector3(27,0.6,68),"text":"Obor kuno: MERAH yang pertama."},
    {"title":"Catatan Petani","pos":Vector3(50,0.6,26),"text":"Obor kuno: HIJAU tidak pernah terakhir."},
    {"title":"Monster Kecil","pos":Vector3(-72,0.6,24),"text":"Monster mengejar kalau kamu terlalu dekat.\nArmor mengurangi luka. Menjauh agar nyawa pulih."},
    {"title":"Jalan Puncak","pos":Vector3(-6,0.6,-42),"text":"Tebing gunung tidak bisa dipanjat.\nIkuti jalan tanah yang melingkar."},
    {"title":"Legenda Raja Monster","pos":Vector3(-5,22.6,-72),"text":"Lima jurus Legendaris disimpan sebelum pulau Raja Monster.\nKumpulkan dulu kekuatanmu."}
]

var quest_index := 0
var quest_accepted := false
var quest_progress := 0
var collected: Array = []
var skills_owned := 0
var slots: Array = [-1,-1,-1]
var cooldowns: Array[float] = [0.0,0.0,0.0]
var weapons_owned: Array = [0]
var armors_owned: Array = [0]
var weapon := 0
var armor := 0
var papers_read: Array = []

var hp := 100.0
var hurt_wait := 0.0
var attack_wait := 0.0
var act_time := 0.0

var player_anim: AnimationPlayer
var player_model: Node3D
var npcs: Array[Dictionary] = []
var villagers: Array[Dictionary] = []
var monsters: Array[Dictionary] = []
var boss: Dictionary = {}
var boss_state := 0 # 0 tidur, 1 muncul, 2 bertarung, 3 kalah
var projectiles: Array[Dictionary] = []
var quest_items: Array[Node3D] = []
var chest_node: Node3D
var torch_points: Array[Vector3] = []
var torch_flames: Array[Node3D] = []
var torch_step := 0
const TORCH_ORDER = [0,2,1]


func _ready() -> void:
    _world()
    _island()
    _mountain()
    _roads()
    _village()
    _market()
    _farm()
    _dock()
    _torches()
    _papers()
    _nature()
    _ship()
    _player()
    _people()
    _monsters()
    _camera()
    _load_progress()
    _ui()
    _setup_quest()
    _status("Selamat datang di Ocean Egg Adventure 0.9.0!")


func _physics_process(delta: float) -> void:
    if bag_open or profile_open:
        return
    _move_villagers(delta)
    if on_island:
        _move_player(delta)
        _move_monsters(delta)
        _move_projectiles(delta)
        _check_quest(delta)
    else:
        _move_ship(delta)


# =========================================================
# BAHAN DAN BENTUK
# =========================================================

func _paint(color: Color,glow := 0.0) -> StandardMaterial3D:
    var key := "%s/%s" % [color,glow]
    if not materials.has(key):
        var m := _mat(color)
        if glow>0.0:
            m.emission_enabled = true
            m.emission = color
            m.emission_energy_multiplier = glow
        if color.a<1.0:
            m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        materials[key] = m
    return materials[key]


func _shape(parent: Node,mesh: Mesh,pos: Vector3,color: Color,glow := 0.0) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.position = pos
    n.material_override = _paint(color,glow)
    parent.add_child(n)
    return n


func _cone(parent: Node,pos: Vector3,bottom: float,top: float,height: float,color: Color,glow := 0.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.bottom_radius = bottom
    mesh.top_radius = top
    mesh.height = height
    mesh.radial_segments = 12
    mesh.rings = 0
    return _shape(parent,mesh,pos,color,glow)


func _sphere(parent: Node,pos: Vector3,radius: float,color: Color,glow := 0.0) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius*2.0
    mesh.radial_segments = 12
    mesh.rings = 6
    return _shape(parent,mesh,pos,color,glow)


func _sign(parent: Node,p: Vector3,text_value: String,size := 40) -> Label3D:
    var label := Label3D.new()
    label.text = text_value
    label.position = p
    label.font_size = size
    label.pixel_size = 0.008
    label.outline_size = 10
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)
    return label


# =========================================================
# PULAU DAN GUNUNG
# =========================================================

func _island() -> void:
    _cylinder(self,Vector3(0,0.05,0),ISLAND_RADIUS,1.0,Color(0.80,0.70,0.45))
    _cylinder(self,Vector3(0,0.56,0),ISLAND_RADIUS-6.0,0.08,Color(0.25,0.47,0.19))
    var body := StaticBody3D.new()
    body.position = Vector3(0,0.1,0)
    add_child(body)
    var cs := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = ISLAND_RADIUS
    shape.height = 1.0
    cs.shape = shape
    body.add_child(cs)


# Tinggi tanah: datar, tebing terjal (tidak bisa dipanjat), lalu puncak rata.
func _ground_height(x: float,z: float) -> float:
    var r := Vector2(x-MOUNTAIN_CENTER.x,z-MOUNTAIN_CENTER.z).length()
    var t := clampf((CLIFF_RADIUS-r)/(CLIFF_RADIUS-SUMMIT_RADIUS),0.0,1.0)
    return GROUND_Y+MOUNTAIN_HEIGHT*t


# Segitiga selalu menghadap ke atas/luar agar warnanya tidak belang.
func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,out: Vector3,color: Color) -> void:
    if (b-a).cross(c-a).dot(out)>0.0:
        var t := b
        b = c
        c = t
    var normal := (c-a).cross(b-a).normalized()
    for v in [a,b,c]:
        st.set_color(color)
        st.set_normal(normal)
        st.add_vertex(v)


func _finish_terrain(st: SurfaceTool) -> void:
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


func _ring(r: float,a: float,y: float) -> Vector3:
    return Vector3(MOUNTAIN_CENTER.x+sin(a)*r,y,MOUNTAIN_CENTER.z+cos(a)*r)


# t=0 di kaki gunung, t=1 di puncak (satu putaran).
func _path_point(t: float,offset: float) -> Vector3:
    var radius := lerpf(CLIFF_RADIUS,SUMMIT_RADIUS,t)+offset
    # ujung jalan dibuat rata setinggi puncak agar tidak ada undakan
    if t>=0.93 and offset<0.0:
        radius = SUMMIT_RADIUS-0.6
    return _ring(radius,t*TAU,GROUND_Y+MOUNTAIN_HEIGHT*minf(t/0.93,1.0)+0.02)


func _mountain() -> void:
    var rock := [Color(0.40,0.37,0.34),Color(0.46,0.43,0.38),Color(0.35,0.33,0.32)]
    var top := GROUND_Y+MOUNTAIN_HEIGHT
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(72):
        var a0 := TAU*float(i)/72.0
        var a1 := TAU*float(i+1)/72.0
        _tri(st,_ring(0,a0,top),_ring(SUMMIT_RADIUS,a0,top),_ring(SUMMIT_RADIUS,a1,top),Vector3.UP,Color(0.52,0.50,0.44))
        var out := _ring(1.0,a0,0)-Vector3(MOUNTAIN_CENTER.x,0,MOUNTAIN_CENTER.z)
        for k in range(4):
            var r0 := lerpf(CLIFF_RADIUS,SUMMIT_RADIUS,k/4.0)
            var r1 := lerpf(CLIFF_RADIUS,SUMMIT_RADIUS,(k+1)/4.0)
            var y0 := GROUND_Y+MOUNTAIN_HEIGHT*k/4.0
            var y1 := GROUND_Y+MOUNTAIN_HEIGHT*(k+1)/4.0
            var color: Color = rock[(i*7+k*3)%3]
            _tri(st,_ring(r0,a0,y0),_ring(r1,a0,y1),_ring(r1,a1,y1),out,color)
            _tri(st,_ring(r0,a0,y0),_ring(r1,a1,y1),_ring(r0,a1,y0),out,color)
    _finish_terrain(st)

    # Jalan melingkar: satu-satunya jalur ke puncak.
    st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var dirt := Color(0.55,0.41,0.25)
    for i in range(120):
        var t0 := i/120.0
        var t1 := (i+1)/120.0
        var a := _path_point(t0,-0.4)
        var b := _path_point(t0,PATH_WIDTH)
        var c := _path_point(t1,PATH_WIDTH)
        var d := _path_point(t1,-0.4)
        _tri(st,a,b,c,Vector3.UP,dirt)
        _tri(st,a,c,d,Vector3.UP,dirt)
        var out := Vector3(b.x-MOUNTAIN_CENTER.x,0,b.z-MOUNTAIN_CENTER.z)
        var b0 := Vector3(b.x,GROUND_Y,b.z)
        var c0 := Vector3(c.x,GROUND_Y,c.z)
        _tri(st,b0,b,c,out,rock[i%3])
        _tri(st,b0,c,c0,out,rock[i%3])
    _finish_terrain(st)

    for i in range(3,117,4):
        var p := _path_point(i/120.0,PATH_WIDTH-0.3)
        _box(self,p+Vector3(0,0.45,0),Vector3(0.22,0.9,0.22),Color(0.32,0.2,0.1))
        if i%16==3:
            _sphere(self,p+Vector3(0,1.05,0),0.2,Color(1.0,0.75,0.3),1.5)


# =========================================================
# JALAN
# =========================================================

func _road_flat(a: Vector2,b: Vector2,c: Vector2) -> void:
    var y := GROUND_Y+0.06
    _tri(road_tool,Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),Vector3(c.x,y,c.y),Vector3.UP,Color(0.60,0.46,0.29))


func _road(a: Vector2,b: Vector2,width: float) -> void:
    road_segments.append([a,b,width*0.5])
    var side := (b-a).normalized().orthogonal()*width*0.5
    _road_flat(a-side,b-side,b+side)
    _road_flat(a-side,b+side,a+side)
    for end in [a,b]:
        for i in range(16):
            var a0 := TAU*float(i)/16.0
            var a1 := TAU*float(i+1)/16.0
            _road_flat(end,end+Vector2(cos(a0),sin(a0))*width*0.5,end+Vector2(cos(a1),sin(a1))*width*0.5)


func _roads() -> void:
    road_tool = SurfaceTool.new()
    road_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    _road(Vector2(0,139),Vector2(0,-50),9.0)      # dermaga -> gunung
    for z in [30.0,62.0,94.0]:
        _road(Vector2(0,z),Vector2(-70,z),6.0)
        for x in [-20.0,-36.0,-52.0,-68.0]:
            _road(Vector2(x,z-5.0),Vector2(x,z+5.0),2.4)
    _road(Vector2(-70,62),Vector2(-90,62),5.0)    # alun-alun obor
    _road(Vector2(0,62),Vector2(66,62),7.0)       # pasar
    for x in [20.0,35.0,50.0,65.0]:
        _road(Vector2(x,55),Vector2(x,69),3.0)
    _road(Vector2(0,30),Vector2(86,30),6.0)       # pertanian
    _road(Vector2(86,30),Vector2(86,23),3.0)
    for x in [34.0,64.0]:
        _road(Vector2(x,30),Vector2(x,24),3.0)
    _road(Vector2(0,128),Vector2(-23.5,128),4.0)  # kantor pelabuhan
    _road(Vector2(-70,30),Vector2(-92,4),5.0)     # padang monster
    _road(Vector2(-92,4),Vector2(-92,-35),5.0)

    var visual := MeshInstance3D.new()
    visual.mesh = road_tool.commit()
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    visual.material_override = material
    add_child(visual)


# =========================================================
# BANGUNAN ZAMAN SIHIR
# =========================================================

# Bagian depan rumah menghadap sumbu +Z lokal.
func _house(p: Vector3,turn: float,roof: Color,tower: bool) -> void:
    var h := Node3D.new()
    h.position = p
    h.rotation.y = turn
    add_child(h)
    var plaster := Color(0.86,0.78,0.62)
    var stone := Color(0.45,0.43,0.45)
    var beam := Color(0.27,0.15,0.08)
    var glow := Color(1.0,0.72,0.28)
    _solid(h,Vector3(0,0.7,0),Vector3(7.2,1.4,6.2),stone)
    _solid(h,Vector3(0,2.7,0),Vector3(6.8,2.6,5.8),plaster)
    for x in [-3.4,-1.2,1.2,3.4]:
        _box(h,Vector3(x,2.7,2.92),Vector3(0.2,2.6,0.1),beam)
    _box(h,Vector3(0,4.0,2.95),Vector3(7.0,0.24,0.14),beam)
    for side in [-1.0,1.0]:
        var brace := _box(h,Vector3(side*2.3,2.7,2.93),Vector3(0.14,3.0,0.06),beam)
        brace.rotation.z = side*0.7
    var prism := PrismMesh.new()
    prism.size = Vector3(8.0,3.4,6.8)
    _shape(h,prism,Vector3(0,5.7,0),roof)
    _box(h,Vector3(0,7.45,0),Vector3(0.3,0.25,7.0),beam)
    _box(h,Vector3(-2.0,6.0,-1.2),Vector3(0.8,2.6,0.8),stone)
    # pintu lengkung dan jendela bundar bercahaya
    _box(h,Vector3(0,1.15,3.14),Vector3(1.4,2.0,0.12),Color(0.35,0.19,0.09))
    var arch := _cone(h,Vector3(0,2.15,3.1),0.7,0.7,0.14,Color(0.35,0.19,0.09))
    arch.rotation.x = PI/2.0
    _sphere(h,Vector3(0.4,1.2,3.24),0.08,Color(0.95,0.75,0.2),0.6)
    for x in [-2.3,2.3]:
        var frame := _cone(h,Vector3(x,2.7,2.94),0.72,0.72,0.14,beam)
        frame.rotation.x = PI/2.0
        var pane := _cone(h,Vector3(x,2.7,2.98),0.55,0.55,0.14,glow,1.0)
        pane.rotation.x = PI/2.0
        _box(h,Vector3(x,2.7,3.07),Vector3(0.08,1.1,0.04),beam)
        _box(h,Vector3(x,2.7,3.07),Vector3(1.1,0.08,0.04),beam)
        _box(h,Vector3(x,1.75,3.15),Vector3(1.2,0.3,0.35),beam)
        for k in range(3):
            _sphere(h,Vector3(x-0.35+k*0.35,2.0,3.2),0.14,Color(0.95,0.35,0.55))
    if tower:
        var base := Vector3(3.7,0,-1.8)
        _cylinder_body(h,base+Vector3(0,3.6,0),1.6,7.2)
        _cone(h,base+Vector3(0,3.6,0),1.6,1.5,7.2,Color(0.62,0.58,0.60))
        _cone(h,base+Vector3(0,8.8,0),2.2,0.0,3.4,roof)
        _sphere(h,base+Vector3(0,10.7,0),0.28,Color(0.4,0.85,1.0),2.0)
        _sphere(h,base+Vector3(0,5.4,1.55),0.4,glow,1.0)


func _cylinder_body(parent: Node3D,pos: Vector3,radius: float,height: float) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    var cs := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = radius
    shape.height = height
    cs.shape = shape
    body.add_child(cs)


func _lamp(p: Vector3) -> void:
    _cone(self,p+Vector3(0,1.4,0),0.14,0.1,2.8,Color(0.18,0.16,0.2))
    _sphere(self,p+Vector3(0,3.0,0),0.28,Color(1.0,0.78,0.35),1.8)
    _cone(self,p+Vector3(0,3.35,0),0.42,0.0,0.4,Color(0.18,0.16,0.2))


func _barrel(p: Vector3) -> void:
    _cone(self,p+Vector3(0,0.55,0),0.45,0.45,1.1,Color(0.52,0.32,0.15))
    for y in [0.25,0.85]:
        _cone(self,p+Vector3(0,y,0),0.48,0.48,0.08,Color(0.2,0.2,0.22))
    _cylinder_body(self,p+Vector3(0,0.55,0),0.48,1.1)


func _village() -> void:
    var roofs := [Color(0.45,0.16,0.30),Color(0.17,0.25,0.52),Color(0.12,0.38,0.32),Color(0.55,0.22,0.10),Color(0.30,0.18,0.48)]
    var n := 0
    for z in [30.0,62.0,94.0]:
        for x in [-20.0,-36.0,-52.0,-68.0]:
            _house(Vector3(x,GROUND_Y,z-9.0),0.0,roofs[n%5],n%3==0)
            _house(Vector3(x,GROUND_Y,z+9.0),PI,roofs[(n+2)%5],n%4==1)
            _barrel(Vector3(x+5.0,GROUND_Y,z-5.0))
            n += 1
        for x in [-10.0,-44.0]:
            _lamp(Vector3(x,GROUND_Y,z+4.0))
    # sumur dan air mancur sihir
    _cone(self,Vector3(9,GROUND_Y+0.5,100),1.6,1.6,1.0,Color(0.5,0.48,0.5))
    _cone(self,Vector3(9,GROUND_Y+1.02,100),1.3,1.3,0.08,Color(0.2,0.65,0.9),0.5)
    _cylinder_body(self,Vector3(9,GROUND_Y+0.5,100),1.6,1.0)
    _sphere(self,Vector3(9,GROUND_Y+2.6,100),0.45,Color(0.45,0.85,1.0),2.0)
    for z in [8.0,45.0,78.0,112.0,135.0]:
        _lamp(Vector3(6.0,GROUND_Y,z))
    _sign(self,Vector3(-7,4,40),"DESA SIHIR")


func _market() -> void:
    var cloth := [Color(0.75,0.2,0.3),Color(0.25,0.3,0.7),Color(0.85,0.65,0.15),Color(0.2,0.55,0.4)]
    var goods := [Color(0.95,0.45,0.1),Color(0.85,0.15,0.15),Color(0.95,0.85,0.2),Color(0.55,0.3,0.8)]
    var n := 0
    for z in [51.5,72.5]:
        for x in [20.0,35.0,50.0,65.0]:
            var base := Vector3(x,GROUND_Y,z)
            _solid(self,base+Vector3(0,0.6,0),Vector3(5,1.2,2.2),Color(0.45,0.27,0.12))
            for px in [-2.4,2.4]:
                _cone(self,base+Vector3(px,1.7,0),0.12,0.1,3.4,Color(0.30,0.17,0.08))
            var prism := PrismMesh.new()
            prism.size = Vector3(6.2,1.2,3.6)
            _shape(self,prism,base+Vector3(0,3.9,0),cloth[(n+1)%4])
            for k in range(6):
                _box(self,base+Vector3(-2.5+k*1.0,3.15,1.8),Vector3(0.9,0.35,0.06),cloth[(n+1)%4] if k%2==0 else Color(0.93,0.9,0.8))
            for k in range(4):
                for j in range(3):
                    _sphere(self,base+Vector3(-1.8+k*1.2+(j-1)*0.22,1.38,(j%2)*0.3),0.17,goods[(n+k)%4])
            n += 1
    for p in [Vector3(27,0.6,51),Vector3(42,0.6,73),Vector3(57,0.6,51)]:
        _barrel(p)
    _sign(self,Vector3(9,5,62),"PASAR",64)


func _farm() -> void:
    for x in [34.0,64.0]:
        _box(self,Vector3(x,GROUND_Y+0.03,13),Vector3(24,0.04,20),Color(0.40,0.27,0.14))
        for i in range(9):
            for k in range(6):
                var p := Vector3(x-10.0+i*2.5,GROUND_Y+0.3,6.0+k*2.8)
                if k%2==0:
                    _sphere(self,p,0.42,Color(0.30,0.60,0.18))
                    _sphere(self,p+Vector3(0,0.35,0),0.16,Color(0.95,0.5,0.1))
                else:
                    _cone(self,p+Vector3(0,0.25,0),0.28,0.04,1.1,Color(0.88,0.74,0.25))
        for i in range(9):
            _box(self,Vector3(x-12.0+i*3.0,GROUND_Y+0.5,2.0),Vector3(0.2,1.0,0.2),Color(0.35,0.22,0.1))
        _box(self,Vector3(x,GROUND_Y+0.75,2.0),Vector3(24,0.12,0.1),Color(0.45,0.29,0.14))
    _house(Vector3(86,GROUND_Y,18),0.0,Color(0.55,0.2,0.12),false)
    # orang-orangan sawah
    _box(self,Vector3(49,GROUND_Y+1.1,10),Vector3(0.18,2.2,0.18),Color(0.35,0.22,0.1))
    _box(self,Vector3(49,GROUND_Y+1.6,10),Vector3(1.6,0.14,0.14),Color(0.35,0.22,0.1))
    _sphere(self,Vector3(49,GROUND_Y+2.3,10),0.35,Color(0.9,0.75,0.4))
    _cone(self,Vector3(49,GROUND_Y+2.75,10),0.6,0.0,0.45,Color(0.6,0.45,0.2))
    _sign(self,Vector3(49,4,27),"LAHAN PERTANIAN")


func _dock() -> void:
    var wood := Color(0.50,0.31,0.15)
    var dark := Color(0.28,0.15,0.07)
    _solid(self,Vector3(0,0.55,159),Vector3(12,0.3,30),wood)
    _solid(self,Vector3(0,0.55,177),Vector3(36,0.3,10),wood)
    for i in range(20):
        _box(self,Vector3(0,0.71,145.5+i*1.5),Vector3(12,0.02,0.08),dark)
    for x in [-17.5,-9.0,9.0,17.5]:
        for z in [172.5,181.5]:
            _solid(self,Vector3(x,0.4,z),Vector3(0.6,1.8,0.6),dark)
    for z in [150.0,160.0]:
        for x in [-5.7,5.7]:
            _lamp(Vector3(x,0.6,z))
    for p in [Vector3(-12,0.7,175),Vector3(-9,0.7,179),Vector3(13,0.7,180)]:
        _barrel(p)
    for p in [Vector3(-14,1.2,179.5),Vector3(-6,1.2,180)]:
        _solid(self,p,Vector3(1.3,1.0,1.3),Color(0.62,0.42,0.2))
    _sign(self,Vector3(0,6.5,146),"DERMAGA BESAR")
    _house(Vector3(-28,GROUND_Y,128),PI/2.0,Color(0.12,0.35,0.55),true)


# =========================================================
# OBOR, KERTAS, ALAM
# =========================================================

func _torches() -> void:
    _cone(self,Vector3(-89,GROUND_Y+0.02,62),8.0,8.0,0.06,Color(0.45,0.43,0.48))
    var colors := [Color(1.0,0.15,0.1),Color(0.15,0.4,1.0),Color(0.15,0.9,0.2)]
    var names := ["MERAH","BIRU","HIJAU"]
    for i in range(3):
        var p := Vector3(-88,GROUND_Y,58.0+i*4.0)
        torch_points.append(p)
        _cone(self,p+Vector3(0,0.7,0),0.3,0.18,1.4,Color(0.35,0.33,0.38))
        _cone(self,p+Vector3(0,1.5,0),0.2,0.4,0.25,colors[i])
        _sign(self,p+Vector3(0,2.7,0),names[i],32)
        var flame := Node3D.new()
        flame.position = p+Vector3(0,2.0,0)
        flame.visible = false
        add_child(flame)
        _cone(flame,Vector3.ZERO,0.28,0.0,0.75,colors[i],2.0)
        torch_flames.append(flame)


func _papers() -> void:
    for i in range(PAPERS.size()):
        var p: Vector3 = PAPERS[i].pos
        _box(self,p+Vector3(0,0.55,0),Vector3(0.14,1.1,0.14),Color(0.32,0.19,0.09))
        _box(self,p+Vector3(0,1.2,0),Vector3(0.75,0.55,0.08),Color(0.95,0.89,0.68))
        for k in range(3):
            _box(self,p+Vector3(0,1.34-k*0.14,0.05),Vector3(0.55,0.03,0.01),Color(0.35,0.25,0.15))


func _near_road(p: Vector2,margin: float) -> bool:
    for s in road_segments:
        if Geometry2D.get_closest_point_to_segment(p,s[0],s[1]).distance_to(p)<s[2]+margin:
            return true
    return false


func _open_ground(p: Vector2,margin: float) -> bool:
    if p.length()>ISLAND_RADIUS-9.0 or _near_road(p,margin):
        return false
    if p.distance_to(Vector2(0,-75))<CLIFF_RADIUS+PATH_WIDTH+margin:
        return false
    if Rect2(-77,11,70,102).has_point(p) or Rect2(14,46,58,32).has_point(p):
        return false
    if Rect2(21,1,71,26).has_point(p) or Rect2(-35,120,16,16).has_point(p):
        return false
    return p.distance_to(Vector2(-89,62))>9.0


func _scatter(mesh: Mesh,color: Color,points: Array[Vector3],rng: RandomNumberGenerator,small: float,big: float) -> void:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = mesh
    mm.instance_count = points.size()
    for i in range(points.size()):
        var s := rng.randf_range(small,big)
        var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s)
        mm.set_instance_transform(i,Transform3D(basis,points[i]))
    var n := MultiMeshInstance3D.new()
    n.multimesh = mm
    n.material_override = _paint(color)
    add_child(n)


# Satu rumpun rumput berisi beberapa helai runcing.
func _tuft() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(5):
        var a := TAU*i/5.0
        var base := Vector3(cos(a),0,sin(a))*0.14
        var side := Vector3(-sin(a),0,cos(a))*0.05
        var tip := base*2.2+Vector3(0,0.55+0.1*(i%2),0)
        for v in [base-side,tip,base+side,base+side,tip,base-side]:
            st.set_normal(Vector3.UP)
            st.add_vertex(v)
    return st.commit()


func _nature() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 6201
    var colors := [Color(0.22,0.55,0.14),Color(0.36,0.66,0.2)]
    for c in colors:
        var points: Array[Vector3] = []
        while points.size()<2600:
            var p := Vector2(rng.randf_range(-145,145),rng.randf_range(-145,145))
            if _open_ground(p,0.4):
                points.append(Vector3(p.x,GROUND_Y,p.y))
        _scatter(_tuft(),c,points,rng,0.7,1.4)

    var flower := SphereMesh.new()
    flower.radius = 0.12
    flower.height = 0.2
    flower.radial_segments = 6
    flower.rings = 3
    for c in [Color(0.95,0.3,0.5),Color(1.0,0.85,0.2),Color(0.65,0.45,1.0),Color(0.95,0.95,0.95)]:
        var points: Array[Vector3] = []
        while points.size()<110:
            var p := Vector2(rng.randf_range(-130,130),rng.randf_range(-130,130))
            if _open_ground(p,0.6):
                points.append(Vector3(p.x,GROUND_Y+0.32,p.y))
        _scatter(flower,c,points,rng,0.8,1.3)

    var stones: Array[Vector3] = []
    var rock := SphereMesh.new()
    rock.radius = 0.6
    rock.height = 0.8
    rock.radial_segments = 7
    rock.rings = 3
    while stones.size()<120:
        var p := Vector2(rng.randf_range(-135,135),rng.randf_range(-135,135))
        if _open_ground(p,1.5):
            stones.append(Vector3(p.x,GROUND_Y+0.1,p.y))
    _scatter(rock,Color(0.5,0.49,0.47),stones,rng,0.5,1.4)

    var trees := 0
    while trees<150:
        var p := Vector2(rng.randf_range(-140,140),rng.randf_range(-140,140))
        if _open_ground(p,3.0) and not (p.y>105.0 and absf(p.x)<45.0) and not _quest_spot(p):
            _tree(self,Vector3(p.x,GROUND_Y,p.y),rng.randf_range(0.7,1.1))
            trees += 1
    _sign(self,Vector3(6,5,-45),"JALAN KE PUNCAK")
    _sign(self,Vector3(-92,4,-6),"AWAS MONSTER")


# Pohon tidak boleh menutupi barang quest atau padang monster.
func _quest_spot(p: Vector2) -> bool:
    for q in QUESTS:
        var spots: Array = q.get("items",[])+[q.chest]
        for s in spots:
            if p.distance_to(Vector2(s.x,s.z))<5.0:
                return true
    return Rect2(-112,-68,40,66).has_point(p) and (int(p.x)+int(p.y))%3!=0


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
    n.material_override = _paint(color)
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
# KARAKTER (MODEL 3D .GLB)
# =========================================================

const LOOPS = ["Idle","Walking_A","Running_A","Jump_Idle"]

# Membuat karakter di dalam parent. Kaki berada 0.8 di bawah pusat parent.
# keep = nama perlengkapan bawaan model yang tetap ditampilkan.
func _actor(parent: Node,file: String,keep: Array,extras: Array) -> Dictionary:
    var holder := Node3D.new()
    holder.position.y = -0.8
    parent.add_child(holder)
    var path := "res://models/%s.glb" % file
    if not ResourceLoader.exists(path):
        _simple_human(holder)
        return {"node":holder,"anim":null}
    var model: Node3D = load(path).instantiate()
    model.scale = Vector3.ONE*0.74
    model.rotation.y = PI
    holder.add_child(model)
    for mesh in model.find_children("*","MeshInstance3D",true,false):
        var mount := mesh.get_parent()
        if mount is BoneAttachment3D and mesh.skin==null:
            mesh.visible = mesh.name in keep
    var skeletons := model.find_children("*","Skeleton3D",true,false)
    if not skeletons.is_empty():
        for kind in extras:
            _accessory(skeletons[0],kind)
    var anim: AnimationPlayer = null
    var players := model.find_children("*","AnimationPlayer",true,false)
    if not players.is_empty():
        anim = players[0]
        for loop_name in LOOPS:
            if anim.has_animation(loop_name):
                anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
        anim.play("Idle")
    return {"node":holder,"anim":anim}


# Cadangan kalau file .glb belum diunggah: manusia sederhana berbentuk bulat.
func _simple_human(holder: Node3D) -> void:
    var skin := Color(0.90,0.68,0.50)
    for x in [-0.14,0.14]:
        _cone(holder,Vector3(x,0.32,0),0.11,0.13,0.64,Color(0.15,0.2,0.35))
    var body := CapsuleMesh.new()
    body.radius = 0.27
    body.height = 0.8
    _shape(holder,body,Vector3(0,0.95,0),Color(0.2,0.4,0.75))
    for x in [-0.36,0.36]:
        var arm := _cone(holder,Vector3(x,0.95,0),0.08,0.1,0.6,skin)
        arm.rotation.z = x*0.5
    _sphere(holder,Vector3(0,1.55,0),0.27,skin)
    _sphere(holder,Vector3(0,1.68,0.05),0.26,Color(0.2,0.12,0.06))


func _bone_mount(skeleton: Skeleton3D,bone: String) -> Node3D:
    var mount := BoneAttachment3D.new()
    skeleton.add_child(mount)
    var index := skeleton.find_bone(bone)
    if index<0:
        index = skeleton.find_bone(bone.replace(".","_"))
    mount.bone_idx = index
    return mount


# Perlengkapan tambahan: caping petani, celemek pedagang, pancing, dan lain-lain.
func _accessory(skeleton: Skeleton3D,kind: String) -> void:
    var wood := Color(0.45,0.28,0.12)
    match kind:
        "caping":
            var head := _bone_mount(skeleton,"head")
            _cone(head,Vector3(0,1.02,0),1.05,0.04,0.5,Color(0.88,0.72,0.36))
        "topi_nelayan":
            var head := _bone_mount(skeleton,"head")
            _cone(head,Vector3(0,0.92,0),0.85,0.85,0.08,Color(0.2,0.4,0.55))
            _cone(head,Vector3(0,1.14,0),0.55,0.42,0.4,Color(0.2,0.4,0.55))
        "kerudung":
            var head := _bone_mount(skeleton,"head")
            _sphere(head,Vector3(0,0.9,0),0.42,Color(0.85,0.3,0.45))
        "celemek_tani", "celemek_dagang":
            var chest := _bone_mount(skeleton,"chest")
            var color := Color(0.35,0.5,0.25) if kind=="celemek_tani" else Color(0.95,0.92,0.82)
            _box(chest,Vector3(0,-0.28,0.39),Vector3(0.55,0.85,0.06),color)
            _box(chest,Vector3(0,-0.2,0.43),Vector3(0.4,0.06,0.04),Color(0.5,0.25,0.15))
        "cangkul":
            var hand := _bone_mount(skeleton,"handslot.r")
            _cone(hand,Vector3(0,0.3,0),0.05,0.05,1.7,wood)
            _box(hand,Vector3(0,1.12,0.18),Vector3(0.36,0.08,0.4),Color(0.5,0.52,0.55))
        "pancing":
            var hand := _bone_mount(skeleton,"handslot.r")
            _cone(hand,Vector3(0,0.6,0),0.045,0.02,2.2,wood)
        "keranjang":
            var hand := _bone_mount(skeleton,"handslot.l")
            _cone(hand,Vector3(0,-0.15,0),0.25,0.38,0.35,Color(0.65,0.45,0.2))
            for x in [-0.15,0.12]:
                _sphere(hand,Vector3(x,0.08,0),0.14,Color(0.9,0.15,0.1))
        "tas":
            var chest := _bone_mount(skeleton,"chest")
            _box(chest,Vector3(0,-0.1,-0.5),Vector3(0.6,0.65,0.28),Color(0.5,0.3,0.14))


func _play(anim: AnimationPlayer,anim_name: String,speed := 1.0) -> void:
    if anim!=null and anim.has_animation(anim_name) and anim.current_animation!=anim_name:
        anim.play(anim_name,0.15,speed)


func _face(node: Node3D,direction: Vector3,delta: float) -> void:
    if Vector2(direction.x,direction.z).length()>0.05:
        node.rotation.y = lerp_angle(node.rotation.y,atan2(-direction.x,-direction.z),minf(delta*10.0,1.0))


func _player() -> void:
    player = CharacterBody3D.new()
    player.position = PLAYER_SPAWN
    player.floor_max_angle = deg_to_rad(48.0)
    player.floor_snap_length = 0.5
    add_child(player)
    var cs := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.35
    shape.height = 1.6
    cs.shape = shape
    player.add_child(cs)
    var actor := _actor(player,"Rogue",["Rogue_Cape"],["tas"])
    player_model = actor.node
    player_anim = actor.anim
    player.visible = false


func _move_player(delta: float) -> void:
    var direction := Vector3(joystick.x,0,joystick.y).rotated(Vector3.UP,camera_yaw)
    var speed := 9.0 if running else 5.0
    player.velocity.x = direction.x*speed
    player.velocity.z = direction.z*speed
    jump_buffer = maxf(0.0,jump_buffer-delta)
    act_time = maxf(0.0,act_time-delta)
    attack_wait = maxf(0.0,attack_wait-delta)
    for i in range(3):
        cooldowns[i] = maxf(0.0,cooldowns[i]-delta)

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
        _face(player,direction,delta)
    if act_time<=0.0:
        if not player.is_on_floor():
            _play(player_anim,"Jump_Idle")
        elif direction.length()>0.1:
            _play(player_anim,"Running_A" if running else "Walking_A",1.1 if running else 1.3)
        else:
            _play(player_anim,"Idle")

    player.move_and_slide()
    if player.global_position.y< -3.0:
        player.global_position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO


func _act(anim_name: String,duration: float) -> void:
    act_time = duration
    if player_anim!=null and player_anim.has_animation(anim_name):
        player_anim.stop()
        player_anim.play(anim_name,0.05,1.6)


# =========================================================
# NPC DAN WARGA
# =========================================================

func _people() -> void:
    var guides := [
        [Vector3(6,0,170),"Rogue",[],["topi_nelayan","pancing"]],
        [Vector3(9,0,58),"Rogue_Hooded",["Rogue_Cape"],["celemek_dagang","keranjang"]],
        [Vector3(44,0,35),"Barbarian",[],["caping","celemek_tani","cangkul"]],
        [Vector3(-80,0,68),"Mage",["Mage_Hat","Mage_Cape","2H_Staff"],[]],
        [Vector3(7,0,-44),"Knight",["Knight_Helmet","Knight_Cape","1H_Sword","Badge_Shield"],[]]
    ]
    for i in range(guides.size()):
        var node := Node3D.new()
        node.position = guides[i][0]+Vector3(0,GROUND_Y+0.8,0)
        add_child(node)
        var actor := _actor(node,guides[i][1],guides[i][2],guides[i][3])
        _sign(node,Vector3(0,1.9,0),NPC_NAMES[i],34)
        var mark := _sign(node,Vector3(0,2.5,0),"!",110)
        mark.modulate = Color(1.0,0.85,0.2)
        npcs.append({"node":node,"mark":mark,"anim":actor.anim})

    # 45 warga berjalan bolak-balik di jalan (total 50 NPC).
    # [awal, akhir, lebar simpangan, jumlah]
    var routes := [
        [Vector3(-66,0,30),Vector3(-4,0,30),2.0,6],
        [Vector3(-66,0,62),Vector3(-4,0,62),2.0,6],
        [Vector3(-66,0,94),Vector3(-4,0,94),2.0,6],
        [Vector3(6,0,62),Vector3(66,0,62),2.5,9],
        [Vector3(8,0,30),Vector3(82,0,30),2.0,5],
        [Vector3(0,0,-40),Vector3(0,0,138),3.5,11],
        [Vector3(0,0,147),Vector3(0,0,170),4.0,2]
    ]
    var looks := [
        ["Rogue",["kerudung"]],["Barbarian",["caping","cangkul"]],["Rogue_Hooded",["celemek_dagang","keranjang"]],
        ["Mage",[]],["Rogue",["topi_nelayan"]],["Barbarian",["celemek_tani"]],["Rogue_Hooded",[]],["Rogue",["keranjang"]]
    ]
    var rng := RandomNumberGenerator.new()
    rng.seed = 505
    var n := 0
    for route in routes:
        var side: Vector3 = (route[1]-route[0]).normalized().cross(Vector3.UP)
        for k in range(route[3]):
            var shift: Vector3 = side*rng.randf_range(-route[2],route[2])
            var a: Vector3 = route[0]+shift
            var b: Vector3 = route[1]+shift
            var node := Node3D.new()
            node.position = a.lerp(b,(k+0.5)/float(route[3]))+Vector3(0,GROUND_Y+0.8,0)
            add_child(node)
            var look: Array = looks[n%looks.size()]
            var actor := _actor(node,look[0],[],look[1])
            # warga yang jauh tidak digambar supaya HP tetap ringan
            for mesh in node.find_children("*","MeshInstance3D",true,false):
                mesh.visibility_range_end = 75.0
            villagers.append({"node":node,"anim":actor.anim,"a":a,"b":b,"forward":k%2==0,"speed":rng.randf_range(1.2,1.9)})
            n += 1


func _move_villagers(delta: float) -> void:
    var viewer: Vector3 = player.position if on_island else ship.position
    for v in villagers:
        var node: Node3D = v.node
        var far := _distance(node.position,viewer)>75.0
        if v.anim!=null:
            v.anim.active = not far
        if on_island and _distance(node.position,player.position)<1.8:
            _face(node,player.position-node.position,delta)
            _play(v.anim,"Idle")
            continue
        var target: Vector3 = v.b if v.forward else v.a
        var to := Vector3(target.x-node.position.x,0,target.z-node.position.z)
        if to.length()<0.2:
            v.forward = not v.forward
            continue
        node.position += to.normalized()*minf(v.speed*delta,to.length())
        _face(node,to,delta)
        _play(v.anim,"Walking_A")
    for n in npcs:
        if on_island and _distance(n.node.position,player.position)<8.0:
            _face(n.node,player.position-n.node.position,delta)


# =========================================================
# MONSTER
# =========================================================

const MONSTER_HP = 6

func _bar(parent: Node3D,width: float,color: Color,priority: int) -> QuadMesh:
    var mesh := QuadMesh.new()
    mesh.size = Vector2(width,0.14)
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    m.no_depth_test = true
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.render_priority = priority
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = m
    n.position.y = 1.7
    parent.add_child(n)
    return mesh


func _monsters() -> void:
    var bodies := [Color(0.45,0.78,0.3),Color(0.6,0.35,0.8),Color(0.85,0.4,0.3)]
    var spots := [Vector3(-85,0,-18),Vector3(-102,0,-24),Vector3(-86,0,-44),Vector3(-106,0,-46),Vector3(-96,0,-60),Vector3(-78,0,-32),Vector3(-108,0,-10),Vector3(-80,0,-56)]
    for i in range(spots.size()):
        var node := Node3D.new()
        node.position = spots[i]+Vector3(0,GROUND_Y,0)
        add_child(node)
        var body := Node3D.new()
        node.add_child(body)
        var blob := _sphere(body,Vector3(0,0.5,0),0.6,bodies[i%3])
        blob.scale = Vector3(1.0,0.9,1.0)
        for x in [-0.22,0.22]:
            _sphere(body,Vector3(x,0.66,-0.5),0.13,Color.WHITE)
            _sphere(body,Vector3(x,0.66,-0.62),0.06,Color(0.1,0,0))
            var horn := _cone(body,Vector3(x*1.6,1.1,0),0.12,0.0,0.45,Color(0.95,0.9,0.75))
            horn.rotation.z = -x*1.6
            _sphere(body,Vector3(x*1.6,0.1,-0.1),0.18,bodies[i%3].darkened(0.3))
        _bar(node,1.24,Color(0,0,0,0.7),1)
        var fill := _bar(node,1.16,Color(0.95,0.2,0.2),2)
        monsters.append({"node":node,"body":body,"fill":fill,"home":node.position,"hp":MONSTER_HP,"max":MONSTER_HP,"wait":0.0,"time":float(i)*1.7,"boss":false})
    _guardian()


const BOSS_HP = 40
const BOSS_HOME = Vector3(0,22.6,-73)

# Golem penjaga peti di puncak. Tersembunyi sampai pemain masuk puncak.
func _guardian() -> void:
    var node := Node3D.new()
    node.position = BOSS_HOME
    node.visible = false
    add_child(node)
    var body := Node3D.new()
    node.add_child(body)
    var rock := Color(0.34,0.30,0.38)
    var lava := Color(1.0,0.4,0.1)
    for x in [-0.8,0.8]:
        _cone(body,Vector3(x,0.7,0),0.55,0.4,1.4,rock)
    var chest := _sphere(body,Vector3(0,2.4,0),1.45,rock)
    chest.scale = Vector3(1.15,1.0,0.85)
    _sphere(body,Vector3(0,2.4,-1.05),0.38,lava,2.5)
    _sphere(body,Vector3(0,4.1,-0.2),0.75,rock.lightened(0.1))
    for x in [-0.3,0.3]:
        _sphere(body,Vector3(x,4.2,-0.85),0.16,Color(1.0,0.85,0.2),3.0)
        var horn := _cone(body,Vector3(x*2.2,4.85,-0.1),0.24,0.0,1.1,Color(0.9,0.85,0.7))
        horn.rotation.z = -x*1.9
    var arms: Array[Node3D] = []
    for x in [-2.0,2.0]:
        var arm := Node3D.new()
        arm.position = Vector3(x,3.1,0)
        body.add_child(arm)
        _sphere(arm,Vector3.ZERO,0.62,rock.darkened(0.15))
        _cone(arm,Vector3(0,-0.95,0),0.42,0.32,1.6,rock)
        _sphere(arm,Vector3(0,-1.9,0),0.6,rock.darkened(0.2))
        arms.append(arm)
    _bar(node,3.2,Color(0,0,0,0.7),1).size.y = 0.3
    var fill := _bar(node,3.1,Color(1.0,0.35,0.1),2)
    fill.size.y = 0.24
    for child in node.get_children():
        if child is MeshInstance3D:
            child.position.y = 6.0
    boss = {"node":node,"body":body,"fill":fill,"arms":arms,"home":BOSS_HOME,"hp":BOSS_HP,"max":BOSS_HP,"wait":INF,"time":0.0,"boss":true}
    monsters.append(boss)


# Animasi kemunculan: retakan cahaya, golem naik dari tanah lalu mengaum.
func _spawn_guardian() -> void:
    if boss_state!=0:
        return
    boss_state = 1
    var node: Node3D = boss.node
    var body: Node3D = boss.body
    node.position = BOSS_HOME
    node.visible = true
    boss.hp = BOSS_HP
    boss.wait = INF
    _set_fill(boss)
    body.position.y = -5.5
    body.scale = Vector3.ONE*0.4
    body.rotation = Vector3.ZERO
    _status("Tanah bergetar... PENJAGA PUNCAK muncul!")
    _burst(BOSS_HOME+Vector3(0,0.3,0),Color(1.0,0.45,0.1),20,4.0)
    var tween := node.create_tween()
    tween.tween_property(body,"position:y",0.0,1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.parallel().tween_property(body,"scale",Vector3.ONE,1.6)
    for arm in boss.arms:
        tween.parallel().tween_property(arm,"rotation:x",2.7,1.6)
    tween.tween_callback(func(): _burst(BOSS_HOME+Vector3(0,3.0,0),Color(1.0,0.8,0.2),24,6.0))
    tween.tween_property(body,"scale",Vector3.ONE*1.18,0.25)
    tween.tween_property(body,"scale",Vector3.ONE,0.25)
    for arm in boss.arms:
        tween.parallel().tween_property(arm,"rotation:x",0.0,0.5)
    tween.tween_callback(func():
        if boss_state==1:
            boss_state = 2
            boss.wait = 0.0)


func _reset_guardian() -> void:
    if boss_state==3:
        return
    boss_state = 0
    boss.wait = INF
    boss.node.visible = false


func _move_monsters(delta: float) -> void:
    hurt_wait = maxf(0.0,hurt_wait-delta)
    var danger := false
    for m in monsters:
        var node: Node3D = m.node
        if m.boss:
            if m.wait<=0.0:
                _move_guardian(m,delta)
                danger = true
            continue
        if m.wait>0.0:
            m.wait -= delta
            if m.wait<=0.0:
                node.position = m.home
                m.hp = m.max
                _set_fill(m)
                node.visible = true
            continue
        m.time += delta
        var home: Vector3 = m.home
        var target := home+Vector3(sin(m.time*0.7)*4.0,0,cos(m.time*0.5)*4.0)
        var chasing := _distance(player.position,node.position)<9.0 and _distance(player.position,home)<18.0
        if chasing:
            target = player.position
            danger = true
        var to := Vector3(target.x-node.position.x,0,target.z-node.position.z)
        if to.length()>0.8:
            node.position += to.normalized()*(2.6 if chasing else 1.2)*delta
        _face(m.body,to,delta)
        m.body.scale.y = 1.0+sin(m.time*6.0)*0.1
        if hurt_wait<=0.0 and _distance(player.position,node.position)<1.15 and absf(player.position.y-node.position.y)<2.0:
            _hurt(ARMOR_DAMAGE[armor],1.2,"Aduh! Diserang monster.")
    if not danger:
        hp = minf(100.0,hp+3.0*delta)


func _hurt(amount: int,pause: float,message: String) -> void:
    hurt_wait = pause
    hp -= amount
    _act("Hit_A",0.3)
    _status(message)
    if hp<=0:
        hp = 100
        player.position = PLAYER_SPAWN
        player.velocity = Vector3.ZERO
        _reset_guardian()
        _status("Kamu pingsan dan dibawa kembali ke dermaga.")


func _move_guardian(m: Dictionary,delta: float) -> void:
    var node: Node3D = m.node
    if player.position.y<MOUNTAIN_HEIGHT-4.0:
        _reset_guardian()
        return
    var to := Vector3(player.position.x-node.position.x,0,player.position.z-node.position.z)
    _face(m.body,to,delta)
    m.time += delta
    if to.length()>2.6:
        var next: Vector3 = node.position+to.normalized()*2.2*delta
        if _distance(next,MOUNTAIN_CENTER)<SUMMIT_RADIUS-3.0:
            node.position = next
        m.body.position.y = absf(sin(m.time*5.0))*0.25
    elif hurt_wait<=0.0:
        for arm in m.arms:
            var tween: Tween = arm.create_tween()
            tween.tween_property(arm,"rotation:x",2.6,0.2)
            tween.tween_property(arm,"rotation:x",0.0,0.15)
        _hurt(int(ARMOR_DAMAGE[armor]*1.5),1.8,"Penjaga Puncak menghantammu!")


func _set_fill(m: Dictionary) -> void:
    var full: float = 3.1 if m.boss else 1.16
    var width := full*maxf(0.0,float(m.hp)/m.max)
    m.fill.size.x = width
    m.fill.center_offset.x = -(full-width)*0.5


func _damage(m: Dictionary,amount: int) -> void:
    if m.wait>0.0:
        return
    m.hp -= amount
    _set_fill(m)
    if m.hp>0:
        return
    if m.boss:
        boss_state = 3
        m.wait = INF
        m.node.visible = false
        _burst(m.node.position+Vector3(0,2.5,0),Color(1.0,0.6,0.2),30,6.0)
        _add_exp(120)
        quest_progress = 1
        _status("Penjaga Puncak kalah! Peti terbuka.")
        _quest_changed()
        _save_progress()
        return
    m.wait = 15.0
    m.node.visible = false
    _burst(m.node.position+Vector3(0,0.6,0),Color(1.0,0.9,0.5),10,1.6)
    _add_exp(10)
    if quest_accepted and _quest_type()=="kill" and quest_progress<QUESTS[quest_index].need:
        quest_progress += 1
        _quest_changed()


func _damage_area(center: Vector3,radius: float,amount: int) -> void:
    for m in monsters:
        var reach := radius+(1.6 if m.boss else 0.0)
        if m.wait<=0.0 and _distance(center,m.node.position)<reach and absf(center.y-m.node.position.y)<4.0:
            _damage(m,amount)


func _nearest_monster(radius: float) -> Node3D:
    var best: Node3D = null
    for m in monsters:
        if m.wait<=0.0:
            var d := _distance(player.position,m.node.position)
            if d<radius:
                radius = d
                best = m.node
    return best


func _aim(radius: float) -> Vector3:
    var target := _nearest_monster(radius)
    if target!=null:
        var to := target.position-player.position
        player.rotation.y = atan2(-to.x,-to.z)
    return Vector3(-sin(player.rotation.y),0,-cos(player.rotation.y))


func _attack() -> void:
    if not on_island or bag_open or profile_open or attack_wait>0.0:
        return
    attack_wait = 0.45
    var forward := _aim(4.0)
    _act("1H_Melee_Attack_Chop",0.45)
    _damage_area(player.position+forward*1.3,1.9,WEAPON_POWER[weapon])


# =========================================================
# JURUS
# =========================================================

func _temp(pos: Vector3,life: float) -> Node3D:
    var node := Node3D.new()
    node.position = pos
    add_child(node)
    var tween := node.create_tween()
    tween.tween_interval(life)
    tween.tween_callback(node.queue_free)
    return node


func _burst(center: Vector3,color: Color,count: int,radius: float) -> void:
    var holder := _temp(center,0.45)
    for i in range(count):
        var a := TAU*i/float(count)
        var bit := _sphere(holder,Vector3.ZERO,0.16,color,2.0)
        var tween := bit.create_tween().set_parallel()
        tween.tween_property(bit,"position",Vector3(cos(a)*radius,(i%3)*0.4,sin(a)*radius),0.35)
        tween.tween_property(bit,"scale",Vector3.ONE*0.15,0.4)


func _shot(direction: Vector3,shape: String,color: Color,damage: int,pierce: bool,delay := 0.0) -> void:
    var node := Node3D.new()
    node.position = player.position+direction*0.9+Vector3(0,0.1,0)
    node.rotation.y = atan2(-direction.x,-direction.z)
    add_child(node)
    match shape:
        "slash":
            for i in range(7):
                var x := (i-3)*0.28
                var blade := _box(node,Vector3(x,0,x*x*0.45),Vector3(0.34,0.1,0.34-absf(x)*0.2),color)
                blade.material_override = _paint(color,2.0)
        "spear":
            var tip := _cone(node,Vector3(0,0,-0.9),0.22,0.0,0.7,color,1.5)
            tip.rotation.x = -PI/2.0
            var rod := _cone(node,Vector3.ZERO,0.09,0.12,1.2,color.darkened(0.2),0.8)
            rod.rotation.x = -PI/2.0
        "fire":
            _sphere(node,Vector3.ZERO,0.4,color,2.5)
            _sphere(node,Vector3(0,0,0.4),0.26,Color(1.0,0.8,0.2),2.0)
            _sphere(node,Vector3(0,0,0.75),0.14,Color(1.0,0.9,0.4),1.5)
        _:
            var drop := _sphere(node,Vector3.ZERO,0.24,color,1.5)
            drop.scale.z = 1.8
    node.visible = delay<=0.0
    projectiles.append({"node":node,"velocity":direction*18.0,"life":1.1,"damage":damage,"pierce":pierce,"hit":[],"delay":delay})


func _move_projectiles(delta: float) -> void:
    for i in range(projectiles.size()-1,-1,-1):
        var p := projectiles[i]
        if p.delay>0.0:
            p.delay -= delta
            continue
        var node: Node3D = p.node
        node.visible = true
        node.position += p.velocity*delta
        p.life -= delta
        for k in range(monsters.size()):
            var m := monsters[k]
            if p.life>0.0 and m.wait<=0.0 and not k in p.hit and _distance(node.position,m.node.position)<(2.4 if m.boss else 1.2) and absf(node.position.y-m.node.position.y)<3.0:
                p.hit.append(k)
                _damage(m,p.damage)
                if not p.pierce:
                    p.life = 0.0
        if p.life<=0.0:
            _burst(node.position,SKILL_COLORS[0] if p.damage<5 else Color.WHITE,6,0.7)
            node.queue_free()
            projectiles.remove_at(i)


func _rise(holder: Node3D,node: Node3D,height: float,delay: float) -> void:
    var tween := node.create_tween()
    tween.tween_interval(delay)
    tween.tween_property(node,"position:y",node.position.y+height,0.12)


func _use_slot(slot: int) -> void:
    if not on_island or bag_open or profile_open:
        return
    var skill: int = slots[slot]
    if skill<0:
        _toggle_skills()
        return
    if cooldowns[slot]>0.0:
        return
    cooldowns[slot] = 3.0 if skill<5 else 6.0
    _cast(skill)


func _cast(skill: int) -> void:
    var color: Color = SKILL_COLORS[skill]
    var forward := _aim(14.0)
    var side := Vector3(-forward.z,0,forward.x)
    var feet := player.position+Vector3(0,-0.8,0)
    var damage := 3 if skill<5 else 5
    _status(SKILL_NAMES[skill]+"!")
    match skill:
        0:
            _act("1H_Melee_Attack_Slice_Horizontal",0.5)
            _shot(forward,"slash",color,damage,true)
        1:
            _act("Unarmed_Melee_Attack_Punch_A",0.6)
            for i in range(4):
                _burst(player.position+forward*(1.0+i*0.35)+side*(0.35 if i%2==0 else -0.35),color,6,0.6)
            _damage_area(player.position+forward*1.8,2.4,damage)
        2:
            _act("Spellcast_Raise",0.6)
            var holder := _temp(feet,1.1)
            for i in range(6):
                var p := forward*(1.5+i*1.3)
                var spike := _cone(holder,p+Vector3(0,-1.0,0),0.45,0.0,1.9,color)
                _rise(holder,spike,1.8,i*0.07)
                _damage_area(player.position+p,1.3,damage)
        3:
            _act("Spellcast_Shoot",0.5)
            _shot(forward,"fire",color,damage,false)
        4:
            _act("Spellcast_Shoot",0.6)
            for i in range(3):
                _shot(forward,"water",color,1,false,i*0.12)
        5:
            _act("Unarmed_Melee_Attack_Kick",0.7)
            var holder := _temp(feet,0.5)
            for i in range(4):
                var base := forward*(1.3+i*1.1)+side*((i%2)-0.5)*1.4
                for k in range(5):
                    var bolt := _box(holder,base+Vector3((k%2)*0.35-0.17,0.4+k*0.6,0),Vector3(0.14,0.8,0.14),color)
                    bolt.material_override = _paint(color,3.0)
                    bolt.rotation.z = 0.5 if k%2==0 else -0.5
            _damage_area(player.position+forward*3.0,3.2,damage)
        6:
            _act("Throw",0.6)
            _shot(forward,"spear",color,damage,true)
        7:
            _act("2H_Melee_Attack_Spin",0.8)
            var ring := _temp(player.position,1.0)
            for i in range(14):
                var a := TAU*i/14.0
                _cone(ring,Vector3(cos(a)*3.0,-0.2,sin(a)*3.0),0.35,0.0,1.3,color,2.5)
            var tween := ring.create_tween()
            tween.tween_property(ring,"rotation:y",TAU*2.0,0.95)
            _damage_area(player.position,4.5,damage)
        8:
            _act("1H_Melee_Attack_Slice_Diagonal",0.6)
            for i in range(3):
                _shot(forward.rotated(Vector3.UP,(i-1)*0.28),"slash",color,3,true,i*0.08)
        9:
            _act("2H_Melee_Attack_Chop",0.8)
            var holder := _temp(feet,0.8)
            for i in range(16):
                var a := TAU*i/16.0
                var r := 2.2+(i%3)*1.2
                var stone := _sphere(holder,Vector3(cos(a)*r,-0.4,sin(a)*r),0.35+(i%2)*0.2,color)
                var tween := stone.create_tween()
                tween.tween_property(stone,"position:y",1.8+(i%3)*0.4,0.25)
                tween.tween_property(stone,"position:y",0.0,0.3)
            _damage_area(player.position,5.5,damage)


# =========================================================
# QUEST
# =========================================================

func _quest_type() -> String:
    return "" if quest_index>=QUESTS.size() else QUESTS[quest_index].type


func _quest_done() -> bool:
    return quest_index<QUESTS.size() and quest_accepted and quest_progress>=QUESTS[quest_index].need


func _setup_quest() -> void:
    for item in quest_items:
        item.queue_free()
    quest_items.clear()
    if chest_node!=null:
        chest_node.queue_free()
        chest_node = null
    var done := quest_index>=QUESTS.size()
    if not done and QUESTS[quest_index].type=="item" and quest_accepted:
        var q: Dictionary = QUESTS[quest_index]
        for i in range(q.items.size()):
            var node := Node3D.new()
            node.position = q.items[i]
            node.visible = not i in collected
            add_child(node)
            _sphere(node,Vector3(0,0.4,0),0.3,q.color,0.8)
            _cone(node,Vector3(0,0.12,0),0.3,0.4,0.22,Color(0.45,0.28,0.12))
            var star := _sign(node,Vector3(0,1.2,0),"✦",60)
            star.modulate = Color(1.0,0.9,0.4)
            quest_items.append(node)
    # obor hanya menyala sesuai kemajuan
    var lit := quest_index>3 or (quest_index==3 and _quest_done())
    torch_step = 3 if lit else 0
    for flame in torch_flames:
        flame.visible = lit
    boss_state = 3 if _quest_type()=="climb" and _quest_done() else 0
    _reset_guardian()
    if _quest_done() or _quest_type()=="climb":
        _show_chest()
    _quest_changed()


func _show_chest() -> void:
    if chest_node!=null:
        return
    var skill := quest_index
    chest_node = Node3D.new()
    chest_node.position = QUESTS[quest_index].chest
    add_child(chest_node)
    _box(chest_node,Vector3(0,0.4,0),Vector3(1.4,0.7,0.9),Color(0.40,0.20,0.07))
    var lid := _cone(chest_node,Vector3(0,0.75,0),0.45,0.45,1.4,Color(0.5,0.27,0.1))
    lid.rotation.z = PI/2.0
    for x in [-0.55,0.55]:
        _box(chest_node,Vector3(x,0.55,0),Vector3(0.12,1.0,0.98),Color(0.95,0.72,0.15))
    var egg := _sphere(chest_node,Vector3(0,1.7,0),0.28,SKILL_COLORS[skill],1.5)
    egg.scale.y = 1.35


func _quest_changed() -> void:
    if _quest_done():
        _show_chest()
    if quest_label==null:
        return
    if quest_index>=QUESTS.size():
        quest_label.text = "Pulau pertama selesai! Pulau berikutnya segera hadir."
        return
    var q: Dictionary = QUESTS[quest_index]
    var head := "Quest %d/%d: " % [quest_index+1,QUESTS.size()]
    if not quest_accepted:
        quest_label.text = head+("daki ke puncak gunung" if q.type=="climb" else "temui "+NPC_NAMES[q.npc])
    elif _quest_done():
        quest_label.text = head+("buka peti di puncak!" if q.type=="climb" else "cari peti telur yang muncul!")
    else:
        quest_label.text = head+"%s (%d/%d)" % [q.title,quest_progress,q.need]


func _check_quest(_delta: float) -> void:
    if quest_index>=QUESTS.size() or _quest_done():
        return
    var on_summit := player.position.y>MOUNTAIN_HEIGHT and player.is_on_floor() and _distance(player.position,MOUNTAIN_CENTER)<SUMMIT_RADIUS
    if on_summit and _quest_type()=="climb" and boss_state==0:
        # masuk area puncak: misi otomatis diterima, monster muncul
        quest_accepted = true
        _quest_changed()
        _save_progress()
        _spawn_guardian()
    if not quest_accepted:
        return
    if _quest_type()=="item":
        for i in range(quest_items.size()):
            if quest_items[i].visible and player.position.distance_to(quest_items[i].position+Vector3(0,0.8,0))<1.7:
                quest_items[i].visible = false
                collected.append(i)
                quest_progress += 1
                _status("Barang ditemukan!")
                _save_progress()
                _quest_changed()


func _near_npc() -> int:
    if on_island:
        for i in range(npcs.size()):
            if _distance(player.position,npcs[i].node.position)<3.0:
                return i
    return -1


func _near_paper() -> int:
    if on_island:
        for i in range(PAPERS.size()):
            if player.position.distance_to(PAPERS[i].pos+Vector3(0,0.8,0))<2.4:
                return i
    return -1


func _talk() -> void:
    var npc := _near_npc()
    if npc<0:
        var paper := _near_paper()
        if paper>=0:
            if not paper in papers_read:
                papers_read.append(paper)
                _save_progress()
            _show_paper(PAPERS[paper].title,PAPERS[paper].text)
        return
    if quest_index>=QUESTS.size():
        _show_paper(NPC_NAMES[npc],"Kamu hebat! Semua jurus pulau ini sudah kamu kuasai.")
        return
    var q: Dictionary = QUESTS[quest_index]
    if q.npc!=npc:
        _show_paper(NPC_NAMES[npc],"Sepertinya %s sedang membutuhkanmu." % NPC_NAMES[q.npc])
    elif _quest_done():
        _show_paper(NPC_NAMES[npc],"Hebat! Peti telur sudah muncul, carilah di sekitar pulau.\n\nPetunjuk: "+_direction(q.chest))
    else:
        var first := not quest_accepted
        quest_accepted = true
        if first:
            _setup_quest()
            _save_progress()
        _show_paper(q.title,"%s:\n%s" % [NPC_NAMES[npc],q.text])


func _direction(p: Vector3) -> String:
    if p.y>10.0:
        return "di puncak gunung."
    if p.z<-60.0:
        return "di sekitar belakang gunung."
    if p.x>50.0:
        return "di sisi timur pulau."
    if p.x< -50.0:
        return "di sisi barat pulau."
    return "dekat bagian tengah atau dermaga."


func _near_torch() -> int:
    if not on_island or not quest_accepted or _quest_type()!="torch" or _quest_done():
        return -1
    for i in range(torch_points.size()):
        if not torch_flames[i].visible and _distance(player.position,torch_points[i])<1.9:
            return i
    return -1


func _near_chest() -> bool:
    return on_island and chest_node!=null and player.position.distance_to(chest_node.position+Vector3(0,0.8,0))<3.0


func _open_chest() -> void:
    var torch := _near_torch()
    if torch>=0:
        if torch!=TORCH_ORDER[torch_step]:
            torch_step = 0
            for flame in torch_flames:
                flame.visible = false
            quest_progress = 0
            _status("Urutan salah! Semua obor padam.")
        else:
            torch_flames[torch].visible = true
            torch_step += 1
            quest_progress = torch_step
            _status("Obor menyala!")
        _quest_changed()
        return
    if not _near_chest():
        return
    if not _quest_done():
        _status("Peti terkunci! Kalahkan Penjaga Puncak dulu.")
        _spawn_guardian()
        return
    var skill := quest_index
    skills_owned = skill+1
    var empty := slots.find(-1)
    if empty>=0:
        slots[empty] = skill
    var bonus := ""
    if skill==2:
        weapons_owned.append(1)
        weapon = 1
        bonus = "\nSenjata baru: Pedang Besi"
    if skill==4:
        armors_owned.append(1)
        armor = 1
        bonus = "\nArmor baru: Rompi Kulit"
    if skill==8:
        armors_owned.append(2)
        armor = 2
        bonus = "\nArmor baru: Baju Besi"
    _burst(chest_node.position+Vector3(0,1.5,0),SKILL_COLORS[skill],18,2.5)
    quest_index += 1
    quest_accepted = false
    quest_progress = 0
    collected.clear()
    _add_exp(50 if skill<5 else 100)
    _setup_quest()
    _update_inventory()
    _save_progress()
    var tier := "Common" if skill<5 else "Uncommon"
    _show_paper("Telur %s!" % tier,"Jurus baru: %s\n%s%s" % [SKILL_NAMES[skill],SKILL_INFO[skill],bonus])


# =========================================================
# GERAK KAPAL DAN KAMERA
# =========================================================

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
    camera.far = 700.0
    camera.near = 0.25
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
                for i in range(slot_buttons.size()):
                    if slot_buttons[i].visible and slot_buttons[i].get_global_rect().has_point(event.position):
                        _use_slot(i)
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
                for i in range(slot_buttons.size()):
                    if slot_buttons[i].get_global_rect().has_point(event.position):
                        _use_slot(i)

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
# TAMPILAN MODERN
# =========================================================

func _box_style(color: Color,radius: int,border := Color(0,0,0,0)) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(radius)
    if border.a>0.0:
        s.border_color = border
        s.set_border_width_all(2)
    s.shadow_color = Color(0,0,0,0.35)
    s.shadow_size = 5
    s.shadow_offset = Vector2(0,3)
    return s


func _skin(b: Button,color: Color,radius: int,border: Color) -> void:
    b.add_theme_stylebox_override("normal",_box_style(color,radius,border))
    b.add_theme_stylebox_override("hover",_box_style(color,radius,border))
    b.add_theme_stylebox_override("pressed",_box_style(color.lightened(0.25),radius,Color.WHITE))
    b.add_theme_stylebox_override("disabled",_box_style(Color(0.1,0.12,0.18,0.8),radius,Color(1,1,1,0.15)))
    b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    b.add_theme_color_override("font_color",Color.WHITE)


func _button(label_text: String,button_size: Vector2,parent: Control = null) -> Button:
    var b := Button.new()
    b.text = label_text
    b.size = button_size
    b.add_theme_font_size_override("font_size",18)
    _skin(b,Color(0.09,0.11,0.24,0.82),22,Color(0.55,0.75,1.0,0.7))
    if parent==null:
        parent = ui
    parent.add_child(b)
    return b


func _round_button(symbol: String,color: Color,diameter: float) -> Button:
    var b := Button.new()
    b.text = symbol
    b.size = Vector2(diameter,diameter)
    b.add_theme_font_size_override("font_size",30)
    _skin(b,color,int(diameter/2.0),Color(1,1,1,0.65))
    ui.add_child(b)
    return b


func _label(parent: Node,text_value: String,pos: Vector2,size := 18) -> Label:
    var l := Label.new()
    l.text = text_value
    l.position = pos
    l.add_theme_font_size_override("font_size",size)
    l.add_theme_color_override("font_outline_color",Color(0,0,0,0.7))
    l.add_theme_constant_override("outline_size",4)
    parent.add_child(l)
    return l


func _meter(parent: Node,pos: Vector2,size: Vector2,color: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.position = pos
    bar.size = size
    bar.show_percentage = false
    bar.add_theme_stylebox_override("background",_box_style(Color(0.05,0.07,0.12,0.8),9))
    bar.add_theme_stylebox_override("fill",_box_style(color,9))
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(bar)
    return bar


func _window(title: String,size: Vector2) -> Panel:
    var panel := Panel.new()
    panel.size = size
    panel.visible = false
    panel.add_theme_stylebox_override("panel",_box_style(Color(0.07,0.08,0.17,0.97),26,Color(0.55,0.75,1.0,0.8)))
    ui.add_child(panel)
    _label(panel,title,Vector2(26,16),26)
    return panel


func _ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)
    ui.draw.connect(_draw_joystick)

    status_label = _label(ui,"",Vector2(20,12),22)
    hp_bar = _meter(ui,Vector2(20,50),Vector2(250,22),Color(0.9,0.22,0.3))
    hp_label = _label(ui,"",Vector2(30,49),15)
    quest_label = _label(ui,"",Vector2(20,80),18)
    quest_label.add_theme_color_override("font_color",Color(1.0,0.9,0.5))
    inventory_label = _label(ui,"",Vector2(20,108),16)
    speed_label = _label(ui,"Kecepatan: 0",Vector2(20,136),16)

    board_button = _button("TURUN KAPAL",Vector2(180,62))
    board_button.pressed.connect(_toggle_player)
    chest_button = _button("BUKA PETI",Vector2(190,62))
    chest_button.pressed.connect(_open_chest)
    talk_button = _button("BICARA",Vector2(150,62))
    talk_button.pressed.connect(_talk)

    run_button = _round_button("»",Color(0.12,0.55,0.38,0.85),68)
    walk_button = _round_button("♟",Color(0.22,0.35,0.65,0.85),62)
    jump_button = _round_button("↑",Color(0.14,0.42,0.72,0.88),82)
    attack_button = _round_button("⚔",Color(0.72,0.2,0.25,0.9),88)
    for i in range(3):
        slot_buttons.append(_round_button("+",Color(0.25,0.16,0.45,0.9),76))
        slot_buttons[i].add_theme_font_size_override("font_size",14)
    for b in [run_button,walk_button,jump_button,attack_button]+slot_buttons:
        b.mouse_filter = Control.MOUSE_FILTER_IGNORE
        b.visible = false

    bag_button = _button("TAS",Vector2(110,55))
    bag_button.pressed.connect(_toggle_bag)
    skills_button = _button("JURUS",Vector2(110,55))
    skills_button.pressed.connect(_toggle_skills)
    _create_profile()
    _create_bag()
    _create_skills()
    _create_paper()

    _update_inventory()
    _update_mode_buttons()
    _update_slots()
    _quest_changed()
    last_screen = get_viewport().get_visible_rect().size
    _layout_ui()


func _layout_ui() -> void:
    var screen := get_viewport().get_visible_rect().size
    var w := screen.x
    var h := screen.y
    bag_button.position = Vector2(w-125,20)
    profile_button.position = Vector2(w-245,20)
    skills_button.position = Vector2(w-365,20)
    jump_button.position = Vector2(w-100,h-100)
    run_button.position = Vector2(w-182,h-84)
    walk_button.position = Vector2(w-175,h-154)
    attack_button.position = Vector2(w-282,h-110)
    slot_buttons[0].position = Vector2(w-375,h-92)
    slot_buttons[1].position = Vector2(w-350,h-182)
    slot_buttons[2].position = Vector2(w-265,h-202)
    board_button.position = Vector2(w-200,h-240)
    chest_button.position = Vector2(w-210,h-310)
    talk_button.position = Vector2(w-170,h-380)
    for panel in [bag_panel,skill_panel,paper_panel,profile_panel]:
        panel.position = (screen-panel.size)*0.5


func _draw_joystick() -> void:
    if bag_open or profile_open:
        return
    var center := Vector2(120,ui.size.y-120)
    if joy_touch!=-1:
        center = joy_center
    ui.draw_circle(center,78,Color(0.07,0.09,0.2,0.45))
    ui.draw_arc(center,78,0,TAU,64,Color(0.55,0.75,1.0,0.8),2.5,true)
    ui.draw_circle(center+joystick*75,34,Color(1,1,1,0.25))
    ui.draw_circle(center+joystick*75,28,Color(0.45,0.7,1.0,0.95))


func _touch_button(p: Vector2) -> bool:
    for b in [board_button,chest_button,talk_button,run_button,walk_button,jump_button,attack_button,bag_button,profile_button,skills_button]+slot_buttons:
        if b.visible and b.get_global_rect().has_point(p):
            return true
    return false


func _interactions() -> void:
    if board_button==null:
        return
    if on_island:
        board_button.text = "NAIK KAPAL"
        board_button.visible = _distance(player.global_position,ship.global_position)<7.0
    else:
        board_button.text = "TURUN KAPAL"
        board_button.visible = _distance(ship.global_position,DOCK_POINT)<9.0
    for b in [run_button,walk_button,jump_button,attack_button]+slot_buttons:
        b.visible = on_island
    var torch := _near_torch()>=0
    chest_button.text = "NYALAKAN OBOR" if torch else "BUKA PETI"
    chest_button.visible = torch or _near_chest()
    var npc := _near_npc()>=0
    talk_button.text = "BICARA" if npc else "BACA"
    talk_button.visible = npc or _near_paper()>=0
    speed_label.visible = not on_island
    hp_bar.value = hp
    hp_label.text = "Nyawa %d / 100" % int(hp)
    for i in range(npcs.size()):
        npcs[i].mark.visible = quest_index<QUESTS.size() and QUESTS[quest_index].npc==i and not quest_accepted
    _update_slots()


func _update_slots() -> void:
    for i in range(slot_buttons.size()):
        var skill: int = slots[i]
        var b := slot_buttons[i]
        if skill<0:
            b.text = "+"
        elif cooldowns[i]>0.0:
            b.text = "%d" % int(ceil(cooldowns[i]))
        else:
            b.text = SKILL_NAMES[skill].replace(" ","\n")
        b.modulate = Color.WHITE if skill<0 else Color.WHITE.lerp(SKILL_COLORS[skill],0.45)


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
        _status("Temui Pak Nelayan di dermaga!" if quest_index==0 else "Selamat datang kembali!")
    else:
        ship_speed = 0.0
        _status("Kamu kembali ke kapal.")


func _update_inventory() -> void:
    if inventory_label!=null:
        inventory_label.text = "Telur: %d / 10" % skills_owned


func _status(message: String) -> void:
    if status_label!=null:
        status_label.text = message


# ---------- jendela ----------

func _set_window(panel: Panel) -> void:
    for p in [bag_panel,skill_panel,paper_panel]:
        p.visible = p==panel
    bag_open = panel!=null
    joystick = Vector2.ZERO
    joy_touch = -1
    camera_touches.clear()
    jump_requested = false
    jump_buffer = 0.0


func _toggle_bag() -> void:
    if profile_open:
        return
    _set_window(null if bag_panel.visible else bag_panel)
    _update_bag()


func _toggle_skills() -> void:
    if profile_open:
        return
    _set_window(null if skill_panel.visible else skill_panel)
    _update_skills()


func _show_paper(title: String,text_value: String) -> void:
    if profile_open:
        return
    paper_title.text = title
    paper_text.text = text_value
    _set_window(paper_panel)


func _create_paper() -> void:
    paper_panel = _window("",Vector2(560,330))
    paper_panel.add_theme_stylebox_override("panel",_box_style(Color(0.95,0.89,0.70),20,Color(0.55,0.38,0.18)))
    paper_title = _label(paper_panel,"",Vector2(30,20),28)
    paper_text = _label(paper_panel,"",Vector2(30,80),20)
    paper_text.size = Vector2(500,170)
    paper_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    for l in [paper_title,paper_text]:
        l.add_theme_color_override("font_color",Color(0.22,0.13,0.05))
        l.add_theme_constant_override("outline_size",0)
    var close := _button("TUTUP",Vector2(200,52),paper_panel)
    close.position = Vector2(180,260)
    close.pressed.connect(func(): _set_window(null))


func _create_bag() -> void:
    bag_panel = _window("TAS",Vector2(640,440))
    var names := ["TELUR","SENJATA","ARMOR","INFORMASI"]
    for i in range(4):
        var tab := _button(names[i],Vector2(140,46),bag_panel)
        tab.position = Vector2(24+i*150,62)
        tab.pressed.connect(func():
            bag_tab = i
            _update_bag())
    var scroll := ScrollContainer.new()
    scroll.position = Vector2(24,122)
    scroll.size = Vector2(592,240)
    bag_panel.add_child(scroll)
    bag_list = VBoxContainer.new()
    bag_list.custom_minimum_size = Vector2(580,0)
    scroll.add_child(bag_list)
    var close := _button("TUTUP TAS",Vector2(220,52),bag_panel)
    close.position = Vector2(210,375)
    close.pressed.connect(_toggle_bag)


func _row(text_value: String,action: Callable = Callable()) -> void:
    var b := Button.new()
    b.text = text_value
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    b.custom_minimum_size = Vector2(575,48)
    _skin(b,Color(0.13,0.16,0.32,0.95),14,Color(0.55,0.75,1.0,0.35))
    if action.is_valid():
        b.pressed.connect(action)
    bag_list.add_child(b)


func _equip(is_weapon: bool,index: int) -> void:
    if is_weapon:
        weapon = index
    else:
        armor = index
    _save_progress()
    _update_bag()


func _update_bag() -> void:
    if bag_list==null:
        return
    for child in bag_list.get_children():
        bag_list.remove_child(child)
        child.queue_free()
    if bag_tab==0:
        for i in range(skills_owned):
            _row("  Telur %s  •  %s" % ["Common" if i<5 else "Uncommon",SKILL_NAMES[i]])
        if skills_owned==0:
            _row("  Belum ada telur. Selesaikan quest!")
    elif bag_tab==1:
        for i in weapons_owned:
            _row("  %s  (serangan %d)  %s" % [WEAPONS[i],WEAPON_POWER[i],"✔ dipakai" if weapon==i else "— tekan untuk pakai"],_equip.bind(true,i))
    elif bag_tab==2:
        for i in armors_owned:
            _row("  %s  (luka %d)  %s" % [ARMORS[i],ARMOR_DAMAGE[i],"✔ dipakai" if armor==i else "— tekan untuk pakai"],_equip.bind(false,i))
    else:
        for i in papers_read:
            _row("  Kertas: "+PAPERS[i].title,_show_paper.bind(PAPERS[i].title,PAPERS[i].text))
        if papers_read.is_empty():
            _row("  Belum ada catatan. Cari kertas di pulau.")


func _create_skills() -> void:
    skill_panel = _window("JURUS",Vector2(720,480))
    _label(skill_panel,"1. Pilih slot    2. Pilih jurus",Vector2(150,24),16)
    for i in range(3):
        var pick := _button("",Vector2(216,48),skill_panel)
        pick.position = Vector2(24+i*228,60)
        pick.pressed.connect(func():
            picked_slot = i
            _update_skills())
        slot_picks.append(pick)
    for i in range(10):
        var card := _button("",Vector2(330,48),skill_panel)
        card.position = Vector2(24+int(i/5)*342,126+(i%5)*56)
        card.add_theme_font_size_override("font_size",16)
        card.pressed.connect(_assign.bind(i))
        skill_cards.append(card)
    var close := _button("TUTUP",Vector2(200,50),skill_panel)
    close.position = Vector2(260,416)
    close.pressed.connect(_toggle_skills)


func _assign(skill: int) -> void:
    var old := slots.find(skill)
    if old>=0:
        slots[old] = slots[picked_slot]
    slots[picked_slot] = skill
    _update_skills()
    _save_progress()


func _update_skills() -> void:
    for i in range(3):
        var name_text: String = "kosong" if slots[i]<0 else SKILL_NAMES[slots[i]]
        slot_picks[i].text = "%sSlot %d: %s" % ["▶️ " if i==picked_slot else "",i+1,name_text]
    for i in range(10):
        var card := skill_cards[i]
        var owned := i<skills_owned
        card.disabled = not owned
        card.text = "%s • %s" % [SKILL_NAMES[i],SKILL_INFO[i]] if owned else "Terkunci (%s)" % ("Common" if i<5 else "Uncommon")
        card.add_theme_color_override("font_color",SKILL_COLORS[i])


# ---------- profil ----------

func _portrait() -> TextureRect:
    var view := SubViewport.new()
    view.size = Vector2i(360,520)
    view.own_world_3d = true
    view.transparent_bg = true
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    profile_panel.add_child(view)
    var stand := Node3D.new()
    stand.position.y = 0.8
    stand.rotation.y = PI-0.25
    view.add_child(stand)
    _actor(stand,"Rogue",["Rogue_Cape"],["tas"])
    var cam := Camera3D.new()
    cam.position = Vector3(0,1.0,3.0)
    cam.fov = 40.0
    view.add_child(cam)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-30,20,0)
    view.add_child(light)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.7,0.75,0.9)
    env.environment = e
    view.add_child(env)
    var picture := TextureRect.new()
    picture.texture = view.get_texture()
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    return picture


func _create_profile() -> void:
    profile_button = _button("PROFIL",Vector2(110,55))
    profile_button.pressed.connect(_toggle_profile)
    profile_panel = _window("",Vector2(600,370))
    var card := Panel.new()
    card.position = Vector2(20,20)
    card.size = Vector2(200,330)
    card.add_theme_stylebox_override("panel",_box_style(Color(0.24,0.20,0.48),20,Color(0.9,0.75,0.35)))
    profile_panel.add_child(card)
    var picture := _portrait()
    picture.position = Vector2(5,10)
    picture.size = Vector2(190,310)
    card.add_child(picture)
    _label(profile_panel,"PROFIL PETUALANG",Vector2(240,20),24)
    profile_name_input = LineEdit.new()
    profile_name_input.position = Vector2(240,65)
    profile_name_input.size = Vector2(340,45)
    profile_name_input.max_length = 20
    profile_name_input.placeholder_text = "Masukkan nama"
    profile_panel.add_child(profile_name_input)
    exp_bar = _meter(profile_panel,Vector2(240,125),Vector2(340,20),Color(0.3,0.85,0.6))
    profile_info = _label(profile_panel,"",Vector2(240,155),18)
    var save := _button("SIMPAN NAMA",Vector2(165,50),profile_panel)
    save.position = Vector2(240,295)
    save.pressed.connect(_save_profile_name)
    var close := _button("TUTUP",Vector2(165,50),profile_panel)
    close.position = Vector2(415,295)
    close.pressed.connect(_toggle_profile)


func _refresh_profile() -> void:
    if profile_info==null:
        return
    exp_bar.max_value = player_level*100
    exp_bar.value = player_exp
    profile_info.text = "Level %d    EXP %d / %d\nNyawa %d / 100\nTelur %d / 10\nSenjata: %s\nArmor: %s" % [player_level,player_exp,player_level*100,int(hp),skills_owned,WEAPONS[weapon],ARMORS[armor]]


# ---------- simpan ----------

func _save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("profile","name",player_name)
    cfg.set_value("profile","level",player_level)
    cfg.set_value("profile","exp",player_exp)
    var data := {"quest":quest_index,"accepted":quest_accepted,"progress":quest_progress if _quest_type()!="torch" or _quest_done() else 0,"collected":collected,"skills":skills_owned,"slots":slots,"weapons":weapons_owned,"armors":armors_owned,"weapon":weapon,"armor":armor,"papers":papers_read}
    cfg.set_value("game","data",data)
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
    var d: Dictionary = cfg.get_value("game","data",{})
    quest_index = clampi(int(d.get("quest",0)),0,QUESTS.size())
    quest_accepted = bool(d.get("accepted",false))
    quest_progress = int(d.get("progress",0))
    collected = d.get("collected",[])
    skills_owned = clampi(int(d.get("skills",0)),0,10)
    slots = d.get("slots",[-1,-1,-1])
    weapons_owned = d.get("weapons",[0])
    armors_owned = d.get("armors",[0])
    weapon = int(d.get("weapon",0))
    armor = int(d.get("armor",0))
    papers_read = d.get("papers",[])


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


func _distance(a: Vector3,b: Vector3) -> float:
    return Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))