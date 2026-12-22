class_name MinigameDasar
extends Node3D
## Antarmuka dasar untuk seluruh minigame bengkel SMK Mitra Industri MM2100.
## Setiap minigame mewarisi kelas ini dan mengimplementasikan Mulai(), Selesai(), dan Reset().

signal selesai_minigame(menang: bool, sisa_waktu: float, ringkasan: String)

@export var nama_minigame: String = "Minigame Bengkel"
@export var instruksi_singkat: String = ""
@export var batas_waktu: float = 45.0

var sedang_berjalan: bool = false
var sisa_waktu: float = 0.0
var kamera_aktif: Camera3D = null
var ui_bengkel: MinigameBengkelUI = null

# Material override untuk lampu (karena warna asli GLB berupa vertex color).
var _mat_lampu_mati: StandardMaterial3D
var _mat_lampu_hijau: StandardMaterial3D
var _mat_lampu_merah: StandardMaterial3D


func _ready() -> void:
	_siapkan_material_lampu()
	visible = false
	set_process(false)
	set_process_input(false)


func _siapkan_material_lampu() -> void:
	_mat_lampu_mati = StandardMaterial3D.new()
	_mat_lampu_mati.albedo_color = Color(0.45, 0.47, 0.50)
	_mat_lampu_mati.roughness = 0.6

	_mat_lampu_hijau = StandardMaterial3D.new()
	_mat_lampu_hijau.albedo_color = Color(0.18, 0.90, 0.34)
	_mat_lampu_hijau.emission_enabled = true
	_mat_lampu_hijau.emission = Color(0.18, 0.95, 0.35)
	_mat_lampu_hijau.emission_energy_multiplier = 2.4
	_mat_lampu_hijau.roughness = 0.25

	_mat_lampu_merah = StandardMaterial3D.new()
	_mat_lampu_merah.albedo_color = Color(0.92, 0.18, 0.18)
	_mat_lampu_merah.emission_enabled = true
	_mat_lampu_merah.emission = Color(0.98, 0.20, 0.20)
	_mat_lampu_merah.emission_energy_multiplier = 2.4
	_mat_lampu_merah.roughness = 0.25


func Mulai(kamera: Camera3D, ui: MinigameBengkelUI) -> void:
	kamera_aktif = kamera
	ui_bengkel = ui
	Reset()
	visible = true
	sedang_berjalan = true
	sisa_waktu = batas_waktu
	set_process(true)
	set_process_input(true)
	if ui_bengkel:
		ui_bengkel.atur_judul(nama_minigame, instruksi_singkat)
		ui_bengkel.perbarui_timer(sisa_waktu, batas_waktu)


func Selesai(menang: bool, ringkasan: String = "") -> void:
	if not sedang_berjalan:
		return
	sedang_berjalan = false
	set_process(false)
	set_process_input(false)
	if AudioManager:
		AudioManager.play_sfx("quest_complete" if menang else "quest_missed", -5.0)
	selesai_minigame.emit(menang, maxf(sisa_waktu, 0.0), ringkasan)


func Reset() -> void:
	sedang_berjalan = false
	sisa_waktu = batas_waktu
	visible = false
	set_process(false)
	set_process_input(false)


func _atur_warna_lampu(panel_root: Node3D, nomor_lampu: int, status: String) -> void:
	if panel_root == null:
		return
	var lampu := panel_root.find_child("lampu_%d" % nomor_lampu, true, false) as MeshInstance3D
	if lampu == null:
		return
	match status:
		"hijau":
			lampu.material_override = _mat_lampu_hijau
		"merah":
			lampu.material_override = _mat_lampu_merah
		_:
			lampu.material_override = _mat_lampu_mati


func _semua_lampu_mati(panel_root: Node3D) -> void:
	for i in range(1, 5):
		_atur_warna_lampu(panel_root, i, "mati")


func _posisi_kabel_antara(kabel_root: Node3D, titik_a_global: Vector3, titik_b_global: Vector3) -> void:
	if kabel_root == null:
		return
	var delta := titik_b_global - titik_a_global
	var panjang := maxf(delta.length(), 0.04)
	var tengah := (titik_a_global + titik_b_global) * 0.5
	var sumbu_x := delta / panjang
	var sumbu_z := Vector3.BACK
	if absf(sumbu_x.dot(sumbu_z)) > 0.96:
		sumbu_z = Vector3.UP
	var sumbu_y := sumbu_z.cross(sumbu_x).normalized()
	sumbu_z = sumbu_x.cross(sumbu_y).normalized()
	kabel_root.global_transform = Transform3D(Basis(sumbu_x, sumbu_y, sumbu_z), tengah)

	var silinder := kabel_root.find_child("kabel", true, false) as Node3D
	var ujung_a := kabel_root.find_child("ujung_a", true, false) as Node3D
	var ujung_b := kabel_root.find_child("ujung_b", true, false) as Node3D
	if silinder:
		# Mesh silinder bawaan panjangnya ~0.88 m (-0.44..+0.44); skalakan di X sesuai jarak.
		silinder.scale = Vector3(panjang / 0.88, 1.0, 1.0)
	if ujung_a:
		ujung_a.position = Vector3(-panjang * 0.5, 0.0, 0.0)
	if ujung_b:
		ujung_b.position = Vector3(panjang * 0.5, 0.0, 0.0)


func _raycast_area(pos_layar: Vector2, mask_layer: int = 32) -> Dictionary:
	if kamera_aktif == null:
		return {}
	var asal := kamera_aktif.project_ray_origin(pos_layar)
	var arah := kamera_aktif.project_ray_normal(pos_layar)
	var tujuan := asal + arah * 6.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(asal, tujuan, mask_layer)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	return space.intersect_ray(q)


func _proyeksi_ke_bidang(pos_layar: Vector2, bidang: Plane) -> Variant:
	if kamera_aktif == null:
		return null
	var asal := kamera_aktif.project_ray_origin(pos_layar)
	var arah := kamera_aktif.project_ray_normal(pos_layar)
	return bidang.intersects_ray(asal, arah)


func _tambah_hitbox_area(target: Node3D, nama_area: String, ukuran: Vector3, meta_kunci: String, meta_nilai: Variant, layer_mask: int = 32) -> Area3D:
	var lama := target.get_node_or_null(nama_area)
	if lama:
		lama.free()
	var area := Area3D.new()
	area.name = nama_area
	area.collision_layer = layer_mask
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta(meta_kunci, meta_nilai)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ukuran
	cs.shape = box
	area.add_child(cs)
	target.add_child(area)
	return area
