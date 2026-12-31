extends "res://scripts/grafik.gd"

# Tambahan: monster skeleton, kapal bajak laut, rumah, ladang, gunung,
# detail alam (Kenney Nature Kit), karakter lebih tinggi, animasi + efek jurus.

const FOLDER_MUSUH = "res://musuh/"
const FOLDER_BAJAK = "res://bajak_laut/"
const FOLDER_ALAM = "res://alam/"
const UKURAN_KARAKTER = Vector3(0.9, 1.1, 0.9) # lebar, tinggi, tebal (awalnya 0.68).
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
		m.bar.position.y = 2.75
	_hiasan_bajak_laut()
	_hiasan_gunung()
	_air_terjun()
	_hiasan_desa()
	_hiasan_jalan()
	_sumur(Vector3(16,0.6,18))
	_penghalang_lain()
	_pasang_titipan()
	_siapkan_penjaga()
	_buat_warga()
	_buat_layar_misi()
	_siapkan_perlengkapan()
	_tampilan_baru()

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
		(parent.get_child(sudah) as Node3D).scale = UKURAN_KARAKTER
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
		model.scale = UKURAN_KARAKTER
		node.add_child(model)
		var anim := AnimationPlayer.new()
		model.add_child(anim)
		anim.add_animation_library("", _pustaka())
		node.set_meta("anim", anim)
		_mainkan(node, "Idle_A")
	_dasar_penjaga()

func _move_monsters(delta: float) -> void:
	var sebelum: Array = []
	for m in monsters:
		sebelum.append([m.node.position, m.wait > 0.0])
	var jeda_lama := hurt_wait
	hp_sebelum = hp
	if sorot_sisa > 0.0:
		hurt_wait = maxf(hurt_wait, 0.2) # Tidak bisa diserang saat adegan.
		jeda_lama = hurt_wait
	super._move_monsters(delta)
	var penyerang := -1
	if hurt_wait > jeda_lama:
		var dekat := 2.0
		for i in range(monsters.size()):
			var d := _distance(player.position, monsters[i].node.position)
			if monsters[i].wait <= 0.0 and d < dekat:
				dekat = d
				penyerang = i
	# Bos memukul lebih keras.
	if penyerang >= 0 and monsters[penyerang].has("bos"):
		hp = maxi(1, hp - 10)
	if penyerang >= 0:
		_pakai_pertahanan()
	for i in range(monsters.size()):
		var m: Dictionary = monsters[i]
		if not m.node.has_meta("anim") or m.wait > 0.0:
			continue
		m.node.scale = Vector3.ONE
		if m.has("penjaga") and sorot_sisa > 0.0:
			m.node.position = sebelum[i][0]
			continue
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
	if damage > 0:
		# Bonus serangan hanya dari senjata yang sedang dipakai.
		damage += _bonus_senjata()
		if "Tongkat Sihir" in owned:
			damage -= 10
		if "Pedang Besi" in owned:
			damage -= 8
	super._hit(m, damage)
	if m.has("penjaga"):
		m.bar.text = "" if m.has("bos") else "█".repeat(ceili(m.hp / 6.0))
		if m.hp == 0:
			m.wait = 1.0e9 # Tidak muncul lagi.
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
		# Langit-langit dan balok kayu.
		_box(h, Vector3(0,3.85,0), Vector3(6.9,0.1,5.9), Color(0.5,0.32,0.18))
		for x in [-2.2, 0.0, 2.2]:
			_box(h, Vector3(x,3.72,0), Vector3(0.22,0.18,5.6), Color(0.3,0.17,0.08))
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
				_titip_padat("fence_simple", Vector3(x+tepi,GROUND_Y,4.0+k*2.0), 2.0, PI/2.0, true)
		for k in range(12):
			var fx: float = x - 11.0 + k * 2.0
			if absf(fx - x) > 2.0:
				_titip_padat("fence_simple", Vector3(fx,GROUND_Y,23.8), 2.0, 0.0, true)
	for p in [Vector3(48.5,0.6,8),Vector3(49.5,0.6,9.6),Vector3(78,0.6,24)]:
		_titip_padat("log_stack", p, 2.2, PI/2.0, true)
	for p in [Vector3(47.5,0.6,18),Vector3(50,0.6,19),Vector3(19,0.6,8)]:
		_titip_padat("pot_large", p, 0.9)
	_titip("sign", Vector3(46,0.6,26), 1.6, PI)
	_house(Vector3(86,GROUND_Y,18), 0.0, Color(0.62,0.22,0.15), Color(0.35,0.22,0.12))
	_sign(self, Vector3(49,4,27), "LAHAN PERTANIAN")

# ---------- Detail kecil desa ----------
func _rumput() -> void:
	var sudah := get_child_count()
	super._rumput()
	_haluskan_rumput(sudah)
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
				_titip_padat("pot_small", Vector3(x-1.7,GROUND_Y,depan), 0.6)
				_titip("plant_bushDetailed", Vector3(x+3.0,GROUND_Y,depan), 0.9, x)
				if int(absf(x)) % 32 == 4:
					_titip_padat("log_stack", Vector3(x+4.6,GROUND_Y,z+sisi*9.0), 2.0, PI/2.0, true)
	for p in [Vector3(-40,0.6,118),Vector3(30,0.6,91)]:
		_titip_padat("tent_detailedOpen", p + Vector3(4,0,1), 4.0, -PI/2.0, true)
		_titip_padat("campfire_stones", p - Vector3(0,0,3), 1.8, 0.0, true)

# Lentera jalan yang lebih rapi (pengganti kotak acak lama).
func _details() -> void:
	var besi := Color(0.14,0.12,0.12)
	for z in range(-10,141,18):
		for x in [-5.5, 5.5]:
			var arah := -signf(x)
			_box(self, Vector3(x,0.75,z), Vector3(0.45,0.3,0.45), Color(0.45,0.43,0.45))
			_box(self, Vector3(x,2.0,z), Vector3(0.14,2.8,0.14), besi)
			_penghalang(Vector3(x,0.6,z), Vector3(0.45,3.0,0.45))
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
	var warna := Color(0.32,0.66,0.22)
	warna = warna.lerp(Color(0.72,0.52,0.3), smoothstep(5.0,8.0,h+goyang))
	warna = warna.lerp(Color(0.6,0.56,0.66), smoothstep(10.0,13.0,h+goyang))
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
		var letak := Vector3(p.x, _ground_height(p.x,p.y) - t*benam, p.y)
		if t > 1.2 and r > MOUNTAIN_RADIUS - 2.0:
			_titip_padat(_pilih_acak(daftar), letak, t, acak.randf()*TAU)
		else:
			_titip(_pilih_acak(daftar), letak, t, acak.randf()*TAU)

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
		_titip_padat(_pilih_acak(batu), p, acak.randf_range(1.5,2.6), acak.randf()*TAU)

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
			_titip_padat(_pilih_acak(["rock_smallA","rock_smallC","rock_largeA"]), bawah + Vector3(sin(a)*5.2,0,cos(a)*5.2), acak.randf_range(0.6,1.3), a)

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

# ---------- Penghalang (supaya tidak tembus) ----------
func _titip_padat(nama: String, pos: Vector3, tinggi: float, putar := 0.0, pakai_lebar := false) -> void:
	_titip(nama, pos, tinggi, putar, pakai_lebar)
	var kotak: AABB = _data_model(nama)[1]
	var dasar := maxf(kotak.size.x, kotak.size.z) if pakai_lebar else kotak.size.y
	if dasar <= 0.001:
		return
	var u := kotak.size * (tinggi / dasar)
	var tengah := kotak.get_center() * (tinggi / dasar)
	_penghalang(pos + Vector3(tengah.x, 0, tengah.z).rotated(Vector3.UP, putar), Vector3(maxf(u.x*0.9, 0.25), maxf(u.y, 1.0), maxf(u.z*0.9, 0.25)), putar)

func _penghalang_lain() -> void:
	# Tong dan peti desa.
	for z in [30.0, 62.0, 94.0]:
		for x in [-20.0,-36.0,-52.0,-68.0]:
			_penghalang(Vector3(x+4.2,0.6,z-7.0), Vector3(0.9,1.1,0.9))
			_penghalang(Vector3(x+5.15,0.6,z-6.8), Vector3(0.7,0.8,0.7))
	# Obor dan jaring dermaga.
	for z in [146.0,158.0,170.0]:
		for x in [-6.6, 6.6]:
			_penghalang(Vector3(x,0.6,z), Vector3(0.35,2.0,0.35))
	_penghalang(Vector3(-6.6,0.6,143), Vector3(2.0,1.8,0.3))
	# Orang-orangan sawah, jerami, pagar pertanian.
	for x in [30.0, 68.0]:
		_penghalang(Vector3(x,0.6,12), Vector3(0.8,3.0,0.5))
	for p in [Vector3(78,0.6,8),Vector3(79.5,0.6,9),Vector3(20,0.6,4)]:
		_penghalang(p, Vector3(1.4,1.2,1.1))
	_penghalang(Vector3(49,0.6,1.0), Vector3(56.4,1.3,0.25))
	# Api unggun.
	for p in [Vector3(-40,0.6,115),Vector3(30,0.6,88)]:
		_penghalang(p, Vector3(1.9,0.8,1.9))
	# Batu rune, pohon mati, meja penyihir, kristal.
	for p in [Vector3(-10,0.6,-14),Vector3(10,0.6,-14),Vector3(-86,0.6,-10),Vector3(-99,0.6,-12),Vector3(-112,0.6,-40),Vector3(-76,0.6,-58)]:
		_penghalang(p, Vector3(0.9,2.2,0.5))
	for p in [Vector3(-110,0.6,-22),Vector3(-104,0.6,-68),Vector3(-72,0.6,-24)]:
		_penghalang(p, Vector3(0.45,3.0,0.45))
	_penghalang(Vector3(52,0.6,105), Vector3(2.2,1.0,1.4))
	for p in [Vector3(-9,0.6,135),Vector3(10,0.6,90),Vector3(-9,0.6,45),Vector3(10,0.6,5),Vector3(-12,0.6,-12),Vector3(7,22.6,-68)]:
		_penghalang(p, Vector3(0.7,1.8,0.7))

# ---------- Kamera di dalam rumah ----------
func _rumah_pemain() -> Variant:
	if not on_island:
		return null
	for r in RUMAH_MASUK:
		var d: Vector3 = player.position - r
		if absf(d.x) < 3.2 and absf(d.z) < 2.85 and d.y < 3.0:
			return r
	return null

func _camera_follow(delta: float) -> void:
	var rumah: Variant = _rumah_pemain()
	var model: Node3D = player.get_child(1) if player != null else null
	if sorot_sisa > 0.0:
		var pusat: Vector3 = bos.node.position
		var arah := Vector3(player.position.x - pusat.x, 0, player.position.z - pusat.z).normalized()
		var mau := pusat + arah * 9.0 + Vector3.UP * 4.5
		camera.global_position = camera.global_position.lerp(mau, minf(delta * 4.0, 1.0))
		camera.look_at(pusat + Vector3.UP * 2.0, Vector3.UP)
		return
	camera.fov = 75.0 if rumah == null else 85.0
	if rumah == null:
		if model != null:
			model.visible = true
		super._camera_follow(delta)
		return
	var fokus := player.global_position + Vector3.UP * 0.5
	var mundur := Vector3(0, 0, 3.0).rotated(Vector3.UP, camera_yaw)
	var mau := fokus + mundur
	# Kamera selalu di dalam ruangan.
	mau.x = clampf(mau.x, rumah.x - 2.9, rumah.x + 2.9)
	mau.z = clampf(mau.z, rumah.z - 2.4, rumah.z + 2.45)
	mau.y = clampf(player.global_position.y + 1.9 - camera_pitch, rumah.y + 1.6, rumah.y + 2.9)
	camera.global_position = mau
	# Terlalu dekat: sembunyikan badan (jadi sudut pandang orang pertama).
	var datar := Vector2(mau.x - fokus.x, mau.z - fokus.z).length()
	model.visible = datar > 1.0
	var lihat := fokus if datar > 1.0 else mau - mundur.normalized() * 2.0 + Vector3.DOWN * 0.4
	camera.look_at(lihat, Vector3.UP)

func _process(delta: float) -> void:
	super._process(delta)
	for a in atap:
		a[0].visible = true # Atap tidak lagi disembunyikan.
	_urus_misi(delta)
	_process_benda(delta)

# ---------- Cahaya lebih terang, senja tidak terlalu oranye ----------
func _world() -> void:
	super._world()
	for c in get_children():
		if c is WorldEnvironment:
			var langit := c.environment.sky.sky_material as ProceduralSkyMaterial
			langit.sky_top_color = Color(0.22,0.55,0.95)
			langit.sky_horizon_color = Color(0.72,0.9,1.0)
			langit.ground_horizon_color = Color(0.6,0.82,0.9)
			langit.ground_bottom_color = Color(0.2,0.45,0.65)
			c.environment.ambient_light_color = Color(0.74,0.82,0.95)
			c.environment.ambient_light_energy = 0.62
		elif c is DirectionalLight3D:
			c.light_color = Color(1.0,0.95,0.85)
			c.light_energy = 0.82
			c.rotation_degrees = Vector3(-52,-40,0)

# ---------- Tanah dan jalan bertekstur ----------
func _bahan_tanah(a: Color, b: Color, c: Color, halus: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 wa : source_color;
uniform vec3 wb : source_color;
uniform vec3 wc : source_color;
uniform float halus;
varying vec3 dunia;
float acak(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float kabut(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(acak(i), acak(i+vec2(1,0)), f.x), mix(acak(i+vec2(0,1)), acak(i+vec2(1,1)), f.x), f.y); }
void vertex(){ dunia = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float besar = kabut(dunia.xz * 0.07);
	float kecil = kabut(dunia.xz * halus);
	vec3 w = mix(wa, wb, smoothstep(0.3, 0.7, besar));
	w = mix(w, wc, smoothstep(0.62, 0.8, kabut(dunia.xz * 0.19 + 7.0)) * 0.8);
	ALBEDO = w * (0.86 + 0.28 * kecil);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("wa", a)
	m.set_shader_parameter("wb", b)
	m.set_shader_parameter("wc", c)
	m.set_shader_parameter("halus", halus)
	return m

func _island() -> void:
	var sudah := get_child_count()
	super._island()
	var n := 0
	for i in range(sudah, get_child_count()):
		var c := get_child(i)
		if c is MeshInstance3D:
			if n == 0:
				c.material_override = _bahan_tanah(Color(0.88,0.74,0.46), Color(0.83,0.68,0.4), Color(0.92,0.8,0.55), 2.2)
			else:
				c.material_override = _bahan_tanah(Color(0.24,0.55,0.18), Color(0.34,0.64,0.2), Color(0.48,0.62,0.22), 1.3)
			n += 1

func _roads() -> void:
	super._roads()
	var jalan := get_node_or_null("Jaringan_Jalan_Pulau") as MeshInstance3D
	if jalan != null:
		jalan.material_override = _bahan_tanah(Color(0.68,0.47,0.28), Color(0.76,0.55,0.33), Color(0.6,0.42,0.27), 3.0)

# Kerikil di tepi jalan.
func _hiasan_jalan() -> void:
	for j in JALUR:
		var a := Vector2(j[0], j[1])
		var b := Vector2(j[2], j[3])
		var arah := (b - a).normalized()
		var lebar: float = j[4] - 0.3
		var jarak := 0.0
		while jarak < a.distance_to(b):
			for sisi in [-1.0, 1.0]:
				var p: Vector2 = a + arah * jarak + arah.orthogonal() * sisi * (lebar + acak.randf_range(-0.15,0.35))
				if p.distance_to(Vector2(0,MOUNTAIN_CENTER.z)) > MOUNTAIN_RADIUS + 1.0:
					_titip(_pilih_acak(["rock_smallFlatA","rock_smallFlatB","stone_smallFlatA","stone_smallFlatC"]), Vector3(p.x, GROUND_Y, p.y), acak.randf_range(0.35,0.7), acak.randf()*TAU, true)
			jarak += acak.randf_range(1.1, 2.0)

# Rumput dan bunga tidak tumbuh di dalam rumah.
func _bersih(p: Vector2) -> bool:
	for z in [30.0, 62.0, 94.0]:
		for x in [-20.0,-36.0,-52.0,-68.0]:
			if absf(p.x-x) < 4.0 and (absf(p.y-(z-9.0)) < 3.6 or absf(p.y-(z+9.0)) < 3.6):
				return false
	if (absf(p.x+28.0) < 3.6 and absf(p.y-128.0) < 4.0) or (absf(p.x-86.0) < 4.0 and absf(p.y-18.0) < 3.6):
		return false
	return super._bersih(p)

# ---------- Rumput halus ----------
func _rumpun() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(4):
		var sudut := k * 1.7
		var luar := Vector3(cos(sudut), 0, sin(sudut))
		var samping := luar.cross(Vector3.UP) * 0.045
		var pangkal := luar * 0.08
		var tengah := luar * 0.16 + Vector3.UP * (0.22 + 0.03 * k)
		var ujung := luar * 0.32 + Vector3.UP * (0.34 + 0.04 * k)
		for v in [pangkal-samping, pangkal+samping, tengah+samping*0.7,
				pangkal-samping, tengah+samping*0.7, tengah-samping*0.7,
				tengah-samping*0.7, tengah+samping*0.7, ujung]:
			st.add_vertex(v)
	return st.commit()

func _haluskan_rumput(sejak: int) -> void:
	for i in range(sejak, get_child_count()):
		var c := get_child(i)
		if c is MultiMeshInstance3D:
			var lama: Mesh = c.multimesh.mesh
			var bahan := lama.surface_get_material(0) as ShaderMaterial
			if bahan == null:
				continue
			bahan.shader.code = bahan.shader.code.replace("ALBEDO = COLOR.rgb;", "ALBEDO = COLOR.rgb * (0.95 + model.y * 1.3);").replace("void vertex(){", "varying vec3 model;\nvoid vertex(){ model = VERTEX;")
			var baru := _rumpun()
			baru.surface_set_material(0, bahan)
			var banyak: MultiMesh = c.multimesh
			var posisi: Array = []
			var warna: Array = []
			for k in range(banyak.instance_count):
				posisi.append(banyak.get_instance_transform(k))
				warna.append([Color(0.27,0.6,0.16),Color(0.4,0.72,0.2),Color(0.55,0.8,0.24)][k % 3])
			banyak.mesh = baru
			for k in range(banyak.instance_count):
				banyak.set_instance_color(k, warna[k])

# ---------- Sumur dan kios ----------
func _sumur(p: Vector3) -> void:
	var kayu := Color(0.36,0.2,0.09)
	for baris in range(3):
		for i in range(12):
			var a := TAU * (i + 0.5 * (baris % 2)) / 12.0
			var bata := _box(self, p + Vector3(cos(a)*1.0, 0.16 + baris*0.3, sin(a)*1.0), Vector3(0.3,0.28,0.54), Color(0.55,0.56,0.6).darkened(0.08 * ((i + baris) % 3)))
			bata.rotation.y = -a
	_cylinder(self, p + Vector3(0,0.62,0), 0.86, 0.05, Color(0.12,0.4,0.65))
	for x in [-1.05, 1.05]:
		_box(self, p + Vector3(x,1.45,0), Vector3(0.18,2.3,0.18), kayu)
	_box(self, p + Vector3(0,2.15,0), Vector3(2.2,0.14,0.14), kayu.darkened(0.3))
	_box(self, p + Vector3(0,1.7,0), Vector3(0.04,0.8,0.04), Color(0.75,0.68,0.5))
	_cylinder(self, p + Vector3(0,1.22,0), 0.22, 0.32, kayu)
	for sisi in [-1.0, 1.0]:
		var atap_sumur := _box(self, p + Vector3(0,2.85,sisi*0.5), Vector3(2.8,0.12,1.25), Color(0.62,0.24,0.18))
		atap_sumur.rotation.x = sisi * 0.6
	_box(self, p + Vector3(0,3.2,0), Vector3(2.85,0.14,0.18), Color(0.36,0.16,0.12))
	_penghalang(p, Vector3(2.3,1.6,2.3))

func _market() -> void:
	var kain := [Color(0.85,0.25,0.2),Color(0.2,0.45,0.7),Color(0.9,0.65,0.15),Color(0.3,0.58,0.3)]
	var barang := ["crop_pumpkin","crop_melon","crop_carrot","crop_turnip"]
	var kayu := Color(0.45,0.27,0.12)
	var n := 0
	for z in [51.5, 72.5]:
		var depan: float = 1.0 if z < 62.0 else -1.0 # Menghadap jalan.
		for x in [20.0,35.0,50.0,65.0]:
			var dasar := Vector3(x, GROUND_Y, z)
			_solid(self, dasar + Vector3(0,0.55,0), Vector3(4.6,1.1,1.8), kayu)
			_box(self, dasar + Vector3(0,1.15,0), Vector3(5.0,0.12,2.1), kayu.lightened(0.2))
			for i in range(8):
				_box(self, dasar + Vector3(-2.0+i*0.57,0.55,depan*0.93), Vector3(0.08,1.0,0.04), kayu.darkened(0.3))
			for px in [-2.4, 2.4]:
				for pz in [-1.1, 1.1]:
					var tinggi: float = 3.0 if pz*depan < 0.0 else 2.6
					_box(self, dasar + Vector3(px,tinggi*0.5,pz), Vector3(0.16,tinggi,0.16), kayu.darkened(0.35))
					_penghalang(dasar + Vector3(px,0,pz), Vector3(0.25,2.6,0.25))
			# Tenda kain bergaris, miring ke depan.
			for i in range(8):
				var warna: Color = kain[n % 4] if i % 2 == 0 else Color(0.95,0.92,0.84)
				var lembar := _box(self, dasar + Vector3(-2.275+i*0.65,2.88,0), Vector3(0.65,0.08,2.8), warna)
				lembar.rotation.x = depan * 0.17
				_box(self, dasar + Vector3(-2.275+i*0.65,2.5,depan*1.38), Vector3(0.65,0.3,0.05), warna)
			# Dagangan di dalam kotak.
			for k in range(3):
				var peti := dasar + Vector3(-1.55+k*1.55,1.3,0)
				_box(self, peti, Vector3(1.25,0.2,1.15), kayu.darkened(0.15))
				for bx in [-0.3, 0.3]:
					for bz in [-0.27, 0.27]:
						_titip(barang[(n+k) % 4], peti + Vector3(bx,0.1,bz), 0.45, acak.randf()*TAU)
			n += 1
	_sign(self, Vector3(9,5,62), "PASAR", 80)

# Buang cerobong melayang, botol pasar, dan sumur kotak dari versi lama.
func _hiasan() -> void:
	var sudah := get_child_count()
	super._hiasan()
	var buang_ini: Array = []
	for i in range(sudah, get_child_count()):
		var c := get_child(i)
		if c is MeshInstance3D:
			var p: Vector3 = c.position
			var cerobong: bool = c.mesh is BoxMesh and (c.mesh as BoxMesh).size.is_equal_approx(Vector3(0.7,2.0,0.7))
			var pasar: bool = p.x > 17.0 and p.x < 69.0 and (absf(p.z-51.5) < 2.0 or absf(p.z-72.5) < 2.0) and p.y > 1.5
			var sumur: bool = absf(p.x-16.0) < 1.6 and absf(p.z-18.0) < 1.6
			if cerobong or pasar or sumur:
				buang_ini.append(c)
		elif c is CPUParticles3D and is_equal_approx(c.position.y, 6.6):
			buang_ini.append(c)
	for c in buang_ini:
		c.free()

# ---------- Menyesuaikan karakter yang lebih tinggi ----------
func _portrait() -> TextureRect:
	var foto := super._portrait()
	# Kamera foto ada di SubViewport terakhir milik panel profil.
	var view := profile_panel.get_child(profile_panel.get_child_count()-1)
	for c in view.get_children():
		if c is Camera3D:
			c.position = Vector3(0, 0.5, 2.5)
	return foto

func _guide(guide_name: String, p: Vector3, shirt: Color) -> void:
	var sudah := get_child_count()
	super._guide(guide_name, p, shirt)
	for i in range(sudah, get_child_count()):
		for c in get_child(i).get_children():
			if c is Label3D:
				c.position.y = 2.15

# ==========================================================
# 50 warga baru
# ==========================================================
const JUMLAH_WARGA = 50
const JARAK_TAMPIL = 55.0 # Warga lebih jauh dari ini disembunyikan agar ringan.

const UCAPAN = {
	"desa": ["Selamat pagi, petualang!", "Sudah mampir ke pasar hari ini?", "Katanya puncak gunung dijaga tengkorak raksasa.", "Rumah dengan pintu terbuka boleh kamu masuki."],
	"jalan": ["Dermaga ada di selatan, gunung di utara.", "Aku mau ke pelabuhan dulu.", "Hati-hati di ladang monster sebelah barat."],
	"pasar": ["Labu segar! Baru dipetik!", "Wortelnya manis, lho.", "Hari ini pasar ramai sekali.", "Mau beli melon?"],
	"ladang": ["Panen tahun ini bagus.", "Jagungnya sebentar lagi matang.", "Sumur itu airnya paling jernih."],
	"dermaga": ["Ombaknya tenang hari ini.", "Kapal bajak laut itu milikmu?", "Ikan sedang banyak di selatan."],
	"pantai": ["Ada bangkai kapal di pantai barat.", "Matahari terbenamnya indah, ya."],
	"gunung": ["Ikuti jalan berpagar sampai puncak.", "Peti di atas tidak bisa dibuka selama masih dijaga."]
}

var warga: Array[Dictionary] = []

func _buat_warga() -> void:
	# [tempat, titik awal, titik akhir, jumlah]
	var daerah: Array = []
	for z in [30.0, 62.0, 94.0]:
		daerah.append(["desa", Vector2(-14, z-0.8), Vector2(-72, z+0.8), 6])
	daerah.append(["jalan", Vector2(-2.6, 2), Vector2(-2.6, 136), 4])
	daerah.append(["jalan", Vector2(2.6, 136), Vector2(2.6, 2), 4])
	daerah.append(["pasar", Vector2(22, 55), Vector2(66, 55), 4])
	daerah.append(["pasar", Vector2(66, 69), Vector2(22, 69), 4])
	daerah.append(["ladang", Vector2(24, 26.5), Vector2(74, 26.5), 5])
	daerah.append(["dermaga", Vector2(-3, 153), Vector2(3, 173), 5])
	for d in [40.0, 130.0, 250.0, 320.0]:
		var a := deg_to_rad(d)
		var t := deg_to_rad(d + 7.0)
		daerah.append(["pantai", Vector2(sin(a), cos(a)) * 139.0, Vector2(sin(t), cos(t)) * 139.0, 1])
	daerah.append(["gunung", Vector2(-6, -13), Vector2(-12, -14), 1])
	daerah.append(["gunung", Vector2(6, -13), Vector2(12, -14), 1])
	var baju := [Color(0.8,0.3,0.25), Color(0.2,0.55,0.4), Color(0.75,0.55,0.15), Color(0.5,0.3,0.65)]
	var nomor := 0
	for d in daerah:
		var jumlah: int = d[3]
		for i in range(jumlah):
			if nomor >= JUMLAH_WARGA:
				return
			var t := (i + 0.5) / jumlah
			var awal: Vector2 = (d[1] as Vector2).lerp(d[2], t)
			var node := Node3D.new()
			node.position = Vector3(awal.x, GROUND_Y + 0.92, awal.y)
			add_child(node)
			# Campuran tiga model: petualang bertudung, penyihir, dan ksatria.
			var warna: Color = baju[nomor % 4]
			var celana := Color(0.2,0.2,0.3)
			if nomor % 5 == 1:
				celana = Color(0.2,0.2,0.22)
			elif nomor % 5 == 3:
				warna = Color(0.18,0.42,0.85)
			var limbs: Array[Node3D]
			# Lima tampilan bergiliran: dua di antaranya dari folder models.
			if nomor % 5 == 0 or nomor % 5 == 2:
				limbs = _warga_models(node, MODEL_WARGA[(nomor / 5 + nomor % 5 / 2) % 2], nomor)
			if limbs.is_empty():
				limbs = _human(node, warna, celana)
			for mi in node.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var kalimat: Array = UCAPAN[d[0]]
			var w := {"node": node, "limbs": limbs, "name": "Warga", "kalimat": kalimat[nomor % kalimat.size()],
				"a": (d[1] as Vector2).lerp(d[2], maxf(t - 0.5 / jumlah, 0.0)),
				"b": (d[1] as Vector2).lerp(d[2], minf(t + 0.5 / jumlah, 1.0)),
				"maju": nomor % 2 == 0, "diam": nomor % 3 == 0, "waktu": float(nomor), "warga": true}
			node.rotation.y = acak.randf() * TAU
			warga.append(w)
			guides.append(w) # Supaya bisa diajak bicara.
			nomor += 1

# ---------- Model warga dari folder models ----------
const MODEL_WARGA = ["res://models/Barbarian.glb", "res://models/Rogue_Hooded.glb"]
# Senjata disembunyikan supaya warga tidak terlihat mau berkelahi.
const SENJATA = ["1H_Axe", "1H_Axe_Offhand", "2H_Axe", "Barbarian_Round_Shield",
	"Knife", "Knife_Offhand", "1H_Crossbow", "2H_Crossbow", "Throwable"]

func _warga_models(parent: Node3D, file: String, nomor: int) -> Array[Node3D]:
	var limbs: Array[Node3D] = []
	if not ResourceLoader.exists(file):
		return limbs
	var model: Node3D = load(file).instantiate()
	var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	if anim == null:
		model.free()
		return limbs
	model.position.y = -0.92
	model.rotation.y = PI
	model.scale = UKURAN_KARAKTER
	parent.add_child(model)
	for nama in SENJATA:
		var benda: Node3D = model.find_child(nama, true, false)
		if benda:
			benda.visible = false
	# Variasi: sebagian tanpa topi atau jubah, sebagian memegang gelas.
	for pasangan in [["Barbarian_Hat", 3], ["Barbarian_Cape", 2], ["Rogue_Cape", 2]]:
		var benda: Node3D = model.find_child(pasangan[0], true, false)
		if benda:
			benda.visible = nomor % pasangan[1] != 0
	var gelas: Node3D = model.find_child("Mug", true, false)
	if gelas:
		gelas.visible = nomor % 4 == 0
	for nama in ["Idle", "Walking_A"]:
		if anim.has_animation(nama):
			anim.get_animation(nama).loop_mode = Animation.LOOP_LINEAR
	parent.set_meta("anim", anim)
	_mainkan(parent, "Idle_A")
	for i in range(4):
		var kosong := Node3D.new()
		parent.add_child(kosong)
		limbs.append(kosong)
	return limbs

# Model di folder models menamai gerakan diamnya "Idle", bukan "Idle_A".
func _mainkan(node: Node3D, nama: String) -> void:
	if nama == "Idle_A" and node.has_meta("anim"):
		if not (node.get_meta("anim") as AnimationPlayer).has_animation(nama):
			nama = "Idle"
	super._mainkan(node, nama)

func _move_villagers(delta: float) -> void:
	super._move_villagers(delta)
	var pusat: Vector3 = player.position if on_island else ship.position
	for w in warga:
		var node: Node3D = w.node
		var dekat := _distance(node.position, pusat) < JARAK_TAMPIL
		if node.visible != dekat:
			node.visible = dekat
			if node.has_meta("anim"):
				(node.get_meta("anim") as AnimationPlayer).active = dekat
		if not dekat:
			continue
		var jalan := false
		if on_island and _distance(node.position, player.position) < 2.4:
			_face(node, player.position - node.position, delta)
		elif not w.diam:
			var tujuan: Vector2 = w.b if w.maju else w.a
			var ke := Vector3(tujuan.x - node.position.x, 0, tujuan.y - node.position.z)
			if ke.length() < 0.2:
				w.maju = not w.maju
			else:
				node.position += ke.normalized() * minf(1.4 * delta, ke.length())
				_face(node, ke, delta)
				jalan = true
		_mainkan(node, "Walking_A" if jalan else "Idle_A")
		if not node.has_meta("anim"):
			w.waktu += delta * 6.0
			_swing(w.limbs, sin(w.waktu) * 0.45 if jalan else 0.0)

func _near_guide() -> int:
	if on_island:
		for i in range(guides.size()):
			if guides[i].node.visible and _distance(player.global_position, guides[i].node.position) < 2.8:
				return i
	return -1

func _talk() -> void:
	var i := _near_guide()
	if i >= 0 and guides[i].has("warga"):
		_ucap(i, guides[i].kalimat)
	else:
		super._talk()

# ==========================================================
# Penjaga peti di puncak dan misinya
# ==========================================================
const SIMPAN_MISI = "user://misi.cfg"
const HP_BOS = 360
const PETI_GUNUNG = 1

var penjaga: Array[Dictionary] = []
var bos: Dictionary
var misi_aktif := false
var penjaga_kalah := false
var sorot_sisa := 0.0
var pesan_sisa := 0.0
var layar_misi: VBoxContainer
var teks_misi: Label
var bar_bos: ProgressBar

func _dasar_penjaga() -> void:
	var pusat := Vector3(MOUNTAIN_CENTER.x, GROUND_Y + MOUNTAIN_HEIGHT, MOUNTAIN_CENTER.z)
	var daftar := [["Warrior", Vector3(0,0,4.0), 2.0], ["Minion", Vector3(-5,0,2.0), 1.0], ["Minion", Vector3(5,0,2.0), 1.0]]
	for i in range(daftar.size()):
		var node := Node3D.new()
		node.position = pusat + daftar[i][1]
		node.rotation.y = PI # Menghadap arah datangnya pemain.
		add_child(node)
		var file: String = FOLDER_MUSUH + "Skeleton_" + daftar[i][0] + ".glb"
		if ResourceLoader.exists(file):
			var model: Node3D = load(file).instantiate()
			model.rotation.y = PI
			model.scale = UKURAN_KARAKTER * daftar[i][2]
			node.add_child(model)
			var anim := AnimationPlayer.new()
			model.add_child(anim)
			anim.add_animation_library("", _pustaka())
			node.set_meta("anim", anim)
		else:
			_sphere(node, Vector3(0,0.6*daftar[i][2],0), 0.6*daftar[i][2], Color(0.85,0.85,0.75))
		var m := {"node": node, "home": node.position, "wait": 0.0, "time": float(i), "aksi": 0.0, "penjaga": true}
		if i == 0:
			m.bos = true
			bos = m
		monsters.append(m)
		penjaga.append(m)

func _siapkan_penjaga() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SIMPAN_MISI) == OK:
		penjaga_kalah = cfg.get_value("m", "penjaga_kalah", false)
	penjaga_kalah = penjaga_kalah or eggs_found[PETI_GUNUNG]
	for m in penjaga:
		m.bar.position.y = 5.2 if m.has("bos") else 2.75
	_tidurkan_penjaga()

# Sembunyikan penjaga dan isi penuh nyawanya.
func _tidurkan_penjaga() -> void:
	misi_aktif = false
	sorot_sisa = 0.0
	for m in penjaga:
		m.hp = HP_BOS if m.has("bos") else MONSTER_HP
		_hit(m, 0)
		m.wait = 1.0e9
		m.node.visible = false
		m.node.position = m.home
		m.node.rotation.y = PI

func _mulai_misi() -> void:
	misi_aktif = true
	sorot_sisa = 2.6
	joystick = Vector2.ZERO
	for m in penjaga:
		m.wait = 0.0
		m.aksi = 2.6
		m.node.visible = true
		m.bar.visible = true
		_mainkan(m.node, "Spawn_Ground")
		for i in range(3):
			_cincin(m.node.position + Vector3.UP*0.1, Color(0.6,0.2,1.0), 2.0 + i, 0.8, i*0.3)
		_percik(m.node.position + Vector3.UP*0.2, Color(0.45,0.35,0.25), 26, 0.2)
		_kilat(m.node.position + Vector3.UP, Color(0.6,0.2,1.0), 1.8, 0.4)

func _buat_layar_misi() -> void:
	layar_misi = VBoxContainer.new()
	layar_misi.visible = false
	layar_misi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(layar_misi)
	teks_misi = Label.new()
	teks_misi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	teks_misi.add_theme_font_size_override("font_size", 24)
	teks_misi.add_theme_color_override("font_color", Color(1.0,0.85,0.35))
	teks_misi.add_theme_color_override("font_outline_color", Color(0.1,0.05,0.15))
	teks_misi.add_theme_constant_override("outline_size", 8)
	layar_misi.add_child(teks_misi)
	bar_bos = ProgressBar.new()
	bar_bos.custom_minimum_size = Vector2(420, 20)
	bar_bos.show_percentage = false
	bar_bos.max_value = HP_BOS
	bar_bos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bos.add_theme_stylebox_override("background", _style(Color(0.15,0.08,0.12,0.9), 9))
	bar_bos.add_theme_stylebox_override("fill", _style(Color(0.85,0.18,0.28), 9))
	layar_misi.add_child(bar_bos)

func _urus_misi(delta: float) -> void:
	if layar_misi == null:
		return
	if sorot_sisa > 0.0:
		sorot_sisa -= delta
		joystick = Vector2.ZERO
	pesan_sisa = maxf(0.0, pesan_sisa - delta)
	var datar := Vector2(player.position.x - MOUNTAIN_CENTER.x, player.position.z - MOUNTAIN_CENTER.z).length()
	var di_puncak := on_island and datar < SUMMIT_RADIUS and player.position.y > GROUND_Y + MOUNTAIN_HEIGHT - 2.0
	if not penjaga_kalah and not misi_aktif and di_puncak and not bag_open and not profile_open:
		_mulai_misi()
	var sisa := 0
	if misi_aktif:
		for m in penjaga:
			if m.hp > 0:
				sisa += 1
		# Pemain pingsan dan kembali ke dermaga: penjaga pulih.
		if _distance(player.position, PLAYER_SPAWN) < 3.0:
			_tidurkan_penjaga()
		elif sisa == 0:
			misi_aktif = false
			penjaga_kalah = true
			pesan_sisa = 5.0
			var cfg := ConfigFile.new()
			cfg.set_value("m", "penjaga_kalah", true)
			cfg.save(SIMPAN_MISI)
			_status("Penjaga kalah! Sekarang peti bisa dibuka.")
	var tampil := (misi_aktif and datar < SUMMIT_RADIUS + 12.0) or pesan_sisa > 0.0
	layar_misi.visible = tampil and on_island and not bag_open and not profile_open and not skill_panel.visible
	if not layar_misi.visible:
		return
	if misi_aktif:
		teks_misi.text = "MISI: Kalahkan Penjaga Peti (sisa %d)" % sisa
		bar_bos.visible = bos.hp > 0
		bar_bos.value = bos.hp
	else:
		teks_misi.text = "MISI SELESAI! Buka petinya."
		bar_bos.visible = false
	layar_misi.reset_size()
	layar_misi.position = Vector2((get_viewport().get_visible_rect().size.x - layar_misi.size.x) * 0.5, 112)

func _open_chest() -> void:
	if _near_chest() == PETI_GUNUNG and not penjaga_kalah:
		_status("Peti masih dijaga! Kalahkan penjaganya dulu.")
		return
	super._open_chest()

# ==========================================================
# Tampilan cerah ala kartun
# ==========================================================
func _tampilan_baru() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X # Tepi benda tidak bergerigi.
	var bintang := get_node_or_null("Bintang") as Node3D
	if bintang != null:
		bintang.visible = false
	if bahan_laut != null:
		var sh := bahan_laut.shader.duplicate() as Shader
		sh.code = sh.code.replace("vec3(0.9, 0.35, 0.15)", "vec3(0.35, 0.65, 0.8)")
		bahan_laut.shader = sh
		bahan_laut.set_shader_parameter("warna", Color(0.04,0.42,0.68))
		bahan_laut.set_shader_parameter("warna_puncak", Color(0.22,0.72,0.85))
	walk_button.visible = false
	walk_button.position = Vector2(-600,-600)

# ---------- Tombol kartun halus ----------
func _bulat(warna: Color, radius: int, tepi: int) -> StyleBoxFlat:
	var st := _style(warna, radius)
	st.corner_detail = 20 # Lingkaran mulus, tidak bersegi.
	st.anti_aliasing = true
	st.set_border_width_all(tepi)
	st.border_color = Color(1,1,1,0.95)
	st.shadow_color = Color(0.05,0.1,0.25,0.35)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0,4)
	return st

func _gaya(b: Button, d: float, cincin: Color) -> void:
	if b == attack_button:
		d = 140.0
		cincin = Color(1.0,0.45,0.25)
	elif b == jump_button:
		d = 102.0
		cincin = Color(0.2,0.65,1.0)
	elif b == run_button:
		d = 90.0
		cincin = Color(0.3,0.82,0.4)
	elif b in power_buttons:
		d = 86.0
		cincin = Color(0.6,0.42,0.95)
	b.size = Vector2(d,d)
	b.pivot_offset = Vector2(d,d) * 0.5
	for state in ["normal","hover"]:
		b.add_theme_stylebox_override(state, _bulat(cincin, int(d*0.5), 5))
	b.add_theme_stylebox_override("pressed", _bulat(cincin.lightened(0.25), int(d*0.5), 5))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.15,0.1,0.3))
	b.add_theme_constant_override("outline_size", 6)

func _button(label_text: String, button_size: Vector2) -> Button:
	var b := super._button(label_text, button_size)
	var warna := Color(1.0,0.6,0.18)
	if label_text in ["TAS","JURUS","TUTUP"]:
		warna = Color(0.25,0.58,0.95)
	for state in ["normal","hover"]:
		b.add_theme_stylebox_override(state, _bulat(warna, 22, 4))
	b.add_theme_stylebox_override("pressed", _bulat(warna.lightened(0.25), 22, 4))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.2,0.12,0.25))
	b.add_theme_constant_override("outline_size", 6)
	return b

func _bentuk(b: CanvasItem, u: float, titik: Array, warna: Color) -> void:
	var p := PackedVector2Array()
	for t in titik:
		p.append(t * u)
	b.draw_colored_polygon(p, warna)
	p.append(p[0])
	b.draw_polyline(p, Color(0.15,0.1,0.3,0.85), 2.5*u, true)

func _ikon(b: Button, jenis: String) -> void:
	var u := b.size.x / 100.0
	# Kilap di bagian atas tombol.
	b.draw_set_transform(Vector2(50,25)*u, 0.0, Vector2(1.0,0.45))
	b.draw_circle(Vector2.ZERO, 28*u, Color(1,1,1,0.25), true, -1.0, true)
	b.draw_set_transform(Vector2.ZERO)
	var putih := Color(1,1,1)
	match jenis:
		"pedang":
			_bentuk(b,u,[Vector2(75,20),Vector2(73,36),Vector2(47,62),Vector2(38,53),Vector2(59,27)],putih)
			_bentuk(b,u,[Vector2(30,48),Vector2(36,43),Vector2(57,64),Vector2(52,70)],Color(1.0,0.85,0.3))
			_bentuk(b,u,[Vector2(35,59),Vector2(41,65),Vector2(30,76),Vector2(24,70)],Color(0.65,0.4,0.2))
		"lompat":
			_bentuk(b,u,[Vector2(50,20),Vector2(74,46),Vector2(61,46),Vector2(61,64),Vector2(39,64),Vector2(39,46),Vector2(26,46)],putih)
			_bentuk(b,u,[Vector2(30,71),Vector2(70,71),Vector2(70,79),Vector2(30,79)],putih)
		"lari":
			# Sepatu dengan garis angin.
			_bentuk(b,u,[Vector2(40,30),Vector2(57,30),Vector2(60,47),Vector2(76,55),Vector2(80,66),Vector2(77,72),Vector2(38,72),Vector2(36,56)],putih)
			for y in [40.0,52.0,64.0]:
				b.draw_line(Vector2(18,y)*u, Vector2(31,y)*u, putih, 5*u, true)

func _draw_joystick() -> void:
	if bag_open or profile_open:
		return
	var pusat := Vector2(130, ui.size.y - 130)
	if joy_touch != -1:
		pusat = joy_center
	ui.draw_circle(pusat, 82, Color(1,1,1,0.18), true, -1.0, true)
	ui.draw_circle(pusat, 82, Color(1,1,1,0.85), false, 5.0, true)
	var tombol := pusat + joystick * 75
	ui.draw_circle(tombol + Vector2(0,4), 38, Color(0.05,0.1,0.25,0.3), true, -1.0, true)
	ui.draw_circle(tombol, 36, Color(1,1,1), true, -1.0, true)
	ui.draw_circle(tombol, 27, Color(0.3,0.68,1.0), true, -1.0, true)

# Satu tombol Lari: tekan untuk lari, tekan lagi untuk jalan biasa.
func _set_run() -> void:
	running = not running
	_update_mode_buttons()

func _update_mode_buttons() -> void:
	if run_button != null:
		run_button.modulate = Color(1.25,1.25,0.6) if running else Color.WHITE

func _layout_ui() -> void:
	super._layout_ui()
	if skill_button == null:
		return
	var s := get_viewport().get_visible_rect().size
	var pusat := s - Vector2(102,102)
	attack_button.position = pusat - attack_button.size * 0.5
	jump_button.position = pusat + Vector2(-166,18) - jump_button.size * 0.5
	run_button.position = pusat + Vector2(-286,22) - run_button.size * 0.5
	var lengkung := [Vector2(-150,-92),Vector2(-62,-162),Vector2(38,-184)]
	for i in range(power_buttons.size()):
		power_buttons[i].position = pusat + lengkung[i] - power_buttons[i].size * 0.5
	walk_button.position = Vector2(-600,-600)
	if tas != null:
		tas.scale = Vector2.ONE * minf(1.0, minf((s.x-20) / tas.size.x, (s.y-20) / tas.size.y))
		tas.position = (s - tas.size * tas.scale) * 0.5

# ==========================================================
# Senjata, perlengkapan, dan menu Tas
# ==========================================================
const SIMPAN_ALAT = "user://perlengkapan.cfg"
const BAGIAN = ["Senjata","Perisai","Helm","Baju","Sarung Tangan","Celana","Sepatu"]
const WARNA_KULIT = Color(0.78,0.5,0.28)
const WARNA_BESI = Color(0.8,0.88,1.0)
# bagian, serang (tambahan damage), tahan (pengurang luka), info, tempat
const DAFTAR = {
	"Pisau": {"bagian":0, "serang":5, "tahan":0, "info":"Pisau kecil yang ringan.", "tempat":"Desa nelayan"},
	"Kapak": {"bagian":0, "serang":12, "tahan":0, "info":"Kapak penebang kayu. Pukulannya kuat.", "tempat":"Ladang"},
	"Busur Silang": {"bagian":0, "serang":10, "tahan":0, "info":"Menembak monster dari jauh.", "tempat":"Dermaga"},
	"Kapak Besar": {"bagian":0, "serang":18, "tahan":0, "info":"Senjata terkuat di pulau ini.", "tempat":"Puncak gunung"},
	"Pedang Besi": {"bagian":0, "serang":8, "tahan":0, "info":"Pedang besi yang seimbang.", "tempat":"Timur ladang"},
	"Tongkat Sihir": {"bagian":0, "serang":10, "tahan":0, "info":"Tongkat peninggalan penyihir pelaut.", "tempat":"Rumah Penyihir"},
	"Perisai": {"bagian":1, "serang":0, "tahan":4, "info":"Perisai bundar penahan pukulan.", "tempat":"Pasar"},
	"Helm Ksatria": {"bagian":2, "serang":0, "tahan":1, "info":"Helm bawaanmu sejak awal berlayar.", "tempat":"Bawaan"},
	"Helm Besi": {"bagian":2, "serang":0, "tahan":4, "info":"Helm ksatria yang kokoh.", "tempat":"Pantai timur"},
	"Helm Kulit": {"bagian":2, "serang":0, "tahan":2, "info":"Helm kulit yang nyaman.", "tempat":"Peti pelabuhan"},
	"Jubah Pelindung": {"bagian":3, "serang":0, "tahan":5, "info":"Jubah penahan serangan monster.", "tempat":"Rumah Penyihir"},
	"Sarung Kulit": {"bagian":4, "serang":0, "tahan":1, "info":"Melindungi tangan.", "tempat":"Peti gunung"},
	"Celana Kulit": {"bagian":5, "serang":0, "tahan":2, "info":"Celana tebal untuk berpetualang.", "tempat":"Peti gunung"},
	"Sepatu Besi": {"bagian":6, "serang":0, "tahan":2, "info":"Sepatu berlapis besi.", "tempat":"Desa nelayan"},
	"Sepatu Kulit": {"bagian":6, "serang":0, "tahan":1, "info":"Sepatu jalan yang empuk.", "tempat":"Peti pelabuhan"}
}
# Barang yang tergeletak di pulau (diambil dengan berjalan mendekat).
const SEBARAN = {
	"Pisau": Vector2(-11,44), "Kapak": Vector2(60,27), "Busur Silang": Vector2(5,156),
	"Kapak Besar": Vector2(8,-69), "Perisai": Vector2(42,62), "Helm Besi": Vector2(98,92),
	"Sepatu Besi": Vector2(-28,78)
}

var kenakan := ["","","","","","",""]
var benda_peta := {}
var mesh_senjata := {}
var hp_sebelum := 100
var putaran := 0.0
var daftar_tas: GridContainer
var tombol_pakai: Button
var judul_info: Label
var total_info: Label
var tombol_bagian: Array[Button] = []

func _siapkan_perlengkapan() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SIMPAN_ALAT) == OK:
		kenakan = cfg.get_value("alat","kenakan",kenakan)
	else:
		kenakan[2] = "Helm Ksatria"
	if not "Helm Ksatria" in owned:
		owned.append("Helm Ksatria")
	_ambil_mesh(MODEL_WARGA[0], ["1H_Axe","2H_Axe","Barbarian_Round_Shield"])
	_ambil_mesh(MODEL_WARGA[1], ["Knife","1H_Crossbow"])
	for nama in SEBARAN:
		var p: Vector2 = SEBARAN[nama]
		var n := Node3D.new()
		n.position = Vector3(p.x, maxf(_ground_height(p.x,p.y), GROUND_Y), p.y)
		add_child(n)
		var rupa := _rupa(nama)
		rupa.position.y = 1.0
		rupa.scale = Vector3.ONE * 1.2
		n.add_child(rupa)
		var cincin := TorusMesh.new()
		cincin.inner_radius = 0.55
		cincin.outer_radius = 0.72
		var m := _mat(Color(1.0,0.85,0.25))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cincin.material = m
		var lingkar := MeshInstance3D.new()
		lingkar.mesh = cincin
		lingkar.position.y = 0.12
		n.add_child(lingkar)
		var label := Label3D.new()
		label.text = nama
		label.position.y = 2.0
		label.font_size = 40
		label.outline_size = 12
		label.pixel_size = 0.008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end = 22.0
		n.add_child(label)
		n.visible = not nama in owned
		benda_peta[nama] = n
	# Preview karakter di menu Tas.
	_update_bag()
	_pasang_perlengkapan()

func _ambil_mesh(file: String, daftar: Array) -> void:
	if not ResourceLoader.exists(file):
		return
	var model: Node3D = load(file).instantiate()
	for nama in daftar:
		# Simpul bernama itu adalah pegangan tulang; mesh-nya ada di anaknya.
		var n: Node = model.find_child(nama, true, false)
		if n != null and not n is MeshInstance3D and n.get_child_count() > 0:
			n = n.get_child(0)
		if n is MeshInstance3D:
			mesh_senjata[nama] = [n.mesh, n.transform]
	model.free()

func _bagian_model(induk: Node3D, mesh: Mesh, pos: Vector3, warna: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(warna)
	induk.add_child(mi)

func _kotak(ukuran: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = ukuran
	return m

# Bentuk barang. Titik (0,0,0) adalah gagang / tengah barang.
func _rupa(nama: String) -> Node3D:
	var n := Node3D.new()
	var dari := {"Pisau":"Knife", "Kapak":"1H_Axe", "Kapak Besar":"2H_Axe", "Busur Silang":"1H_Crossbow", "Perisai":"Barbarian_Round_Shield"}
	if dari.has(nama) and mesh_senjata.has(dari[nama]):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh_senjata[dari[nama]][0]
		mi.transform = mesh_senjata[dari[nama]][1]
		n.add_child(mi)
	elif nama == "Pedang Besi":
		_bagian_model(n, _kotak(Vector3(0.14,0.85,0.05)), Vector3(0,0.55,0), Color(0.85,0.9,1.0))
		_bagian_model(n, _kotak(Vector3(0.4,0.08,0.1)), Vector3(0,0.12,0), Color(1.0,0.8,0.25))
		_bagian_model(n, _kotak(Vector3(0.08,0.26,0.08)), Vector3(0,-0.04,0), Color(0.45,0.25,0.12))
	elif nama == "Tongkat Sihir":
		_bagian_model(n, _kotak(Vector3(0.09,1.3,0.09)), Vector3(0,0.35,0), Color(0.45,0.25,0.12))
		_bagian_model(n, _bola(0.17), Vector3(0,1.1,0), Color(0.35,0.85,1.0))
	elif nama.begins_with("Helm"):
		_bagian_model(n, _bola(0.32), Vector3.ZERO, WARNA_BESI if nama == "Helm Besi" else WARNA_KULIT)
		_bagian_model(n, _kotak(Vector3(0.1,0.26,0.6)), Vector3(0,0.28,0), Color(0.85,0.25,0.2))
	else:
		for x in [-0.17,0.17]:
			_bagian_model(n, _kotak(Vector3(0.24,0.2,0.42)), Vector3(x,0,0), Color(0.6,0.65,0.75))
	return n

# ---------- Terlihat di karakter ----------
func _pasang_perlengkapan() -> void:
	var model: Array[Node] = [player.get_child(1)]
	for c in profile_panel.get_children():
		if c is SubViewport:
			model.append(c.get_child(0))
	for m in model:
		_kenakan_di(m)

func _tulang(skel: Skeleton3D, nama: String) -> BoneAttachment3D:
	if skel.find_bone(nama) < 0:
		return null
	var a := BoneAttachment3D.new()
	a.bone_name = nama
	a.add_to_group("alat")
	skel.add_child(a)
	return a

func _warnai(model: Node, nama: String, warna: Variant) -> void:
	var mi := model.find_child(nama, true, false) as MeshInstance3D
	if mi == null:
		return
	mi.set_surface_override_material(0, null)
	if warna != null:
		var m := mi.get_active_material(0).duplicate() as BaseMaterial3D
		m.albedo_color = warna
		mi.set_surface_override_material(0, m)

func _kenakan_di(model: Node) -> void:
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	for c in skel.get_children():
		if c.is_in_group("alat"):
			c.free()
	var helm: String = kenakan[2]
	for nama in ["Knight_Helmet","Knight_HelmetVisor"]:
		var bagian := model.find_child(nama, true, false) as Node3D
		if bagian != null:
			bagian.visible = helm == "Helm Besi" or (helm != "" and nama == "Knight_Helmet")
	_warnai(model, "Knight_Helmet", WARNA_KULIT if helm == "Helm Kulit" else null)
	var jubah := model.find_child("Knight_Cape", true, false) as Node3D
	if jubah != null:
		jubah.visible = kenakan[3] != ""
	for nama in ["Knight_Body","Knight_ArmLeft","Knight_ArmRight"]:
		_warnai(model, nama, Color(1.0,0.55,0.6) if kenakan[3] != "" else null)
	for nama in ["Knight_LegLeft","Knight_LegRight"]:
		_warnai(model, nama, WARNA_KULIT if kenakan[5] != "" else null)
	for pasangan in [[0,"handslot.r"],[1,"handslot.l"]]:
		var barang: String = kenakan[pasangan[0]]
		if barang == "":
			continue
		var a := _tulang(skel, pasangan[1])
		if a != null:
			a.add_child(_rupa(barang))
	if kenakan[4] != "":
		for nama in ["hand.l","hand.r"]:
			var a := _tulang(skel, nama)
			if a != null:
				_bagian_model(a, _bola(0.13), Vector3(0,0.05,0), Color(0.55,0.32,0.15))
	if kenakan[6] != "":
		var warna := Color(0.6,0.65,0.75) if kenakan[6] == "Sepatu Besi" else Color(0.55,0.32,0.15)
		for nama in ["foot.l","foot.r"]:
			var a := _tulang(skel, nama)
			if a != null:
				_bagian_model(a, _bola(0.16), Vector3(0,0.05,0), warna)

# ---------- Pengaruh ke pertarungan ----------
func _bonus_senjata() -> int:
	return DAFTAR[kenakan[0]].serang if DAFTAR.has(kenakan[0]) else 0

func _pertahanan() -> int:
	var total := 0
	for barang in kenakan:
		if DAFTAR.has(barang):
			total += DAFTAR[barang].tahan
	return total

func _pakai_pertahanan() -> void:
	var luka := hp_sebelum - hp
	if luka <= 0:
		return
	if "Jubah Pelindung" in owned:
		luka += 5 # Kembalikan potongan lama, dihitung ulang di bawah.
	hp = maxi(1, hp_sebelum - maxi(3, luka - _pertahanan()))

# Busur silang menyerang monster terdekat dari jauh.
func _attack() -> void:
	if kenakan[0] != "Busur Silang":
		super._attack()
		return
	if not on_island or bag_open or profile_open or cast_time > 0.0:
		return
	cast_kind = "tembak"
	cast_time = 0.35
	var sasaran := -1
	var dekat := 11.0
	for i in range(monsters.size()):
		var d := _distance(player.position, monsters[i].node.position)
		if monsters[i].wait <= 0.0 and d < dekat:
			dekat = d
			sasaran = i
	if sasaran < 0:
		return
	var tujuan: Vector3 = monsters[sasaran].node.position
	_face(player.get_child(1), tujuan - player.position, 1.0)
	var panah := _efek(_kotak(Vector3(0.08,0.08,0.6)), player.position + Vector3.UP * 0.3, Color(1.0,0.95,0.6))
	panah.look_at(tujuan + Vector3.UP * 0.3, Vector3.UP)
	var t := create_tween()
	t.tween_property(panah, "position", tujuan + Vector3.UP * 0.3, 0.18)
	t.tween_callback(panah.queue_free)
	_hit(monsters[sasaran], 20)

func _interactions() -> void:
	super._interactions()
	walk_button.visible = false
	if not on_island or bag_open:
		return
	for nama in benda_peta:
		var n: Node3D = benda_peta[nama]
		if n.visible and player.position.distance_to(n.position + Vector3.UP * 0.9) < 1.7:
			_dapat(nama)

func _dapat(nama: String) -> void:
	benda_peta[nama].visible = false
	if not nama in owned:
		owned.append(nama)
	var cfg := ConfigFile.new()
	cfg.set_value("tas","barang",owned)
	cfg.save(ITEMS_SAVE)
	_burst(benda_peta[nama].position + Vector3.UP, Color(1.0,0.85,0.3))
	_status("Dapat %s! Buka TAS untuk memakainya." % nama)
	_update_bag()

# ---------- Menu Tas ----------
func _tombol_tas(induk: Node, pos: Vector2, ukuran: Vector2, warna: Color, aksi: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = ukuran
	b.custom_minimum_size = ukuran
	b.clip_text = true
	for state in ["normal","hover"]:
		b.add_theme_stylebox_override(state, _bulat(warna, 18, 3))
	b.add_theme_stylebox_override("pressed", _bulat(warna.lightened(0.2), 18, 3))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.12,0.1,0.25))
	b.add_theme_constant_override("outline_size", 5)
	b.pressed.connect(aksi)
	induk.add_child(b)
	return b

func _teks(pos: Vector2, ukuran: Vector2, besar: int, warna: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = ukuran
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", besar)
	l.add_theme_color_override("font_color", warna)
	tas.add_child(l)
	return l

func _buat_tas() -> void:
	tas = Panel.new()
	tas.size = Vector2(940,560)
	tas.visible = false
	var latar := _bulat(Color(0.98,0.94,0.84), 30, 6)
	latar.border_color = Color(0.95,0.6,0.2)
	tas.add_theme_stylebox_override("panel", latar)
	ui.add_child(tas)
	var gelap := Color(0.25,0.15,0.1)
	_teks(Vector2(28,14), Vector2(300,40), 30, gelap).text = "TAS"
	var alas := Panel.new()
	alas.position = Vector2(138,66)
	alas.size = Vector2(210,330)
	alas.add_theme_stylebox_override("panel", _bulat(Color(0.55,0.78,0.95), 24, 4))
	tas.add_child(alas)
	var foto := _portrait()
	foto.position = Vector2(138,70)
	foto.size = Vector2(210,320)
	tas.add_child(foto)
	var view := profile_panel.get_child(profile_panel.get_child_count()-1)
	for c in view.get_children():
		if c is Camera3D:
			c.position = Vector3(0,0.2,3.7)
	var letak := [Vector2(22,66),Vector2(362,66),Vector2(22,152),Vector2(362,152),Vector2(22,238),Vector2(362,238),Vector2(22,324)]
	for i in range(BAGIAN.size()):
		var b := _tombol_tas(tas, letak[i], Vector2(104,74), Color(0.55,0.45,0.4), _pilih_bagian.bind(i))
		b.add_theme_font_size_override("font_size", 12)
		b.clip_text = false
		b.draw.connect(_ikon_barang.bind(b, i))
		tombol_bagian.append(b)
	total_info = _teks(Vector2(22,410), Vector2(440,30), 18, gelap)
	var gulir := ScrollContainer.new()
	gulir.position = Vector2(484,66)
	gulir.size = Vector2(434,330)
	gulir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tas.add_child(gulir)
	daftar_tas = GridContainer.new()
	daftar_tas.columns = 3
	daftar_tas.add_theme_constant_override("h_separation", 10)
	daftar_tas.add_theme_constant_override("v_separation", 12)
	gulir.add_child(daftar_tas)
	rak = daftar_tas
	judul_info = _teks(Vector2(28,446), Vector2(560,30), 22, gelap)
	info_tas = _teks(Vector2(28,480), Vector2(600,70), 16, gelap)
	tombol_pakai = _tombol_tas(tas, Vector2(650,466), Vector2(130,64), Color(0.3,0.75,0.35), _aksi_pakai)
	tombol_pakai.add_theme_font_size_override("font_size", 22)
	var tutup := _tombol_tas(tas, Vector2(792,466), Vector2(124,64), Color(0.9,0.35,0.3), _toggle_bag)
	tutup.text = "TUTUP"
	buang = _tombol_tas(tas, Vector2(650,410), Vector2(130,44), Color(0.6,0.45,0.35), _buang_kertas)
	buang.text = "BUANG"
	buang.visible = false
	tombol_pakai.visible = false
	info_tas.text = "Ketuk barang untuk membaca informasinya."

func _ikon_barang(b: Button, i: int) -> void:
	var warna := Color(1.0,0.82,0.35) if kenakan[i] != "" else Color(1,1,1,0.55)
	b.draw_set_transform(Vector2(b.size.x*0.5-24, 4))
	match i:
		0:
			_bentuk(b,0.5,[Vector2(80,8),Vector2(76,26),Vector2(36,66),Vector2(26,56),Vector2(62,18)],warna)
			_bentuk(b,0.5,[Vector2(20,48),Vector2(48,76),Vector2(42,82),Vector2(14,54)],warna)
		1:
			_bentuk(b,0.5,[Vector2(20,12),Vector2(76,12),Vector2(72,56),Vector2(48,80),Vector2(24,56)],warna)
		_:
			var titik: Array = []
			for p in BENTUK[i-2]:
				titik.append(Vector2(p[0],p[1]) * 8.0 + Vector2(8,4))
			_bentuk(b,0.5,titik,warna)
	b.draw_set_transform(Vector2.ZERO)

func _update_bag() -> void:
	if tas == null or daftar_tas == null:
		return
	for i in range(BAGIAN.size()):
		tombol_bagian[i].text = "\n\n" + (BAGIAN[i] if kenakan[i] == "" else kenakan[i])
		tombol_bagian[i].queue_redraw()
	total_info.text = "Serangan +%d     Pertahanan +%d" % [_bonus_senjata(), _pertahanan()]
	for c in daftar_tas.get_children():
		c.queue_free()
	var daftar: Array = []
	for barang in owned:
		daftar.append(barang)
	for i in range(kertas.size()):
		daftar.append("Kertas %d" % (i+1))
	for i in range(5):
		if eggs_found[i]:
			daftar.append("Telur " + EGG_NAMES[i])
	for barang in daftar:
		var warna := Color(0.75,0.55,0.3)
		if DAFTAR.has(barang):
			warna = Color(0.3,0.7,0.4) if barang in kenakan else Color(0.3,0.56,0.9)
		elif barang.begins_with("Telur"):
			warna = Color(0.65,0.45,0.85)
		var b := _tombol_tas(daftar_tas, Vector2.ZERO, Vector2(134,66), warna, _pilih.bind(barang))
		b.text = barang
		b.add_theme_font_size_override("font_size", 14)
		b.mouse_filter = Control.MOUSE_FILTER_PASS # Supaya daftar bisa digeser.

func _pilih(barang: String) -> void:
	dipilih = barang
	judul_info.text = barang
	info_tas.text = ""
	tombol_pakai.visible = DAFTAR.has(barang)
	buang.visible = barang.begins_with("Kertas ") and barang.substr(7).is_valid_int()
	if DAFTAR.has(barang):
		var d: Dictionary = DAFTAR[barang]
		var kuat: String = "Serangan +%d" % d.serang if d.serang > 0 else "Pertahanan +%d" % d.tahan
		info_tas.text = "%s\n%s  |  %s  |  Ditemukan di: %s" % [d.info, BAGIAN[d.bagian], kuat, d.tempat]
		tombol_pakai.text = "LEPAS" if barang in kenakan else "PAKAI"
	elif barang.begins_with("Telur "):
		info_tas.text = "Telur dari peti. Membuka jurus baru di tombol JURUS."
	elif buang.visible:
		info_tas.text = kertas[int(barang.substr(7))-1]
	for item in ITEMS:
		if item[0] == barang and not DAFTAR.has(barang):
			info_tas.text = item[3]

func _pilih_bagian(i: int) -> void:
	if kenakan[i] != "":
		_pilih(kenakan[i])
		return
	judul_info.text = BAGIAN[i]
	info_tas.text = "Belum ada yang dipakai. Cari barangnya di pulau, lalu pilih di daftar."
	tombol_pakai.visible = false
	buang.visible = false

func _aksi_pakai() -> void:
	if not DAFTAR.has(dipilih):
		return
	var i: int = DAFTAR[dipilih].bagian
	kenakan[i] = "" if kenakan[i] == dipilih else dipilih
	var cfg := ConfigFile.new()
	cfg.set_value("alat","kenakan",kenakan)
	cfg.save(SIMPAN_ALAT)
	_pasang_perlengkapan()
	_pilih(dipilih)
	_update_bag()

func _buang_kertas() -> void:
	super._buang_kertas()
	judul_info.text = ""
	buang.visible = false

func _process_benda(delta: float) -> void:
	putaran += delta
	for nama in benda_peta:
		var rupa: Node3D = benda_peta[nama].get_child(0)
		rupa.rotation.y = putaran * 1.8
		rupa.position.y = 1.0 + sin(putaran * 2.5) * 0.12
