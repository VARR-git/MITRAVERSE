class_name MinigameManager
extends Node3D
## Pengelola utama minigame meja kerja bengkel di Bengkel IoT 2:
##   0 = Sambung Kabel (Minigame 1)
##   1 = Pilih Perkakas (Minigame 3)
## Memilih secara acak tanpa mengulang dua kali berturut-turut, menempatkan kamera
## close-up di dalam Bengkel IoT (koordinat lokal -> global), dan memancarkan
## OnMinigameFinished(menang: bool, sisaWaktu: float).

signal OnMinigameFinished(menang: bool, sisaWaktu: float)

const MEJA_SCENE := preload("res://aset_bengkel/meja_kerja_bengkel.glb")

@export var prompt_interaksi: String = "Mulai Praktik Bengkel IoT"
## Set ke 0 (Sambung Kabel) atau 1 (Pilih Perkakas) untuk menguji satu per satu. -1 = Acak.
@export_range(-1, 1) var paksa_minigame_indeks: int = -1
@export var posisi_kamera_panel: Vector3 = Vector3(0.0, 1.40, 0.96)
@export var target_kamera_panel: Vector3 = Vector3(0.0, 1.36, -0.26)
@export var posisi_kamera_perkakas: Vector3 = Vector3(0.0, 1.56, 0.92)
@export var target_kamera_perkakas: Vector3 = Vector3(0.0, 1.06, 0.04)

var kamera_dekat: Camera3D
var ui_bengkel: MinigameBengkelUI
var area_interaksi: InteractableArea
var daftar_minigame: Array[MinigameDasar] = []
var minigame_aktif: MinigameDasar = null

var _indeks_terakhir: int = -1
var _pemain_aktif: PlayerController = null
var _sedang_aktif: bool = false
var _waktu_sebelumnya_jeda: bool = false


func _ready() -> void:
	_bangun_meja_dan_kamera()
	_bangun_minigame()


func _bangun_meja_dan_kamera() -> void:
	# Model fisik meja_kerja_bengkel (jangan ubah GLB, pakai apa adanya!)
	var meja := get_node_or_null("MejaKerja") as Node3D
	if meja == null:
		meja = MEJA_SCENE.instantiate() as Node3D
		meja.name = "MejaKerja"
		add_child(meja)

	# Lampu kerja lembut di atas meja agar panel & perkakas terang dan jelas
	if get_node_or_null("LampuMejaKerja") == null:
		var lampu := OmniLight3D.new()
		lampu.name = "LampuMejaKerja"
		lampu.position = Vector3(0.0, 1.85, 0.42)
		lampu.light_color = Color(1.0, 0.98, 0.94)
		lampu.light_energy = 1.35
		lampu.omni_range = 4.2
		add_child(lampu)

	# Collider sederhana meja kerja (layer 1)
	if get_node_or_null("MejaCollider") == null:
		var sb := StaticBody3D.new()
		sb.name = "MejaCollider"
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.60, 1.00, 0.75)
		cs.shape = box
		cs.position = Vector3(0.0, 0.50, 0.025)
		sb.add_child(cs)
		add_child(sb)

	# Area interaksi (layer 4)
	area_interaksi = get_node_or_null("InteractableMeja") as InteractableArea
	if area_interaksi == null:
		area_interaksi = InteractableArea.new()
		area_interaksi.name = "InteractableMeja"
		area_interaksi.interaction_id = "MinigameBengkel"
		area_interaksi.prompt_text = prompt_interaksi
		area_interaksi.position = Vector3(0.0, 1.0, 0.78)
		var cs := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 1.75
		cs.shape = sph
		area_interaksi.add_child(cs)
		add_child(area_interaksi)
	if not area_interaksi.interacted.is_connected(_on_meja_diinteraksi):
		area_interaksi.interacted.connect(_on_meja_diinteraksi)

	# Kamera close-up meja kerja (tetap di dalam Bengkel IoT menggunakan to_global!)
	kamera_dekat = get_node_or_null("KameraMejaKerja") as Camera3D
	if kamera_dekat == null:
		kamera_dekat = Camera3D.new()
		kamera_dekat.name = "KameraMejaKerja"
		kamera_dekat.fov = 56.0
		add_child(kamera_dekat)
	_arahkan_kamera_lokal(posisi_kamera_panel, target_kamera_panel)

	# UI terpadu
	ui_bengkel = get_node_or_null("MinigameBengkelUI") as MinigameBengkelUI
	if ui_bengkel == null:
		ui_bengkel = MinigameBengkelUI.new()
		ui_bengkel.name = "MinigameBengkelUI"
		add_child(ui_bengkel)
	if not ui_bengkel.tombol_keluar_ditekan.is_connected(tutup_minigame):
		ui_bengkel.tombol_keluar_ditekan.connect(tutup_minigame)
	if not ui_bengkel.tombol_lanjut_ditekan.is_connected(tutup_minigame):
		ui_bengkel.tombol_lanjut_ditekan.connect(tutup_minigame)


func _arahkan_kamera_lokal(pos_lokal: Vector3, target_lokal: Vector3) -> void:
	if kamera_dekat == null:
		return
	if is_inside_tree():
		kamera_dekat.look_at_from_position(to_global(pos_lokal), to_global(target_lokal), Vector3.UP)
	else:
		kamera_dekat.position = pos_lokal


func _bangun_minigame() -> void:
	daftar_minigame.clear()
	var mg1 := _pastikan_anak("MinigameSambungKabel", MinigameSambungKabel)
	var mg3 := _pastikan_anak("MinigamePilihPerkakas", MinigamePilihPerkakas)
	daftar_minigame = [mg1, mg3]
	for mg in daftar_minigame:
		if not mg.selesai_minigame.is_connected(_on_minigame_selesai):
			mg.selesai_minigame.connect(_on_minigame_selesai)


func _pastikan_anak(nama: String, kelas: Script) -> MinigameDasar:
	var n := get_node_or_null(nama) as MinigameDasar
	if n == null:
		n = kelas.new() as MinigameDasar
		n.name = nama
		add_child(n)
	return n


func _on_meja_diinteraksi(aktor: Node3D) -> void:
	if _sedang_aktif:
		return
	_pemain_aktif = aktor as PlayerController
	if paksa_minigame_indeks >= 0 and paksa_minigame_indeks < daftar_minigame.size():
		mulai_spesifik(paksa_minigame_indeks, _pemain_aktif)
	else:
		mulai_acak(_pemain_aktif)


func pilih_indeks_acak() -> int:
	var kandidat: Array[int] = []
	for i in range(daftar_minigame.size()):
		if i != _indeks_terakhir:
			kandidat.append(i)
	if kandidat.is_empty():
		return 0
	return kandidat[randi() % kandidat.size()]


func mulai_acak(pemain: PlayerController = null) -> int:
	var idx := pilih_indeks_acak()
	mulai_spesifik(idx, pemain)
	return idx


func mulai_spesifik(indeks: int, pemain: PlayerController = null) -> void:
	if indeks < 0 or indeks >= daftar_minigame.size():
		return
	if pemain != null:
		_pemain_aktif = pemain
	_indeks_terakhir = indeks
	_sedang_aktif = true

	if GameTimeManager:
		_waktu_sebelumnya_jeda = GameTimeManager.is_paused
		GameTimeManager.pause_time()

	if _pemain_aktif:
		_pemain_aktif.set_controls_active(false)
		_pemain_aktif.model_pivot.visible = false
	_set_hud_utama_tersembunyi(true)

	# Arahkan kamera sesuai minigame dalam koordinat GLOBAL meja kerja di Bengkel IoT 2!
	if indeks == 0:
		_arahkan_kamera_lokal(posisi_kamera_panel, target_kamera_panel)
	else:
		_arahkan_kamera_lokal(posisi_kamera_perkakas, target_kamera_perkakas)
	kamera_dekat.make_current()
	ui_bengkel.tampilkan()

	for mg in daftar_minigame:
		mg.Reset()
	minigame_aktif = daftar_minigame[indeks]
	minigame_aktif.Mulai(kamera_dekat, ui_bengkel)


func _on_minigame_selesai(menang: bool, sisa_waktu: float, ringkasan: String) -> void:
	if ui_bengkel:
		ui_bengkel.tampilkan_hasil(menang, sisa_waktu, ringkasan)
	OnMinigameFinished.emit(menang, sisa_waktu)
	if QuestManager:
		var judul := "Praktik Bengkel Berhasil!" if menang else "Praktik Bengkel Selesai"
		QuestManager.notification_requested.emit(judul, ringkasan, "success" if menang else "warning")


func tutup_minigame() -> void:
	if not _sedang_aktif:
		return
	_sedang_aktif = false
	if minigame_aktif:
		minigame_aktif.Reset()
		minigame_aktif = null
	if ui_bengkel:
		ui_bengkel.sembunyikan()
	if kamera_dekat:
		kamera_dekat.current = false
	if _pemain_aktif:
		_pemain_aktif.model_pivot.visible = true
		_pemain_aktif.camera.make_current()
		_pemain_aktif.set_controls_active(true)
	_set_hud_utama_tersembunyi(false)
	if GameTimeManager and not _waktu_sebelumnya_jeda:
		GameTimeManager.resume_time()


func sedang_bermain() -> bool:
	return _sedang_aktif


func _unhandled_input(event: InputEvent) -> void:
	if _sedang_aktif and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		tutup_minigame()


func _set_hud_utama_tersembunyi(sembunyi: bool) -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var hud := scene_root.get_node_or_null("HUD") as HUDController
	if hud:
		hud.set_worksheet_mode(sembunyi)
