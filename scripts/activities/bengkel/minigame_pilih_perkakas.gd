class_name MinigamePilihPerkakas
extends MinigameDasar
## MINIGAME 3: PILIH PERKAKAS
## Layar menampilkan kartu tugas acak; pemain memilih alat yang tepat sebelum 8 detik habis.
## Total 5 kartu, minimal 4 benar untuk menang. Memakai aset dari res://aset_bengkel/.

const KOTAK_PERKAKAS_SCENE := preload("res://aset_bengkel/kotak_perkakas.glb")
const OBENG_SCENE := preload("res://aset_bengkel/obeng.glb")
const MULTIMETER_SCENE := preload("res://aset_bengkel/multimeter.glb")

const BANK_TUGAS := [
	{"teks": "Kencangkan baut sekrup pada penutup panel kontrol", "alat": "obeng"},
	{"teks": "Buka sekrup casing terminal listrik", "alat": "obeng"},
	{"teks": "Ukur tegangan dan kontinuitas kabel panel", "alat": "multimeter"},
	{"teks": "Periksa apakah jalur kabel mengalami putus (OPEN)", "alat": "multimeter"},
	{"teks": "Potong kelebihan ujung kabel tembaga dengan rapi", "alat": "tang_potong"},
	{"teks": "Kupas dan potong kabel jumper sebelum dipasang", "alat": "tang_potong"},
	{"teks": "Kencangkan mur heksagonal pada rangka mesin", "alat": "kunci_pas"},
	{"teks": "Kendurkan baut mur pengikat dudukan motor", "alat": "kunci_pas"},
]

@export var waktu_per_kartu: float = 8.0
@export var jumlah_kartu: int = 5
@export var minimal_benar: int = 4

var _kotak_perkakas: Node3D
var _alat_nodes: Dictionary = {} # id_alat -> Node3D
var _daftar_kartu: Array[Dictionary] = []
var _indeks_kartu: int = 0
var _sisa_kartu: float = 8.0
var jumlah_benar: int = 0
var jumlah_salah: int = 0


func _ready() -> void:
	nama_minigame = "PILIH PERKAKAS"
	instruksi_singkat = "Baca kartu tugas lalu klik/sentuh perkakas yang tepat di meja (atau tombol alat)."
	batas_waktu = waktu_per_kartu * float(jumlah_kartu)
	super._ready()
	_bangun_objek()


func _bangun_objek() -> void:
	# Kotak perkakas asli dari aset_bengkel
	_kotak_perkakas = KOTAK_PERKAKAS_SCENE.instantiate() as Node3D
	_kotak_perkakas.name = "KotakPerkakas"
	_kotak_perkakas.position = Vector3(0.0, 1.01, -0.18)
	add_child(_kotak_perkakas)

	# 1. Obeng (model asli dari aset_bengkel/obeng.glb)
	var obeng := OBENG_SCENE.instantiate() as Node3D
	obeng.name = "Alat_Obeng"
	obeng.position = Vector3(-0.48, 1.03, 0.14)
	obeng.rotation_degrees = Vector3(90.0, 15.0, 0.0)
	add_child(obeng)
	_tambah_hitbox_area(obeng, "Hit_obeng", Vector3(0.18, 0.28, 0.18), "pilih_alat", "obeng")
	_tambah_label_alat(Vector3(-0.48, 1.15, 0.14), "Obeng")
	_alat_nodes["obeng"] = obeng

	# 2. Multimeter (model asli dari aset_bengkel/multimeter.glb)
	var multi := MULTIMETER_SCENE.instantiate() as Node3D
	multi.name = "Alat_Multimeter"
	multi.position = Vector3(-0.16, 1.01, 0.15)
	multi.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	add_child(multi)
	_tambah_hitbox_area(multi, "Hit_multimeter", Vector3(0.20, 0.24, 0.18), "pilih_alat", "multimeter")
	_tambah_label_alat(Vector3(-0.16, 1.24, 0.15), "Multimeter")
	_alat_nodes["multimeter"] = multi

	# 3. Tang Potong (placeholder berlabel)
	# // TODO: ganti dengan model asli
	var tang := _buat_placeholder_alat("Alat_TangPotong", Color(0.82, 0.22, 0.18), true)
	tang.position = Vector3(0.16, 1.05, 0.15)
	add_child(tang)
	_tambah_hitbox_area(tang, "Hit_tang_potong", Vector3(0.20, 0.16, 0.22), "pilih_alat", "tang_potong")
	_tambah_label_alat(Vector3(0.16, 1.18, 0.15), "Tang Potong")
	_alat_nodes["tang_potong"] = tang

	# 4. Kunci Pas (placeholder berlabel)
	# // TODO: ganti dengan model asli
	var kunci := _buat_placeholder_alat("Alat_KunciPas", Color(0.68, 0.72, 0.76), false)
	kunci.position = Vector3(0.48, 1.05, 0.15)
	add_child(kunci)
	_tambah_hitbox_area(kunci, "Hit_kunci_pas", Vector3(0.20, 0.16, 0.24), "pilih_alat", "kunci_pas")
	_tambah_label_alat(Vector3(0.48, 1.18, 0.15), "Kunci Pas")
	_alat_nodes["kunci_pas"] = kunci


func _buat_placeholder_alat(nama_node: String, warna: Color, pakai_silinder: bool) -> Node3D:
	# // TODO: ganti dengan model asli
	var wadah := Node3D.new()
	wadah.name = nama_node
	var mat_pegangan := StandardMaterial3D.new()
	mat_pegangan.albedo_color = warna
	mat_pegangan.roughness = 0.45
	var mat_besi := StandardMaterial3D.new()
	mat_besi.albedo_color = Color(0.72, 0.75, 0.79)
	mat_besi.metallic = 0.72
	mat_besi.roughness = 0.28

	if pakai_silinder:
		# Siluet tang potong (2 gagang merah + kepala rahang logam)
		for sisi in [-1.0, 1.0]:
			var gagang := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.014
			cm.bottom_radius = 0.016
			cm.height = 0.14
			gagang.mesh = cm
			gagang.material_override = mat_pegangan
			gagang.position = Vector3(sisi * 0.022, 0.0, 0.04)
			gagang.rotation_degrees = Vector3(90.0, sisi * -12.0, 0.0)
			wadah.add_child(gagang)
		var rahang := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.052, 0.022, 0.068)
		rahang.mesh = bm
		rahang.material_override = mat_besi
		rahang.position = Vector3(0.0, 0.0, -0.055)
		wadah.add_child(rahang)
	else:
		# Siluet kunci pas (batang logam + kepala U terbuka)
		var batang := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.028, 0.014, 0.18)
		batang.mesh = bm
		batang.material_override = mat_besi
		wadah.add_child(batang)
		for sisi in [-1.0, 1.0]:
			var rahang := MeshInstance3D.new()
			var rb := BoxMesh.new()
			rb.size = Vector3(0.018, 0.016, 0.048)
			rahang.mesh = rb
			rahang.material_override = mat_besi
			rahang.position = Vector3(sisi * 0.022, 0.0, -0.095)
			wadah.add_child(rahang)
	return wadah


func _tambah_label_alat(pos: Vector3, teks: String) -> void:
	var lbl := Label3D.new()
	lbl.text = teks
	lbl.position = pos
	lbl.pixel_size = 0.0024
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.outline_size = 6
	add_child(lbl)


func Mulai(kamera: Camera3D, ui: MinigameBengkelUI) -> void:
	batas_waktu = waktu_per_kartu * float(jumlah_kartu)
	super.Mulai(kamera, ui)
	jumlah_benar = 0
	jumlah_salah = 0
	_indeks_kartu = 0
	_daftar_kartu = _ambil_kartu_acak()
	if ui_bengkel and not ui_bengkel.tombol_aksi_ditekan.is_connected(_on_aksi_ui):
		ui_bengkel.tombol_aksi_ditekan.connect(_on_aksi_ui)
	_tampilkan_kartu_aktif()


func Reset() -> void:
	if ui_bengkel and ui_bengkel.tombol_aksi_ditekan.is_connected(_on_aksi_ui):
		ui_bengkel.tombol_aksi_ditekan.disconnect(_on_aksi_ui)
	super.Reset()
	_indeks_kartu = 0
	jumlah_benar = 0
	jumlah_salah = 0


func _ambil_kartu_acak() -> Array[Dictionary]:
	var salinan: Array[Dictionary] = []
	for item in BANK_TUGAS:
		salinan.append(item.duplicate())
	salinan.shuffle()
	var hasil: Array[Dictionary] = []
	for i in range(mini(jumlah_kartu, salinan.size())):
		hasil.append(salinan[i])
	return hasil


func _tampilkan_kartu_aktif() -> void:
	if _indeks_kartu >= _daftar_kartu.size():
		var menang := jumlah_benar >= minimal_benar
		var ringkas := "Skor: %d benar dari %d kartu (syarat minimal %d)." % [jumlah_benar, jumlah_kartu, minimal_benar]
		Selesai(menang, ringkas)
		return
	_sisa_kartu = waktu_per_kartu
	var kartu := _daftar_kartu[_indeks_kartu]
	if ui_bengkel:
		ui_bengkel.atur_status("Benar: %d / %d" % [jumlah_benar, jumlah_kartu])
		ui_bengkel.tampilkan_panel_kartu(true, _indeks_kartu + 1, jumlah_kartu, kartu["teks"], _sisa_kartu)


func _process(delta: float) -> void:
	if not sedang_berjalan:
		return
	sisa_waktu = maxf(0.0, sisa_waktu - delta)
	_sisa_kartu -= delta
	if ui_bengkel:
		ui_bengkel.perbarui_timer(_sisa_kartu, waktu_per_kartu)
		if _indeks_kartu < _daftar_kartu.size():
			ui_bengkel.tampilkan_panel_kartu(true, _indeks_kartu + 1, jumlah_kartu, _daftar_kartu[_indeks_kartu]["teks"], _sisa_kartu)
	if _sisa_kartu <= 0.0:
		jumlah_salah += 1
		if AudioManager:
			AudioManager.play_sfx("quest_missed", -8.0)
		if ui_bengkel:
			ui_bengkel.tampilkan_feedback("Waktu kartu habis! Lanjut ke kartu berikutnya.", "salah")
		_indeks_kartu += 1
		_tampilkan_kartu_aktif()


func _input(event: InputEvent) -> void:
	if not sedang_berjalan:
		return
	var pos_layar := Vector2.INF
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos_layar = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos_layar = event.position
	if pos_layar == Vector2.INF:
		return
	var hit := _raycast_area(pos_layar)
	if hit.is_empty():
		return
	var area := hit.get("collider") as Area3D
	if area and area.has_meta("pilih_alat"):
		pilih_alat(area.get_meta("pilih_alat"))


func _on_aksi_ui(aksi_id: String) -> void:
	if not sedang_berjalan:
		return
	if aksi_id.begins_with("alat:"):
		pilih_alat(aksi_id.substr(5))


func kartu_aktif_alat_benar() -> String:
	if _indeks_kartu < _daftar_kartu.size():
		return String(_daftar_kartu[_indeks_kartu]["alat"])
	return ""


## Pilih perkakas (via klik 3D atau tombol UI).
func pilih_alat(id_alat: String) -> bool:
	if not sedang_berjalan or _indeks_kartu >= _daftar_kartu.size():
		return false
	var target_alat := kartu_aktif_alat_benar()
	var benar := id_alat == target_alat
	if benar:
		jumlah_benar += 1
		if AudioManager:
			AudioManager.play_sfx("ui_click", -4.0, 1.4)
		if ui_bengkel:
			ui_bengkel.tampilkan_feedback("Benar! %s cocok untuk tugas ini." % id_alat.replace("_", " ").capitalize(), "benar")
	else:
		jumlah_salah += 1
		if AudioManager:
			AudioManager.play_sfx("quest_missed", -8.0)
		if ui_bengkel:
			ui_bengkel.tampilkan_feedback("Kurang tepat! Seharusnya memakai %s." % target_alat.replace("_", " ").capitalize(), "salah")
	_indeks_kartu += 1
	_tampilkan_kartu_aktif()
	return benar
