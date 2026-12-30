extends "res://scripts/grafik.gd"

# Tambahan: monster skeleton, kapal bajak laut, rumah, ladang, gunung,
# detail alam (Kenney Nature Kit), karakter lebih tinggi, animasi + efek jurus.

const FOLDER_MUSUH = "res://musuh/"
const FOLDER_BAJAK = "res://bajak_laut/"
const FOLDER_ALAM = "res://alam/"
const TINGGI_KARAKTER = 0.8 # Dulu 0.68. Ubah di sini kalau mau lebih tinggi/pendek.
const JENIS = ["Minion","Warrior","Minion","Rogue","Mage","Minion"]

var titipan := {}      # nama model -> daftar Transform3D, dipasang sekaligus
var ukuran_model := {} # nama model -> [daftar [mesh, transform], AABB]
var acak := RandomNumberGenerator.new()
var gerak_jurus: Tween
var sikap_awal := {}

# ---------- Persiapan ----------
func _ready() -> void:
	acak.seed = 2026
	super._ready()
	for m in monsters:
		m.bar.position.y = 2.3
	_hiasan_bajak_laut()
	_hiasan_gunung()
	_air_terjun()
	_hiasan_desa()
	_pasang_titipan()

# ---------- Alat bantu model alam ----------
func _data_model(nama: String) -> Array:
	if ukuran_model.has(nama):
		return ukuran_model[nama]
	var daftar: Array = []
	var kotak := AABB()
	var file := FOLDER_ALAM + nama + ".glb"
	if ResourceLoader.exists(file):
		var akar: Node = load(file).instantiate()
		var semua: Array = akar.find_children("*", "MeshInstance3D", true, false)
		if akar is MeshInstance3D:
			semua.append(akar)
		for mi in semua:
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != null and n is Node3D:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var a: AABB = t * (mi as MeshInstance3D).get_aabb()
			kotak = a if daftar.is_empty() else kotak.merge(a)
			daftar.append([mi.mesh, t])
		akar.free()
	ukuran_model[nama] = [daftar, kotak]
	return ukuran_model[nama]

# Titip satu model dengan tinggi (atau lebar) tertentu.
func _titip(nama: String, pos: Vector3, tinggi: float, putar := 0.0, pakai_lebar := false) -> void:
	var d := _data_model(nama)
	var kotak: AABB = d[1]
	var dasar := maxf(kotak.size.x, kotak.size.z) if pakai_lebar else kotak.size.y
	if d[0].is_empty() or dasar <= 0.001:
		return
	var b := Basis(Vector3.UP, putar).scaled(Vector3.ONE * (tinggi / dasar))
	if not titipan.has(nama):
		titipan[nama] = []
	titipan[nama].append(Transform3D(b, pos))

func _pasang_titipan() -> void:
	for nama in titipan:
		for bagian in _data_model(nama)[0]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = bagian[0]
			mm.instance_count = titipan[nama].size()
			for i in range(mm.instance_count):
				mm.set_instance_transform(i, titipan[nama][i] * bagian[1])
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			# Batu dibuat abu-abu agar tidak merah kena cahaya senja.
			if nama.begins_with("rock_") or nama.begins_with("stone_"):
				n.material_override = _mat(Color(0.36,0.42,0.52) if nama.begins_with("rock_") else Color(0.44,0.5,0.58))
			add_child(n)
	titipan.clear()

func _pilih_acak(daftar: Array) -> String:
	return daftar[acak.randi() % daftar.size()]

func _penghalang(pos: Vector3, ukuran: Vector3, putar := 0.0) -> void:
	var badan := StaticBody3D.new()
	badan.position = pos + Vector3.UP * ukuran.y * 0.5
	badan.rotation.y = putar
	var cs := CollisionShape3D.new()
	var bentuk := BoxShape3D.new()
	bentuk.size = ukuran
	cs.shape = bentuk
	badan.add_child(cs)
	add_child(badan)

# ---------- Karakter lebih tinggi ----------
func _human(parent: Node3D, shirt: Color, pants: Color) -> Array[Node3D]:
	var sudah := parent.get_child_count()
	var limbs := super._human(parent, shirt, pants)
	if parent.has_meta("anim"):
		(parent.get_child(sudah) as Node3D).scale = Vector3.ONE * TINGGI_KARAKTER
	return limbs

# ---------- Monster skeleton ----------
func _dasar_monsters() -> void:
	super._dasar_monsters()
	for i in range(monsters.size()):
		monsters[i].aksi = 0.0
		var file: String = FOLDER_MUSUH + "Skeleton_" + JENIS[i % JENIS.size()] + ".glb"
		if not ResourceLoader.exists(file):
			continue
		var node: Node3D = monsters[i].node
		for lama in node.get_children():
			lama.free()
		var model: Node3D = load(file).instantiate()
		model.rotation.y = PI
		model.scale = Vector3.ONE * TINGGI_KARAKTER
		node.add_child(model)
		var anim := AnimationPlayer.new()
		model.add_child(anim)
		anim.add_animation_library("", _pustaka())
		node.set_meta("anim", anim)
		_mainkan(node, "Idle_A")

func _move_monsters(delta: float) -> void:
	var sebelum: Array = []
	for m in monsters:
		sebelum.append([m.node.position, m.wait > 0.0])
	var jeda_lama := hurt_wait
	super._move_monsters(delta)
	var penyerang := -1
	if hurt_wait > jeda_lama:
		var dekat := 2.0
		for i in range(monsters.size()):
			var d := _distance(player.position, monsters[i].node.position)
			if monsters[i].wait <= 0.0 and d < dekat:
				dekat = d
				penyerang = i
	for i in range(monsters.size()):
		var m: Dictionary = monsters[i]
		if not m.node.has_meta("anim") or m.wait > 0.0:
			continue
		m.node.scale = Vector3.ONE
		m.aksi = maxf(0.0, m.aksi - delta)
		if sebelum[i][1]:
			_mainkan(m.node, "Spawn_Ground")
			m.aksi = 1.5
		elif i == penyerang:
			_mainkan(m.node, "Throw")
			m.aksi = 0.8
		elif m.aksi <= 0.0:
			var laju: float = m.node.position.distance_to(sebelum[i][0]) / maxf(delta, 0.001)
			_mainkan(m.node, "Running_A" if laju > 2.0 else ("Walking_A" if laju > 0.2 else "Idle_A"))

func _hit(m: Dictionary, damage: int) -> void:
	var hidup: bool = m.hp > 0
	super._hit(m, damage)
	if not m.node.has_meta("anim") or damage <= 0 or not hidup:
		return
	if m.hp > 0:
		_mainkan(m.node, "Hit_A")
		m.aksi = 0.4
		return
	m.node.visible = true
	m.bar.visible = false
	_mainkan(m.node, "Death_A")
	get_tree().create_timer(1.6).timeout.connect(func():
		m.bar.visible = true
		if m.wait > 0.0:
			m.node.visible = false)

# ---------- Kapal bajak laut ----------
func _ship() -> void:
	super._ship()
	var file := FOLDER_BAJAK + "ship-pirate-small.glb"
	if not ResourceLoader.exists(file):
		return
	for c in ship.get_children():
		if c is MeshInstance3D:
			c.visible = false
	var model: Node3D = load(file).instantiate()
	model.rotation.y = PI
	model.scale = Vector3.ONE * 0.8
	model.position.y = -0.3
	ship.add_child(model)

# ---------- Pohon ----------
func _tree(parent: Node3D, p: Vector3, scale_value: float) -> void:
	if not ResourceLoader.exists(FOLDER_ALAM + "tree_pineTallA.glb"):
		super._tree(parent, p, scale_value)
		return
	var jenis := ["tree_pineTallA","tree_pineTallB","tree_pineRoundC","tree_oak","tree_detailed","tree_pineDefaultA"]
	if p.y > 1.0:
		jenis = ["tree_pineTallA","tree_pineTallC","tree_pineRoundA","tree_pineSmallA"]
	_titip(_pilih_acak(jenis), p, 6.2 * scale_value, acak.randf() * TAU)
	_penghalang(p, Vector3(0.55, 4.0, 0.55) * scale_value)

# ---------- Rumah ----------
func _pelana(induk: Node3D, dinding: Color, atap_warna: Color) -> void:
	var prisma := PrismMesh.new()
	prisma.size = Vector3(7.0, 2.6, 6.0)
	var segitiga := MeshInstance3D.new()
	segitiga.mesh = prisma
	segitiga.position.y = 5.1
	segitiga.material_override = _mat(dinding)
	induk.add_child(segitiga)
	var sudut := atan2(2.6, 3.5)
	for sisi in [-1.0, 1.0]:
		for k in range(4):
			var t := (k + 0.5) / 4.0
			var x: float = sisi * lerpf(4.1, 0.0, t)
			var y := lerpf(3.55, 6.6, t)
			var genteng := _box(induk, Vector3(x, y + k * 0.01, 0), Vector3(1.42, 0.2, 7.2), atap_warna.darkened(0.12 * (k % 2)))
			genteng.rotation.z = -sisi * sudut
	_box(induk, Vector3(0, 6.72, 0), Vector3(0.45, 0.28, 7.3), atap_warna.darkened(0.4))
	_box(induk, Vector3(2.1, 6.0, -1.5), Vector3(0.8, 2.0, 0.8), Color(0.45, 0.3, 0.28))
	_box(induk, Vector3(2.1, 7.05, -1.5), Vector3(1.0, 0.2, 1.0), Color(0.25, 0.2, 0.2))

func _jendela(induk: Node3D, pos: Vector3, menyamping := false) -> void:
	var kayu := Color(0.25, 0.14, 0.07)
	var w := Node3D.new()
	w.position = pos
	w.rotation.y = PI / 2.0 if menyamping else 0.0
	induk.add_child(w)
	var kaca := _box(w, Vector3.ZERO, Vector3(1.1, 1.0, 0.08), Color(1.0, 0.82, 0.4))
	var m := _mat(Color(1.0, 0.82, 0.4))
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.25)
	m.emission_energy_multiplier = 0.9
	kaca.material_override = m
	for y in [-0.55, 0.55]:
		_box(w, Vector3(0, y, 0.02), Vector3(1.35, 0.14, 0.14), kayu)
	for x in [-0.6, 0.0, 0.6]:
		_box(w, Vector3(x, 0, 0.02), Vector3(0.1, 1.1, 0.12), kayu)
	_box(w, Vector3(0, -0.75, 0.15), Vector3(1.3, 0.22, 0.3), Color(0.4, 0.22, 0.12))
	for x in [-0.4, 0.0, 0.4]:
		_box(w, Vector3(x, -0.55, 0.18), Vector3(0.22, 0.2, 0.2), [Color(0.9,0.3,0.4), Color(0.95,0.8,0.25), Color(0.7,0.4,0.9)][int(x * 2.5) + 1])

func _rangka(induk: Node3D) -> void:
	var kayu := Color(0.27, 0.15, 0.08)
	for x in [-3.5, 3.5]:
		for z in [-3.0, 3.0]:
			_box(induk, Vector3(x, 1.9, z), Vector3(0.28, 3.8, 0.28), kayu)
	for z in [-3.02, 3.02]:
		_box(induk, Vector3(0, 3.75, z), Vector3(7.2, 0.22, 0.16), kayu)
	for x in [-3.52, 3.52]:
		_box(induk, Vector3(x, 3.75, 0), Vector3(0.16, 0.22, 6.0), kayu)
		_box(induk, Vector3(x, 0.25, 0), Vector3(0.18, 0.5, 6.1), Color(0.45, 0.42, 0.42))

func _house(p: Vector3, turn: float, wall: Color, roof: Color) -> void:
	var masuk := false
	for r in RUMAH_MASUK:
		masuk = masuk or p.distance_to(r) < 1.0
	var h := Node3D.new()
	h.position = p
	add_child(h)
	var kayu := Color(0.32, 0.17, 0.08)
	if masuk:
		# Ukuran sama seperti rumah lama agar tetap bisa dimasuki.
		_solid(h, Vector3(0,1.9,-2.85), Vector3(7,3.8,0.3), wall)
		for x in [-3.35, 3.35]:
			_solid(h, Vector3(x,1.9,0), Vector3(0.3,3.8,6), wall)
		for x in [-2.25, 2.25]:
			_solid(h, Vector3(x,1.9,2.85), Vector3(2.5,3.8,0.3), wall)
			_jendela(h, Vector3(x,2.1,3.06))
		_box(h, Vector3(0,3.3,2.85), Vector3(2,1,0.3), wall)
		_box(h, Vector3(0,0.03,0), Vector3(6.6,0.04,5.6), Color(0.35,0.2,0.12))
		_solid(h, Vector3(-2.2,0.35,-1.6), Vector3(1.6,0.6,2), Color(0.55,0.15,0.2))
		_solid(h, Vector3(2.2,0.5,-1.8), Vector3(1.6,1,1), Color(0.45,0.28,0.12))
		_box(h, Vector3(2.2,1.2,-1.8), Vector3(0.25,0.35,0.25), Color(1.0,0.8,0.3))
		_nyala(h, Vector3(0,2.8,0), Color(1.0,0.7,0.35), 1.4)
		var puncak := Node3D.new()
		h.add_child(puncak)
		_pelana(puncak, wall, roof)
		atap.append([puncak, p])
	else:
		h.rotation.y = turn
		_solid(h, Vector3(0,1.9,0), Vector3(7,3.8,6), wall)
		_pelana(h, wall, roof)
		_box(h, Vector3(0,1.25,3.03), Vector3(1.5,2.5,0.1), kayu)
		_box(h, Vector3(0,2.6,3.06), Vector3(1.8,0.2,0.14), kayu.darkened(0.3))
		_sphere(h, Vector3(0.45,1.2,3.12), 0.08, Color(1.0,0.8,0.3))
		for x in [-2.2, 2.2]:
			_jendela(h, Vector3(x,2.1,3.06))
		for x in [-3.54, 3.54]:
			var w := Node3D.new()
			h.add_child(w)
			_jendela(w, Vector3(x,2.1,0), true)
			(w.get_child(0) as Node3D).rotation.y = PI/2.0 * signf(x)
		# Kanopi pintu dan anak tangga (tanpa tabrakan).
		var kanopi := _box(h, Vector3(0,3.0,3.55), Vector3(2.4,0.14,1.2), roof.darkened(0.15))
		kanopi.rotation.x = 0.25
		for x in [-1.05, 1.05]:
			_box(h, Vector3(x,1.45,4.0), Vector3(0.14,2.9,0.14), kayu)
		_box(h, Vector3(0,0.06,3.6), Vector3(2.4,0.12,1.2), Color(0.5,0.47,0.45))
	_rangka(h)
	if int(absf(p.x + p.z)) % 3 == 0:
		_asap(h.transform * Vector3(2.1,7.4,-1.5), Color(0.75,0.7,0.75), 0.25)

# ---------- Ladang ----------
func _farm() -> void:
	if not ResourceLoader.exists(FOLDER_ALAM + "crop_pumpkin.glb"):
		super._farm()
		return
	var tanaman := ["crops_wheatStageB","crops_cornStageD","crop_pumpkin","crop_carrot","crop_melon","crop_turnip"]
	var tinggi := [1.1, 1.8, 0.6, 0.75, 0.55, 0.7]
	var petak := 0
	for x in [34.0, 64.0]:
		_box(self, Vector3(x,GROUND_Y+0.03,13), Vector3(24,0.06,20), Color(0.36,0.23,0.12))
		for i in range(9):
			var bx: float = x - 10.0 + i * 2.5
			_box(self, Vector3(bx,GROUND_Y+0.1,13), Vector3(1.1,0.14,18.5), Color(0.29,0.17,0.08))
			var j := (petak + i / 3) % tanaman.size()
			for k in range(11):
				_titip(tanaman[j], Vector3(bx,GROUND_Y+0.16,4.6+k*1.65), tinggi[j]*acak.randf_range(0.85,1.15), acak.randf()*TAU)
		petak += 3
		# Pagar kiri, kanan, dan depan (sisakan jalan masuk).
		for k in range(10):
			for tepi in [-12.6, 12.6]:
				_titip("fence_simple", Vector3(x+tepi,GROUND_Y,4.0+k*2.0), 2.0, PI/2.0, true)
		for k in range(12):
			var fx: float = x - 11.0 + k * 2.0
			if absf(fx - x) > 2.0:
				_titip("fence_simple", Vector3(fx,GROUND_Y,23.8), 2.0, 0.0, true)
	for p in [Vector3(48.5,0.6,8),Vector3(49.5,0.6,9.6),Vector3(78,0.6,24)]:
		_titip("log_stack", p, 2.2, PI/2.0, true)
	for p in [Vector3(47.5,0.6,18),Vector3(50,0.6,19),Vector3(19,0.6,8)]:
		_titip("pot_large", p, 0.9)
	_titip("sign", Vector3(46,0.6,26), 1.6, PI)
	_house(Vector3(86,GROUND_Y,18), 0.0, Color(0.62,0.22,0.15), Color(0.35,0.22,0.12))
	_sign(self, Vector3(49,4,27), "LAHAN PERTANIAN")

# ---------- Detail kecil desa ----------
func _rumput() -> void:
	var sudah := get_child_count()
	super._rumput()
	if not ResourceLoader.exists(FOLDER_ALAM + "mushroom_redGroup.glb"):
		return
	# Ganti jamur/batu kotak dengan model.
	var buang_ini: Array = []
	for i in range(sudah, get_child_count()):
		var c := get_child(i)
		if c is MeshInstance3D:
			buang_ini.append(c)
	var n := 0
	for c in buang_ini:
		if n % 3 == 0:
			var p := Vector3(c.position.x, GROUND_Y, c.position.z)
			_titip(_pilih_acak(["mushroom_redGroup","mushroom_tanGroup","rock_smallA","rock_smallC","grass_leafs","plant_bushSmall"]), p, acak.randf_range(0.35,0.7), acak.randf()*TAU)
		n += 1
		c.free()

func _hiasan_desa() -> void:
	var bunga := ["flower_redA","flower_yellowA","flower_purpleA","flower_redC","flower_yellowB"]
	var n := 0
	while n < 420:
		var p := Vector2(acak.randf_range(-135,135), acak.randf_range(-135,135))
		if not _bersih(p):
			continue
		n += 1
		var jenis := _pilih_acak(bunga)
		for k in range(3):
			_titip(jenis, Vector3(p.x+acak.randf_range(-0.7,0.7),GROUND_Y,p.y+acak.randf_range(-0.7,0.7)), acak.randf_range(0.35,0.55), acak.randf()*TAU)
	n = 0
	while n < 130:
		var p := Vector2(acak.randf_range(-135,135), acak.randf_range(-135,135))
		if _bersih(p):
			n += 1
			_titip(_pilih_acak(["plant_bush","plant_bushDetailed","plant_bushLarge","grass_large"]), Vector3(p.x,GROUND_Y,p.y), acak.randf_range(0.5,1.0), acak.randf()*TAU)
	# Pot, tumpukan kayu, dan semak di samping rumah.
	for z in [30.0, 62.0, 94.0]:
		for x in [-20.0,-36.0,-52.0,-68.0]:
			for sisi in [-1.0, 1.0]:
				var depan: float = z + sisi * 5.4
				_titip("pot_small", Vector3(x-1.7,GROUND_Y,depan), 0.6)
				_titip("plant_bushDetailed", Vector3(x+3.0,GROUND_Y,depan), 0.9, x)
				if int(absf(x)) % 32 == 4:
					_titip("log_stack", Vector3(x+4.6,GROUND_Y,z+sisi*9.0), 2.0, PI/2.0, true)
	for p in [Vector3(-40,0.6,118),Vector3(30,0.6,91)]:
		_titip("tent_detailedOpen", p + Vector3(4,0,1), 4.0, -PI/2.0, true)
		_titip("campfire_stones", p - Vector3(0,0,3), 1.8, 0.0, true)

# Lentera jalan yang lebih rapi (pengganti kotak acak lama).
func _details() -> void:
	var besi := Color(0.14,0.12,0.12)
	for z in range(-10,141,18):
		for x in [-5.5, 5.5]:
			var arah := -signf(x)
			_box(self, Vector3(x,0.75,z), Vector3(0.45,0.3,0.45), Color(0.45,0.43,0.45))
			_box(self, Vector3(x,2.0,z), Vector3(0.14,2.8,0.14), besi)
			_box(self, Vector3(x+arah*0.3,3.4,z), Vector3(0.7,0.1,0.1), besi)
			_fx(Vector3(x+arah*0.6,3.05,z), Vector3(0.3,0.38,0.3), Color(1.0,0.78,0.35))
			_box(self, Vector3(x+arah*0.6,3.3,z), Vector3(0.45,0.12,0.45), besi)

# ---------- Gunung ----------
func _mountain_vertex(st: SurfaceTool, r: float, a: float) -> void:
	var x := MOUNTAIN_CENTER.x + sin(a) * r
	var z := MOUNTAIN_CENTER.z + cos(a) * r
	var y := _ground_height(x,z)
	var h := y - GROUND_Y
	var goyang := sin(x*0.31)*cos(z*0.27)*1.4 + sin((x+z)*0.11)*1.2
	var warna := Color(0.2,0.45,0.2)
	warna = warna.lerp(Color(0.5,0.36,0.24), smoothstep(5.0,8.0,h+goyang))
	warna = warna.lerp(Color(0.43,0.4,0.48), smoothstep(10.0,13.0,h+goyang))
	warna = warna.lerp(Color(0.9,0.93,1.0), smoothstep(18.0,20.5,h+goyang))
	if r < SUMMIT_RADIUS - 3.0:
		warna = Color(0.62,0.6,0.64)
	# Garis lapisan batu.
	warna = warna.darkened(0.16 * absf(sin(h*1.7 + goyang)) + 0.08 * absf(sin(x*1.3)*cos(z*1.1)))
	st.set_smooth_group(-1)
	st.set_color(warna)
	st.add_vertex(Vector3(x,y,z))

func _jarak_jalur(p: Vector2, jalur: Array[Vector2]) -> float:
	var hasil := 999.0
	for i in range(jalur.size()-1):
		hasil = minf(hasil, p.distance_to(Geometry2D.get_closest_point_to_segment(p,jalur[i],jalur[i+1])))
	return hasil

func _sebar_gunung(jumlah: int, daftar: Array, r_min: float, r_max: float, kecil: float, besar: float, jarak: float, benam: float, jalur: Array[Vector2]) -> void:
	var n := 0
	var coba := 0
	while n < jumlah and coba < jumlah * 30:
		coba += 1
		var a := acak.randf()*TAU
		var r := acak.randf_range(r_min, r_max)
		var p := Vector2(sin(a)*r, MOUNTAIN_CENTER.z + cos(a)*r)
		var t := acak.randf_range(kecil, besar)
		# Jalur ke puncak dan air terjun harus bersih.
		if _jarak_jalur(p, jalur) < jarak or (p.y < MOUNTAIN_CENTER.z and absf(p.x) < 5.0):
			continue
		n += 1
		_titip(_pilih_acak(daftar), Vector3(p.x, _ground_height(p.x,p.y) - t*benam, p.y), t, acak.randf()*TAU)

func _hiasan_gunung() -> void:
	var jalur := _summit_path()
	var batu := ["rock_largeA","rock_largeB","rock_largeC","rock_largeD","stone_largeA","stone_largeC"]
	_sebar_gunung(75, batu, SUMMIT_RADIUS+2, MOUNTAIN_RADIUS-3, 1.2, 3.2, 6.0, 0.3, jalur)
	_sebar_gunung(45, ["rock_tallA","rock_tallC","rock_tallE","stone_tallB","stone_tallF"], SUMMIT_RADIUS+4, MOUNTAIN_RADIUS-8, 2.5, 5.0, 6.5, 0.25, jalur)
	_sebar_gunung(160, ["rock_smallA","rock_smallC","rock_smallE","stone_smallB","stone_smallD"], SUMMIT_RADIUS, MOUNTAIN_RADIUS, 0.4, 1.1, 3.8, 0.2, jalur)
	_sebar_gunung(70, ["tree_pineSmallA","tree_pineSmallC","tree_pineRoundB"], SUMMIT_RADIUS+10, MOUNTAIN_RADIUS-2, 2.0, 4.0, 5.0, 0.08, jalur)
	_sebar_gunung(180, ["grass_large","plant_bush","plant_bushSmall","grass_leafsLarge"], SUMMIT_RADIUS+14, MOUNTAIN_RADIUS, 0.5, 1.1, 3.6, 0.1, jalur)
	_sebar_gunung(90, ["flower_redA","flower_yellowA","flower_purpleB"], SUMMIT_RADIUS+16, MOUNTAIN_RADIUS, 0.4, 0.6, 3.4, 0.05, jalur)
	_sebar_gunung(50, batu, MOUNTAIN_RADIUS-1, MOUNTAIN_RADIUS+2, 1.5, 3.0, 6.0, 0.2, jalur)
	# Batu di tepi puncak bagian belakang.
	for d in range(105, 256, 12):
		if absf(d - 180) < 20:
			continue
		var a := deg_to_rad(d)
		var p := Vector3(sin(a)*(SUMMIT_RADIUS-0.5), 0, MOUNTAIN_CENTER.z + cos(a)*(SUMMIT_RADIUS-0.5))
		p.y = _ground_height(p.x,p.z) - 0.4
		_titip(_pilih_acak(batu), p, acak.randf_range(1.5,2.6), acak.randf()*TAU)

func _air_terjun() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in range(n):
		var titik: Array = []
		for j in [i, i+1]:
			var r := lerpf(SUMMIT_RADIUS-1.0, MOUNTAIN_RADIUS, float(j)/n)
			var z := MOUNTAIN_CENTER.z - r
			var lebar := lerpf(1.6, 2.6, float(j)/n)
			for x in [-lebar, lebar]:
				titik.append([Vector3(x, _ground_height(x,z)+0.12, z), Vector2((x/lebar+1.0)*0.5, float(j)/n)])
		for k in [0,1,2,1,3,2]:
			st.set_uv(titik[k][1])
			st.add_vertex(titik[k][0])
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled, unshaded;\nvoid fragment(){ float g = sin(UV.y*70.0 - TIME*9.0 + sin(UV.x*14.0)*2.0); float b = smoothstep(0.55,1.0,g); ALBEDO = mix(vec3(0.22,0.55,0.85), vec3(0.95,0.98,1.0), b); ALPHA = 0.88; }"
	var bahan := ShaderMaterial.new()
	bahan.shader = sh
	st.set_material(bahan)
	var air := MeshInstance3D.new()
	air.mesh = st.commit()
	add_child(air)
	var bawah := Vector3(0, GROUND_Y, MOUNTAIN_CENTER.z - MOUNTAIN_RADIUS - 3.0)
	_cylinder(self, bawah + Vector3(0,0.05,0), 5.0, 0.12, Color(0.2,0.5,0.8))
	_asap(bawah + Vector3(0,0.3,3.0), Color(0.9,0.95,1.0), 0.2)
	for i in range(14):
		var a := TAU*i/14.0
		if i != 0:
			_titip(_pilih_acak(["rock_smallA","rock_smallC","rock_largeA"]), bawah + Vector3(sin(a)*5.2,0,cos(a)*5.2), acak.randf_range(0.6,1.3), a)

# ---------- Hiasan bajak laut ----------
func _pasang(nama: String, pos: Vector3, putar := 0.0, skala := 1.0, padat := Vector3.ZERO) -> void:
	var file := FOLDER_BAJAK + nama + ".glb"
	if not ResourceLoader.exists(file):
		return
	var n: Node3D = load(file).instantiate()
	n.position = pos
	n.rotation.y = putar
	n.scale = Vector3.ONE * skala
	add_child(n)
	if padat != Vector3.ZERO:
		_penghalang(pos, padat, putar)

func _hiasan_bajak_laut() -> void:
	for p in [Vector3(-16,0.7,174),Vector3(-15,0.7,173.4),Vector3(14,0.7,180)]:
		_pasang("barrel", p, 0.0, 0.9, Vector3(1.2,1.1,1.2))
	_pasang("crate", Vector3(12.5,0.7,180.2), 0.3, 1.0, Vector3(1.2,1.2,1.2))
	for x in [-5.0, 5.0]:
		_pasang("cannon", Vector3(x,0.7,180.5), 0.0, 1.0, Vector3(1.3,1.0,2.0))
	_pasang("flag-pirate-high", Vector3(-17,0.7,180))
	_pasang("boat-row-small", Vector3(-22,-0.5,170), 0.4)
	var nomor := 0
	for derajat in [22,34,48,66,85,105,128,150,210,235,262,290,315,330,340]:
		var a := deg_to_rad(derajat)
		var pos := Vector3(sin(a)*146.5, 0.55, cos(a)*146.5)
		_pasang("palm-straight" if nomor % 2 == 0 else "palm-bend", pos, a*3.0, 1.6, Vector3(0.5,3.0,0.5))
		nomor += 1
	_pasang("tower-complete-small", Vector3(38,0.6,142), PI, 1.2, Vector3(4.5,8.0,4.5))
	_pasang("ship-wreck", Vector3(-154,-1.0,45), 0.9, 1.2)

# ---------- Animasi jurus ----------
func _use_power(slot: int) -> void:
	if slot >= equipped.size():
		return
	var id := equipped[slot]
	var jeda_lama: float = cooldown.get(id, 0.0)
	super._use_power(slot)
	if jeda_lama > 0.0 or cooldown.get(id, 0.0) <= 0.0:
		return
	_gerakan(SKILLS[id])

func _gerakan(s: Array) -> void:
	var model: Node3D = player.get_child(1)
	if sikap_awal.is_empty():
		sikap_awal = {"pos": model.position, "rot": model.rotation}
	if gerak_jurus != null:
		gerak_jurus.kill()
	model.position = sikap_awal.pos
	model.rotation = sikap_awal.rot
	cast_time = 0.7
	var nama: String = s[0]
	var warna: Color = s[4]
	var kaki := player.global_position + Vector3.DOWN * 0.75
	var depan := -player.global_basis.z
	gerak_jurus = create_tween()
	var t := gerak_jurus
	_cincin(kaki, warna, 1.6, 0.35) # Lingkaran sihir di kaki.
	match nama:
		"Wind Slash":
			t.tween_property(model, "rotation:y", -1.1, 0.12)
			t.tween_property(model, "rotation:y", 0.9, 0.14)
			t.tween_property(model, "rotation:y", 0.0, 0.2)
			_sabit(player.global_position, player.rotation.y, warna, 2.6)
		"Quick Punch":
			for i in range(2):
				t.tween_property(model, "position:z", -0.7, 0.08)
				t.tween_property(model, "position:z", -0.15, 0.1)
				_kilat(player.global_position + depan*(1.6+i*0.4) + Vector3(0.3-i*0.6,0.2,0), warna, 0.7, i*0.18)
			t.tween_property(model, "position:z", 0.0, 0.1)
		"Earth Spike":
			_lompat(t, model, 0.7)
			for i in range(5):
				var p := kaki + depan*(1.2+i*1.3)
				_tumbuh(p, warna.darkened(0.1*(i%2)), 0.5+i*0.12, 1.0+i*0.3, 0.2+i*0.07)
				_percik(p, Color(0.7,0.55,0.35), 5, 0.2+i*0.07)
		"Flame Shot", "Water Bullet", "Wind Cutter":
			t.tween_property(model, "rotation:x", 0.25, 0.1)
			t.tween_property(model, "rotation:x", -0.3, 0.1)
			t.tween_property(model, "rotation:x", 0.0, 0.25)
			_kilat(player.global_position + depan*0.8 + Vector3.UP*0.3, warna, 0.8, 0.0)
		"Thunder Kick":
			t.tween_property(model, "position:y", sikap_awal.pos.y+1.2, 0.18)
			t.parallel().tween_property(model, "rotation:x", -0.5, 0.18)
			t.tween_property(model, "position:z", -2.0, 0.12)
			t.parallel().tween_property(model, "position:y", sikap_awal.pos.y+0.3, 0.12)
			t.tween_interval(0.12)
			t.tween_property(model, "position", sikap_awal.pos, 0.2)
			t.parallel().tween_property(model, "rotation:x", 0.0, 0.2)
			for i in range(3):
				_petir(kaki + depan*(1.8+i*0.7) + Vector3(acak.randf_range(-0.8,0.8),0,0), warna, 0.2+i*0.08)
		"Ice Spear":
			t.tween_property(model, "position:z", 0.6, 0.15)
			t.parallel().tween_property(model, "rotation:x", 0.3, 0.15)
			t.tween_property(model, "position:z", -0.3, 0.1)
			t.parallel().tween_property(model, "rotation:x", -0.35, 0.1)
			t.tween_property(model, "position:z", 0.0, 0.25)
			t.parallel().tween_property(model, "rotation:x", 0.0, 0.25)
			_percik(player.global_position + depan, warna, 12, 0.0)
		"Fire Spin":
			t.tween_property(model, "rotation:y", sikap_awal.rot.y + TAU*2.0, 0.7)
			t.tween_callback(func(): model.rotation.y = sikap_awal.rot.y)
			for k in range(3):
				_cincin(kaki + Vector3.UP*(0.2+k*0.6), Color(1.0,0.35+k*0.2,0.05), 5.0-k*0.7, 0.5, k*0.12)
			for i in range(18):
				var a := TAU*i/18.0
				_percik(kaki + Vector3(cos(a),0.4,sin(a))*3.2, Color(1.0,0.5,0.05), 3, i*0.03)
		"Rock Smash":
			t.tween_property(model, "position:y", sikap_awal.pos.y+2.2, 0.28).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(model, "rotation:x", 0.35, 0.28)
			t.tween_property(model, "position:y", sikap_awal.pos.y, 0.12).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(model, "rotation:x", -0.5, 0.12)
			t.tween_property(model, "rotation:x", 0.0, 0.25)
			var p := kaki + depan*2.0
			_cincin(p, Color(0.9,0.75,0.5), 5.0, 0.45, 0.4)
			for i in range(8):
				var a := TAU*i/8.0
				_tumbuh(p + Vector3(cos(a),0,sin(a))*1.8, warna, 0.6, 0.9, 0.4)
			_percik(p + Vector3.UP*0.3, Color(0.6,0.5,0.4), 24, 0.4)

func _lompat(t: Tween, model: Node3D, tinggi: float) -> void:
	t.tween_property(model, "position:y", sikap_awal.pos.y + tinggi, 0.16)
	t.tween_property(model, "position:y", sikap_awal.pos.y - 0.2, 0.1)
	t.tween_property(model, "position:y", sikap_awal.pos.y, 0.2)

# ---------- Efek jurus ----------
func _bahan_efek(warna: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _efek(mesh: Mesh, pos: Vector3, warna: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.material_override = _bahan_efek(warna)
	add_child(n)
	return n

func _bola(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 8
	m.rings = 4
	return m

func _lancip(radius: float, tinggi: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = 0.0
	m.height = tinggi
	m.radial_segments = 5
	return m

func _cincin(pos: Vector3, warna: Color, besar: float, lama: float, tunda := 0.0) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	var n := _efek(tm, pos, warna)
	n.scale = Vector3(0.2, 0.2, 0.2)
	n.visible = false
	var t := n.create_tween()
	t.tween_interval(tunda)
	t.tween_callback(n.show)
	t.tween_property(n, "scale", Vector3(besar, 0.6, besar), lama)
	t.parallel().tween_property(n.material_override, "albedo_color:a", 0.0, lama)
	t.tween_callback(n.queue_free)

func _kilat(pos: Vector3, warna: Color, besar: float, tunda := 0.0) -> void:
	var n := _efek(_bola(0.5), pos, warna)
	n.scale = Vector3.ONE * 0.2
	n.visible = false
	var t := n.create_tween()
	t.tween_interval(tunda)
	t.tween_callback(func():
		n.show()
		var l := OmniLight3D.new()
		l.light_color = warna
		l.light_energy = 2.5
		l.omni_range = 6.0
		n.add_child(l))
	t.tween_property(n, "scale", Vector3.ONE * besar * 2.0, 0.22)
	t.parallel().tween_property(n.material_override, "albedo_color:a", 0.0, 0.22)
	t.tween_callback(n.queue_free)

func _percik(pos: Vector3, warna: Color, jumlah: int, tunda := 0.0) -> void:
	var kubus := BoxMesh.new()
	kubus.size = Vector3.ONE * 0.18
	for i in range(jumlah):
		var n := _efek(kubus, pos, warna)
		n.visible = false
		var arah := Vector3(acak.randf_range(-1,1), acak.randf_range(0.2,1.6), acak.randf_range(-1,1)) * 1.3
		var t := n.create_tween()
		t.tween_interval(tunda)
		t.tween_callback(n.show)
		t.tween_property(n, "position", pos + arah, 0.4).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(n, "scale", Vector3.ONE * 0.1, 0.4)
		t.tween_callback(n.queue_free)

func _tumbuh(pos: Vector3, warna: Color, radius: float, tinggi: float, tunda: float) -> void:
	var n := _efek(_lancip(radius, tinggi), pos, warna)
	n.scale = Vector3(1, 0.01, 1)
	n.visible = false
	var t := n.create_tween()
	t.tween_interval(tunda)
	t.tween_callback(n.show)
	t.tween_property(n, "scale:y", 1.0, 0.1)
	t.parallel().tween_property(n, "position:y", pos.y + tinggi*0.5, 0.1)
	t.tween_interval(0.45)
	t.tween_property(n.material_override, "albedo_color:a", 0.0, 0.25)
	t.tween_callback(n.queue_free)

# Lengkungan bulan sabit, menghadap ke -Z.
func _mesh_sabit() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(16):
		var q: Array = []
		for j in [i, i+1]:
			var a := lerpf(-1.3, 1.3, j/16.0)
			var tebal := 0.45 * cos(a * 1.2)
			q.append(Vector3(sin(a), 0, -cos(a)))
			q.append(Vector3(sin(a), 0, -cos(a)) * (1.0 - maxf(tebal, 0.02)))
		for k in [0,1,2,1,3,2]:
			st.add_vertex(q[k])
	return st.commit()

func _sabit(pos: Vector3, arah: float, warna: Color, besar: float) -> void:
	var n := _efek(_mesh_sabit(), pos, warna)
	n.rotation.y = arah
	n.scale = Vector3.ONE * 0.6
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE * besar, 0.25)
	t.parallel().tween_property(n.material_override, "albedo_color:a", 0.0, 0.35)
	t.tween_callback(n.queue_free)

func _petir(pos: Vector3, warna: Color, tunda: float) -> void:
	var akar := Node3D.new()
	akar.position = pos
	akar.visible = false
	add_child(akar)
	var bahan := _bahan_efek(warna)
	var bawah := Vector3.ZERO
	for i in range(6):
		var atas := Vector3(acak.randf_range(-0.5,0.5), (i+1)*1.0, acak.randf_range(-0.5,0.5))
		var batang := BoxMesh.new()
		batang.size = Vector3(0.16, 0.16, bawah.distance_to(atas))
		var n := MeshInstance3D.new()
		n.mesh = batang
		n.material_override = bahan
		n.transform = Transform3D(Basis.looking_at(atas-bawah, Vector3.RIGHT), (bawah+atas)*0.5)
		akar.add_child(n)
		bawah = atas
	var t := akar.create_tween()
	t.tween_interval(tunda)
	t.tween_callback(func():
		akar.show()
		_kilat(pos + Vector3.UP*0.3, warna, 1.3)
		_percik(pos, warna, 8))
	t.tween_interval(0.12)
	t.tween_property(bahan, "albedo_color:a", 0.0, 0.2)
	t.tween_callback(akar.queue_free)

# Peluru jurus jarak jauh (damage sama seperti sebelumnya).
func _shot(from: Vector3, to: Vector3, s: Array, size: Vector3, delay: float) -> void:
	var nama: String = s[0]
	var warna: Color = s[4]
	var p := Node3D.new()
	p.position = from
	p.visible = false
	add_child(p)
	if not from.is_equal_approx(to):
		p.look_at_from_position(from, to, Vector3.UP)
	var bahan := _bahan_efek(warna)
	var bagian := func(mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.position = pos
		n.material_override = m
		p.add_child(n)
		return n
	match nama:
		"Flame Shot", "Water Bullet":
			bagian.call(_bola(0.4), Vector3.ZERO, bahan)
			var inti: Color = Color(1.0,0.9,0.3) if nama == "Flame Shot" else Color(0.85,0.97,1.0)
			bagian.call(_bola(0.22), Vector3(0,0,-0.3), _bahan_efek(inti))
			for i in range(4):
				bagian.call(_bola(0.28-i*0.05), Vector3(acak.randf_range(-0.15,0.15),acak.randf_range(-0.15,0.15),0.5+i*0.35), bahan)
		"Ice Spear":
			var batang: MeshInstance3D = bagian.call(_lancip(0.22, 2.4), Vector3.ZERO, bahan)
			batang.rotation.x = -PI/2.0
			for i in range(3):
				var sirip: MeshInstance3D = bagian.call(_lancip(0.12, 0.8), Vector3(0,0,0.7), bahan)
				sirip.rotation = Vector3(PI/2.0 - 0.7, 0, TAU*i/3.0)
		_:
			var bilah: MeshInstance3D = bagian.call(_mesh_sabit(), Vector3(0,0,0.8), bahan)
			bilah.scale = Vector3.ONE * (1.3 if nama == "Wind Slash" else 0.9)
	var lampu := OmniLight3D.new()
	lampu.light_color = warna
	lampu.light_energy = 1.5
	lampu.omni_range = 5.0
	p.add_child(lampu)
	var t := p.create_tween()
	t.tween_interval(delay)
	t.tween_callback(p.show)
	t.tween_property(p, "position", to, 0.35)
	for i in range(1,4):
		_percik(from.lerp(to, i/4.0), warna, 3, delay + 0.35*i/4.0)
	t.tween_callback(func():
		_kilat(to, warna, 1.2)
		_percik(to, warna, 14)
		_cincin(to, warna, 2.0, 0.3)
		_damage_near(to, 1.8, s[2])
		p.queue_free())
