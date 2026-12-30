extends "res://scripts/main.gd"

const SIMPAN_GRAFIK = "user://grafik.cfg"
const RUMAH_MASUK = [Vector3(-20,0.6,21), Vector3(-20,0.6,53), Vector3(-20,0.6,85)]
const SLOT = ["Helm","Baju","Sarung Tangan","Celana","Sepatu"]
const ALAT = {"Helm Kulit":0, "Jubah Pelindung":1, "Sarung Kulit":2, "Celana Kulit":3, "Sepatu Kulit":4}
const BENTUK = [
	[[1,8],[1,5],[3,2],[7,2],[9,5],[9,8],[7,8],[7,6],[3,6],[3,8]],
	[[3,1],[7,1],[10,4],[8,5],[7,4],[7,9],[3,9],[3,4],[2,5],[0,4]],
	[[3,9],[2,4],[3,3],[4,5],[4,1],[8,1],[8,9]],
	[[2,1],[8,1],[9,9],[6,9],[5,4],[4,9],[1,9]],
	[[3,1],[6,1],[6,6],[9,7],[9,9],[3,9]]]

var bahan_laut: ShaderMaterial
var waktu_laut := 0.0
var atap: Array = []
var tas: Panel
var rak: GridContainer
var info_tas: Label
var buang: Button
var slot_btn: Array[Button] = []
var pakai := ["","","","",""]
var kertas: Array = []
var diberi: Array = []
var dipilih := ""
var balon: PanelContainer
var balon_teks: Label
var balon_sisa := 0.0
var balon_ke := 0
var kartu_nama: Label
var kartu_exp: ProgressBar

# ---------- Persiapan ----------
func _ready() -> void:
	super._ready()
	var cfg := ConfigFile.new()
	if cfg.load(SIMPAN_GRAFIK) == OK:
		pakai = cfg.get_value("g","pakai",pakai)
		kertas = cfg.get_value("g","kertas",[])
		diberi = cfg.get_value("g","diberi",[])
	_buat_tas()
	_buat_balon()
	_buat_kristal()
	bag_button.text = ""
	bag_button.size = Vector2(70,70)
	bag_button.draw.connect(_ikon_tas)
	for i in range(2):
		if eggs_found[i]:
			_hadiah(i)
	_refresh_profile()
	_layout_ui()

func _process(delta: float) -> void:
	super._process(delta)
	waktu_laut += delta
	bahan_laut.set_shader_parameter("waktu", waktu_laut)
	for a in atap:
		var d: Vector3 = player.position - a[1]
		a[0].visible = not (on_island and absf(d.x) < 3.5 and absf(d.z) < 3.0)
	if balon != null and balon_sisa > 0.0:
		balon_sisa -= delta
		var kepala: Vector3 = guides[balon_ke].node.global_position + Vector3.UP * 1.3
		balon.visible = balon_sisa > 0.0 and on_island and not bag_open and not camera.is_position_behind(kepala)
		balon.position = camera.unproject_position(kepala) - Vector2(balon.size.x * 0.5, balon.size.y + 16)
		for c in guides[balon_ke].node.get_children():
			if c is Label3D:
				c.visible = balon_sisa <= 0.0

# ---------- Langit senja dan laut ----------
func _world() -> void:
	var langit := ProceduralSkyMaterial.new()
	langit.sky_top_color = Color(0.08,0.06,0.22)
	langit.sky_horizon_color = Color(0.95,0.42,0.28)
	langit.ground_horizon_color = Color(0.55,0.25,0.3)
	langit.ground_bottom_color = Color(0.04,0.04,0.12)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = langit
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45,0.45,0.75)
	e.ambient_light_energy = 0.75
	e.glow_enabled = true
	var env := WorldEnvironment.new()
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-18,-60,0)
	sun.light_color = Color(1.0,0.55,0.3)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	add_child(sun)
	var titik := SphereMesh.new()
	titik.radius = 0.7
	titik.height = 1.4
	titik.radial_segments = 4
	titik.rings = 2
	var putih := _mat(Color.WHITE)
	putih.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	titik.material = putih
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = titik
	mm.instance_count = 180
	for i in range(180):
		var p := Vector3(randf_range(-1,1),randf_range(0.2,1),randf_range(-1,1)).normalized() * 600.0
		mm.set_instance_transform(i,Transform3D(Basis(),p))
	var bintang := MultiMeshInstance3D.new()
	bintang.name = "Bintang"
	bintang.multimesh = mm
	add_child(bintang)
	var laut := MeshInstance3D.new()
	var bidang := PlaneMesh.new()
	bidang.size = Vector2(900,900)
	bidang.subdivide_width = 160
	bidang.subdivide_depth = 160
	laut.mesh = bidang
	laut.position.y = -0.4
	bahan_laut = ShaderMaterial.new()
	bahan_laut.shader = load("res://scripts/ombak.gdshader")
	laut.material_override = bahan_laut
	add_child(laut)

func _move_ship(delta: float) -> void:
	super._move_ship(delta)
	var y := 0.0
	for g in [[Vector2(1,0.2),0.20,48.0],[Vector2(0.7,0.7),0.12,30.0],[Vector2(-0.3,1),0.08,24.0]]:
		var k: float = TAU / g[2]
		var arah: Vector2 = g[0].normalized()
		y += g[1] * sin(k * (arah.dot(Vector2(ship.position.x,ship.position.z)) - sqrt(9.8/k) * waktu_laut))
	ship.position.y = y - 0.35

# ---------- Alam low-poly ----------
func _kerucut(induk: Node3D, pos: Vector3, bawah: float, atas: float, tinggi: float, warna: Color) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = bawah
	m.top_radius = atas
	m.height = tinggi
	m.radial_segments = 6
	m.rings = 1
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = pos
	if not materials.has(warna):
		materials[warna] = _mat(warna)
	n.material_override = materials[warna]
	induk.add_child(n)

func _tree(parent: Node3D, p: Vector3, scale_value: float) -> void:
	var t := Node3D.new()
	t.position = p
	t.scale = Vector3.ONE * scale_value
	t.rotation.y = p.x
	parent.add_child(t)
	_solid(t,Vector3(0,1.1,0),Vector3(0.5,2.2,0.5),Color(0.3,0.17,0.1))
	for i in range(3):
		_kerucut(t,Vector3(0,2.4+i*1.0,0),1.8-i*0.4,0.0,1.8,Color(0.08,0.28+i*0.07,0.2))

func _mountain_vertex(st: SurfaceTool, r: float, a: float) -> void:
	var x := MOUNTAIN_CENTER.x + sin(a) * r
	var z := MOUNTAIN_CENTER.z + cos(a) * r
	var y := _ground_height(x,z)
	var warna := Color(0.2,0.42,0.22).lerp(Color(0.45,0.36,0.42),smoothstep(7.0,19.0,y))
	st.set_smooth_group(-1)
	st.set_color(warna.darkened(absf(sin(x*0.7)*cos(z*0.6))*0.2))
	st.add_vertex(Vector3(x,y,z))

func _rumput() -> void:
	super._rumput()
	for c in get_children():
		if c is MultiMeshInstance3D and c.name != "Bintang":
			for i in range(c.multimesh.instance_count):
				c.multimesh.set_instance_color(i,c.multimesh.get_instance_color(i).darkened(0.4))

# ---------- Cahaya ----------
func _nyala(induk: Node3D, pos: Vector3, warna: Color, energi: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = warna
	l.light_energy = energi
	l.omni_range = 7.0
	induk.add_child(l)

func _obor(p: Vector3) -> void:
	super._obor(p)
	_nyala(self,p+Vector3(0,2.1,0),Color(1.0,0.55,0.2),1.2)

func _buat_kristal() -> void:
	for p in [Vector3(-9,0.6,135),Vector3(10,0.6,90),Vector3(-9,0.6,45),Vector3(10,0.6,5),Vector3(-12,0.6,-12),Vector3(7,22.6,-68)]:
		_kerucut(self,p+Vector3(0,0.6,0),0.45,0.0,1.2,Color(0.45,0.9,1.0))
		var m := _mat(Color(0.4,0.8,1.0))
		m.emission_enabled = true
		m.emission = Color(0.3,0.7,1.0)
		m.emission_energy_multiplier = 1.8
		(get_child(get_child_count()-1) as MeshInstance3D).material_override = m
		_nyala(self,p+Vector3(0,1.4,0),Color(0.4,0.7,1.0),0.9)

# ---------- Peti dan telur bercahaya ----------
func _chests() -> void:
	super._chests()
	for i in range(2):
		var c := chests[i]
		_sphere(c,Vector3(0,1.6,0),0.35,EGG_COLORS[i])
		var telur := c.get_child(c.get_child_count()-1) as MeshInstance3D
		telur.scale.y = 1.35
		var m := telur.material_override as StandardMaterial3D
		m.emission_enabled = true
		m.emission = EGG_COLORS[i]
		m.emission_energy_multiplier = 1.0 + i * 0.8
		_nyala(c,Vector3(0,2,0),EGG_COLORS[i],1.0 + i * 0.8)
		_asap(c.position+Vector3(0,1.4,0),EGG_COLORS[i],0.5)
		var percik := get_child(get_child_count()-1) as CPUParticles3D
		percik.amount = 8 + i * 14
		percik.reparent(c)

func _open_chest() -> void:
	var i := _near_chest()
	super._open_chest()
	if i >= 0:
		_hadiah(i)
		_status("Peti berisi telur dan kertas petunjuk. Cek TAS.")

func _hadiah(i: int) -> void:
	if i in diberi:
		return
	diberi.append(i)
	kertas.append(["Petunjuk: ke arah matahari terbenam, cari pulau berikutnya.","Petunjuk: di balik kabut utara, pulau kedua menunggu."][i])
	for barang in [["Helm Kulit","Sepatu Kulit"],["Sarung Kulit","Celana Kulit"]][i]:
		if not barang in owned:
			owned.append(barang)
	var lama := ConfigFile.new()
	lama.set_value("tas","barang",owned)
	lama.save(ITEMS_SAVE)
	_simpan_grafik()
	_update_bag()

func _simpan_grafik() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("g","pakai",pakai)
	cfg.set_value("g","kertas",kertas)
	cfg.set_value("g","diberi",diberi)
	cfg.save(SIMPAN_GRAFIK)

# ---------- Rumah yang bisa dimasuki ----------
func _house(p: Vector3, turn: float, wall: Color, roof: Color) -> void:
	var cocok := false
	for r in RUMAH_MASUK:
		cocok = cocok or p.distance_to(r) < 1.0
	if not cocok:
		super._house(p,turn,wall,roof)
		return
	var h := Node3D.new()
	h.position = p
	add_child(h)
	_solid(h,Vector3(0,1.9,-2.85),Vector3(7,3.8,0.3),wall)
	for x in [-3.35,3.35]:
		_solid(h,Vector3(x,1.9,0),Vector3(0.3,3.8,6),wall)
	for x in [-2.25,2.25]:
		_solid(h,Vector3(x,1.9,2.85),Vector3(2.5,3.8,0.3),wall)
	_box(h,Vector3(0,3.3,2.85),Vector3(2,1,0.3),wall)
	_box(h,Vector3(0,0.03,0),Vector3(6.6,0.04,5.6),Color(0.35,0.2,0.12))
	_solid(h,Vector3(-2.2,0.35,-1.6),Vector3(1.6,0.6,2),Color(0.55,0.15,0.2))
	_solid(h,Vector3(2.2,0.5,-1.8),Vector3(1.6,1,1),Color(0.45,0.28,0.12))
	_box(h,Vector3(2.2,1.2,-1.8),Vector3(0.25,0.35,0.25),Color(1.0,0.8,0.3))
	_nyala(h,Vector3(0,2.8,0),Color(1.0,0.7,0.35),1.4)
	var puncak := Node3D.new()
	h.add_child(puncak)
	_cone(puncak,Vector3(0,6,0),5.2,4.4,roof)
	atap.append([puncak,p])

# ---------- Kartu profil ----------
func _create_profile() -> void:
	super._create_profile()
	profile_button.text = ""
	profile_button.size = Vector2(270,84)
	var foto := _portrait()
	foto.position = Vector2(6,6)
	foto.size = Vector2(64,72)
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_button.add_child(foto)
	kartu_nama = Label.new()
	kartu_nama.position = Vector2(80,12)
	profile_button.add_child(kartu_nama)
	kartu_exp = ProgressBar.new()
	kartu_exp.position = Vector2(80,48)
	kartu_exp.size = Vector2(176,22)
	kartu_exp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kartu_exp.show_percentage = false
	kartu_exp.add_theme_stylebox_override("background",_style(Color(0.15,0.2,0.3),10))
	kartu_exp.add_theme_stylebox_override("fill",_style(Color(0.3,0.85,0.6),10))
	profile_button.add_child(kartu_exp)

func _refresh_profile() -> void:
	super._refresh_profile()
	if kartu_exp != null:
		kartu_nama.text = "%s  Lv %d  (%d/%d)" % [player_name,player_level,player_exp,player_level*100]
		kartu_exp.max_value = player_level * 100
		kartu_exp.value = player_exp

func _layout_ui() -> void:
	super._layout_ui()
	var s := get_viewport().get_visible_rect().size
	profile_button.position = Vector2(16,12)
	bag_button.position = Vector2(s.x-86,14)
	status_label.position = Vector2(300,70)
	inventory_label.position = Vector2(20,170)
	if tas != null:
		tas.scale = Vector2.ONE * minf(1.0,minf(s.x/740.0,s.y/440.0))
		tas.position = (s - tas.size * tas.scale) * 0.5

# ---------- Tas ----------
func _ikon_tas() -> void:
	bag_button.draw_arc(Vector2(35,26),11,PI,TAU,16,Color.WHITE,4)
	bag_button.draw_style_box(_style(Color(0.75,0.45,0.2),10),Rect2(15,26,40,32))
	bag_button.draw_rect(Rect2(28,36,14,9),Color(1,0.85,0.4))

func _tombol(induk: Node, teks: String, pos: Vector2, ukuran: Vector2, aksi: Callable) -> Button:
	var b := Button.new()
	b.text = teks
	b.position = pos
	b.size = ukuran
	b.custom_minimum_size = ukuran
	b.add_theme_stylebox_override("normal",_style(Color(0.14,0.18,0.34),12))
	b.pressed.connect(aksi)
	induk.add_child(b)
	return b

func _buat_tas() -> void:
	tas = Panel.new()
	tas.size = Vector2(720,420)
	tas.visible = false
	tas.add_theme_stylebox_override("panel",_style(Color(0.05,0.07,0.16,0.97),22))
	ui.add_child(tas)
	var foto := _portrait()
	foto.position = Vector2(130,40)
	foto.size = Vector2(150,280)
	tas.add_child(foto)
	var letak := [Vector2(20,20),Vector2(20,100),Vector2(290,60),Vector2(20,180),Vector2(20,260)]
	for i in range(5):
		var b := _tombol(tas,"",letak[i],Vector2(100,72),_lepas.bind(i))
		b.add_theme_font_size_override("font_size",11)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
		b.draw.connect(_ikon_alat.bind(b,i))
		slot_btn.append(b)
	var gulir := ScrollContainer.new()
	gulir.position = Vector2(410,20)
	gulir.size = Vector2(290,260)
	tas.add_child(gulir)
	rak = GridContainer.new()
	rak.columns = 2
	gulir.add_child(rak)
	info_tas = Label.new()
	info_tas.position = Vector2(20,340)
	info_tas.size = Vector2(440,70)
	info_tas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tas.add_child(info_tas)
	buang = _tombol(tas,"BUANG",Vector2(480,350),Vector2(100,50),_buang_kertas)
	_tombol(tas,"TUTUP",Vector2(600,350),Vector2(100,50),_toggle_bag)
	_update_bag()

func _ikon_alat(b: Button, i: int) -> void:
	var titik := PackedVector2Array()
	for p in BENTUK[i]:
		titik.append(Vector2(30,6) + Vector2(p[0],p[1]) * 4.0)
	b.draw_colored_polygon(titik,Color(1,0.75,0.35) if pakai[i] != "" else Color(1,1,1,0.25))

func _update_bag() -> void:
	if tas == null:
		return
	for i in range(5):
		slot_btn[i].text = "\n\n\n" + (SLOT[i] if pakai[i] == "" else pakai[i])
		slot_btn[i].queue_redraw()
	for c in rak.get_children():
		c.queue_free()
	var daftar: Array = []
	for barang in owned:
		if not barang in pakai:
			daftar.append(barang)
	for i in range(kertas.size()):
		daftar.append("Kertas %d" % (i+1))
	for i in range(5):
		if eggs_found[i]:
			daftar.append("Telur " + EGG_NAMES[i])
	for barang in daftar:
		_tombol(rak,barang,Vector2.ZERO,Vector2(138,60),_pilih.bind(barang))
	buang.visible = dipilih.begins_with("Kertas")

func _pilih(barang: String) -> void:
	dipilih = barang
	info_tas.text = barang
	if barang in ALAT:
		pakai[ALAT[barang]] = barang
		_simpan_grafik()
	elif barang.begins_with("Kertas "):
		info_tas.text = kertas[int(barang.substr(7))-1]
	for item in ITEMS:
		if item[0] == barang:
			info_tas.text = item[3]
	_update_bag()

func _lepas(i: int) -> void:
	pakai[i] = ""
	_simpan_grafik()
	_update_bag()

func _buang_kertas() -> void:
	if dipilih.begins_with("Kertas "):
		kertas.remove_at(int(dipilih.substr(7))-1)
		dipilih = ""
		info_tas.text = "Kertas dibuang."
		_simpan_grafik()
		_update_bag()

func _toggle_bag() -> void:
	if profile_open or skill_panel.visible or note_panel.visible:
		return
	bag_open = not bag_open
	tas.visible = bag_open
	if bag_open and balon != null:
		balon.visible = false
	joystick = Vector2.ZERO
	joy_touch = -1
	camera_touches.clear()
	_update_bag()

# ---------- Balon chat ----------
func _buat_balon() -> void:
	balon = PanelContainer.new()
	balon.visible = false
	balon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gaya := _style(Color(1,0.97,0.9),18)
	gaya.set_content_margin_all(14)
	balon.add_theme_stylebox_override("panel",gaya)
	balon_teks = Label.new()
	balon_teks.custom_minimum_size.x = 260
	balon_teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	balon_teks.add_theme_color_override("font_color",Color(0.15,0.1,0.2))
	balon.add_child(balon_teks)
	balon.draw.connect(func():
		var s := balon.size
		balon.draw_colored_polygon(PackedVector2Array([Vector2(s.x/2-12,s.y-1),Vector2(s.x/2+12,s.y-1),Vector2(s.x/2,s.y+15)]),Color(1,0.97,0.9)))
	ui.add_child(balon)
	ui.move_child(balon,0)

func _ucap(i: int, teks: String) -> void:
	balon_ke = i
	balon_teks.text = guides[i].name + ": " + teks
	balon.reset_size()
	balon_sisa = 7.0

func _talk() -> void:
	var i := _near_guide()
	if i >= 0:
		_ucap(i,["Telur Common ada di Kantor Pelabuhan, di sisi barat.","Rumah Penyihir di timur menyimpan banyak rahasia.","Telur Uncommon menunggu di puncak. Ikuti jalan berpagar."][i])