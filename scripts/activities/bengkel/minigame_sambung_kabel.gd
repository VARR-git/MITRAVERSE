class_name MinigameSambungKabel
extends MinigameDasar
## MINIGAME 1: SAMBUNG KABEL
## Seret kabel dari terminal kiri ke terminal kanan dengan warna yang sama.
## Ronde 1 = 2 warna, Ronde 2 = 3 warna, Ronde 3 = 4 warna. Urutan terminal kanan diacak tiap ronde.

const PANEL_SCENE := preload("res://aset_bengkel/panel_kabel.glb")
const KABEL_SCENES := {
	"merah": preload("res://aset_bengkel/kabel_merah.glb"),
	"biru": preload("res://aset_bengkel/kabel_biru.glb"),
	"kuning": preload("res://aset_bengkel/kabel_kuning.glb"),
	"hijau": preload("res://aset_bengkel/kabel_hijau.glb"),
}
const TERMINAL_KIRI := {
	"merah": {"node": "terminal_kiri_1_merah", "lampu": 1},
	"biru": {"node": "terminal_kiri_2_biru", "lampu": 2},
	"kuning": {"node": "terminal_kiri_3_kuning", "lampu": 3},
	"hijau": {"node": "terminal_kiri_4_hijau", "lampu": 4},
}
const TERMINAL_KANAN := {
	"biru": "terminal_kanan_1_biru",
	"hijau": "terminal_kanan_2_hijau",
	"merah": "terminal_kanan_3_merah",
	"kuning": "terminal_kanan_4_kuning",
}
const URUTAN_WARNA := ["merah", "biru", "kuning", "hijau"]

const WARNA_RGB := {
	"merah": Color(0.92, 0.18, 0.18),
	"biru": Color(0.16, 0.46, 0.94),
	"kuning": Color(0.96, 0.80, 0.14),
	"hijau": Color(0.18, 0.78, 0.30),
}

@export var penalti_salah: float = 3.0
@export var warna_per_ronde: PackedInt32Array = PackedInt32Array([2, 3, 4])
@export var posisi_panel: Vector3 = Vector3(0.0, 1.02, -0.26)

var _panel: Node3D
var _kabel_nodes: Dictionary = {} # warna -> Node3D
var _posisi_kanan_baku: Array[Vector3] = []
var _ronde_sekarang: int = 0
var _warna_aktif: Array[String] = []
var _tersambung: Dictionary = {} # warna -> bool
var _warna_diseret: String = ""
var _lampu_salah_timer: float = 0.0
var _lampu_salah_nomor: int = 0


func _ready() -> void:
	nama_minigame = "SAMBUNG KABEL"
	instruksi_singkat = "Seret dari terminal kiri ke terminal kanan dengan warna yang SAMA."
	batas_waktu = 60.0
	super._ready()
	_bangun_objek()


func _bangun_objek() -> void:
	_panel = PANEL_SCENE.instantiate() as Node3D
	_panel.name = "PanelKabel"
	_panel.position = posisi_panel
	add_child(_panel)

	# Simpan 4 posisi baku terminal kanan agar bisa diacak tiap ronde dengan menukar posisi node.
	_posisi_kanan_baku.clear()
	for nama_node in ["terminal_kanan_1_biru", "terminal_kanan_2_hijau", "terminal_kanan_3_merah", "terminal_kanan_4_kuning"]:
		var tn := _panel.find_child(nama_node, true, false) as Node3D
		if tn:
			_posisi_kanan_baku.append(tn.position)

	# Tambah hitbox Area3D + material warna tegas pada tiap terminal kiri & kanan
	# (karena di GL Compatibility warna vertex GLB bisa tampak redup tanpa material override).
	for warna in URUTAN_WARNA:
		var mat_term := StandardMaterial3D.new()
		mat_term.albedo_color = WARNA_RGB[warna]
		mat_term.roughness = 0.35
		mat_term.emission_enabled = true
		mat_term.emission = WARNA_RGB[warna]
		mat_term.emission_energy_multiplier = 0.35

		var tk := _panel.find_child(TERMINAL_KIRI[warna]["node"], true, false) as Node3D
		if tk:
			if tk is MeshInstance3D:
				(tk as MeshInstance3D).material_override = mat_term
			_tambah_hitbox_area(tk, "HitKiri_" + warna, Vector3(0.12, 0.12, 0.12), "terminal_kiri", warna)
		var tr := _panel.find_child(TERMINAL_KANAN[warna], true, false) as Node3D
		if tr:
			if tr is MeshInstance3D:
				(tr as MeshInstance3D).material_override = mat_term
			_tambah_hitbox_area(tr, "HitKanan_" + warna, Vector3(0.12, 0.12, 0.12), "terminal_kanan", warna)

		var kn := (KABEL_SCENES[warna] as PackedScene).instantiate() as Node3D
		kn.name = "Kabel_" + warna
		var sil := kn.find_child("kabel", true, false) as MeshInstance3D
		if sil:
			var mat_k := StandardMaterial3D.new()
			mat_k.albedo_color = WARNA_RGB[warna]
			mat_k.roughness = 0.42
			sil.material_override = mat_k
		kn.visible = false
		add_child(kn)
		_kabel_nodes[warna] = kn


func Mulai(kamera: Camera3D, ui: MinigameBengkelUI) -> void:
	super.Mulai(kamera, ui)
	_ronde_sekarang = 0
	_mulai_ronde(0)


func Reset() -> void:
	super.Reset()
	_ronde_sekarang = 0
	_warna_diseret = ""
	_tersambung.clear()
	_lampu_salah_timer = 0.0
	if _panel:
		_semua_lampu_mati(_panel)
	for k in _kabel_nodes.values():
		(k as Node3D).visible = false


func _mulai_ronde(indeks: int) -> void:
	_ronde_sekarang = indeks
	_warna_diseret = ""
	_tersambung.clear()
	_semua_lampu_mati(_panel)
	_acak_terminal_kanan()

	var jumlah_warna: int = clampi(int(warna_per_ronde[indeks]), 1, URUTAN_WARNA.size())
	_warna_aktif.clear()
	for i in range(URUTAN_WARNA.size()):
		var w: String = URUTAN_WARNA[i]
		var aktif := i < jumlah_warna
		if aktif:
			_warna_aktif.append(w)
			_tersambung[w] = false
		var tk := _panel.find_child(TERMINAL_KIRI[w]["node"], true, false) as Node3D
		var tr := _panel.find_child(TERMINAL_KANAN[w], true, false) as Node3D
		if tk:
			tk.visible = aktif
		if tr:
			tr.visible = aktif
		(_kabel_nodes[w] as Node3D).visible = false

	if ui_bengkel:
		ui_bengkel.atur_status("Ronde %d / %d (%d Warna)" % [_ronde_sekarang + 1, warna_per_ronde.size(), jumlah_warna])
		ui_bengkel.tampilkan_feedback("Ronde %d dimulai! Sambungkan %d kabel warna." % [_ronde_sekarang + 1, jumlah_warna], "info")


func _acak_terminal_kanan() -> void:
	var pos_acak := _posisi_kanan_baku.duplicate()
	pos_acak.shuffle()
	var nama_list := ["terminal_kanan_1_biru", "terminal_kanan_2_hijau", "terminal_kanan_3_merah", "terminal_kanan_4_kuning"]
	for i in range(mini(nama_list.size(), pos_acak.size())):
		var tn := _panel.find_child(nama_list[i], true, false) as Node3D
		if tn:
			tn.position = pos_acak[i]


func _process(delta: float) -> void:
	if not sedang_berjalan:
		return
	sisa_waktu -= delta
	if ui_bengkel:
		ui_bengkel.perbarui_timer(sisa_waktu, batas_waktu)
	if _lampu_salah_timer > 0.0:
		_lampu_salah_timer -= delta
		if _lampu_salah_timer <= 0.0 and _lampu_salah_nomor > 0:
			var w: String = URUTAN_WARNA[_lampu_salah_nomor - 1]
			if not _tersambung.get(w, false):
				_atur_warna_lampu(_panel, _lampu_salah_nomor, "mati")
			_lampu_salah_nomor = 0
	if sisa_waktu <= 0.0:
		Selesai(false, "Waktu habis sebelum semua kabel tersambung.")


func _input(event: InputEvent) -> void:
	if not sedang_berjalan:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mulai_seret(event.position)
		else:
			_lepas_seret(event.position)
	elif event is InputEventMouseMotion and _warna_diseret != "":
		_gerak_seret(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_mulai_seret(event.position)
		else:
			_lepas_seret(event.position)
	elif event is InputEventScreenDrag and _warna_diseret != "":
		_gerak_seret(event.position)


func _mulai_seret(pos_layar: Vector2) -> void:
	var hit := _raycast_area(pos_layar)
	if hit.is_empty():
		return
	var area := hit.get("collider") as Area3D
	if area == null or not area.has_meta("terminal_kiri"):
		return
	var warna: String = area.get_meta("terminal_kiri")
	if not _warna_aktif.has(warna) or _tersambung.get(warna, false):
		return
	_warna_diseret = warna
	var kn := _kabel_nodes[warna] as Node3D
	kn.visible = true
	_gerak_seret(pos_layar)
	if AudioManager:
		AudioManager.play_sfx("ui_click", -10.0, 1.15)


func _gerak_seret(pos_layar: Vector2) -> void:
	if _warna_diseret == "":
		return
	var tk := _panel.find_child(TERMINAL_KIRI[_warna_diseret]["node"], true, false) as Node3D
	if tk == null:
		return
	var asal := tk.global_position + _panel.global_transform.basis.z * 0.045
	var normal_panel := _panel.global_transform.basis.z.normalized()
	var bidang := Plane(normal_panel, asal)
	var proyeksi = _proyeksi_ke_bidang(pos_layar, bidang)
	if proyeksi is Vector3:
		_posisi_kabel_antara(_kabel_nodes[_warna_diseret], asal, proyeksi)


func _lepas_seret(pos_layar: Vector2) -> void:
	if _warna_diseret == "":
		return
	var warna_asal := _warna_diseret
	_warna_diseret = ""
	var hit := _raycast_area(pos_layar)
	if not hit.is_empty():
		var area := hit.get("collider") as Area3D
		if area and area.has_meta("terminal_kanan"):
			var warna_tujuan: String = area.get_meta("terminal_kanan")
			coba_sambungkan(warna_asal, warna_tujuan)
			return
	# Dilepas di area kosong -> kabel kembali tanpa penalti.
	(_kabel_nodes[warna_asal] as Node3D).visible = false


## Metode publik agar bisa diuji otomatis maupun dipanggil dari drag-and-drop.
func coba_sambungkan(warna_kiri: String, warna_kanan: String) -> bool:
	if not sedang_berjalan or not _warna_aktif.has(warna_kiri) or _tersambung.get(warna_kiri, false):
		return false
	var nomor_lampu: int = TERMINAL_KIRI[warna_kiri]["lampu"]
	if warna_kiri == warna_kanan:
		_tersambung[warna_kiri] = true
		var tk := _panel.find_child(TERMINAL_KIRI[warna_kiri]["node"], true, false) as Node3D
		var tr := _panel.find_child(TERMINAL_KANAN[warna_kanan], true, false) as Node3D
		var kn := _kabel_nodes[warna_kiri] as Node3D
		if tk and tr and kn:
			kn.visible = true
			var offset := _panel.global_transform.basis.z * 0.045
			_posisi_kabel_antara(kn, tk.global_position + offset, tr.global_position + offset)
		_atur_warna_lampu(_panel, nomor_lampu, "hijau")
		if AudioManager:
			AudioManager.play_sfx("ui_click", -5.0, 1.45)
		if ui_bengkel:
			ui_bengkel.tampilkan_feedback("Benar! Kabel %s terpasang & lampu %d menyala hijau." % [warna_kiri, nomor_lampu], "benar")
		_cek_selesai_ronde()
		return true
	else:
		(_kabel_nodes[warna_kiri] as Node3D).visible = false
		sisa_waktu = maxf(0.0, sisa_waktu - penalti_salah)
		_atur_warna_lampu(_panel, nomor_lampu, "merah")
		_lampu_salah_nomor = nomor_lampu
		_lampu_salah_timer = 0.65
		if AudioManager:
			AudioManager.play_sfx("quest_missed", -8.0, 1.1)
		if ui_bengkel:
			ui_bengkel.perbarui_timer(sisa_waktu, batas_waktu)
			ui_bengkel.tampilkan_feedback("Salah warna! Penalti -%.0f detik." % penalti_salah, "salah")
		if sisa_waktu <= 0.0:
			Selesai(false, "Waktu habis akibat penalti kesalahan sambungan.")
		return false


func _cek_selesai_ronde() -> void:
	for w in _warna_aktif:
		if not _tersambung.get(w, false):
			return
	if _ronde_sekarang + 1 < warna_per_ronde.size():
		_mulai_ronde(_ronde_sekarang + 1)
	else:
		Selesai(true, "Semua 3 ronde (hingga 4 lampu hijau) berhasil diselesaikan!")
