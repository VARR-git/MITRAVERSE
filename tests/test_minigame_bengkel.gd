extends Node
## Pengujian otomatis sistem Minigame Bengkel (Minigame 1: Sambung Kabel & Minigame 3: Pilih Perkakas)
## + verifikasi kamera tetap berada di dalam Bengkel IoT 2 (bukan menghadap lapangan!).

var lulus: int = 0
var gagal: int = 0
var hasil_event: Array[Dictionary] = []


func _cek(label: String, kondisi: bool, detail: String = "") -> void:
	if kondisi:
		lulus += 1
		print("  [PASS] %s" % label)
	else:
		gagal += 1
		print("  [FAIL] %s %s" % [label, detail])


func _ready() -> void:
	call_deferred("_jalankan_semua")


func _on_minigame_finished(menang: bool, sisa_waktu: float) -> void:
	hasil_event.append({"menang": menang, "sisa_waktu": sisa_waktu})


func _jalankan_semua() -> void:
	print("=== PENGUJIAN OTOMATIS MINIGAME BENGKEL (2 MINIGAME + KAMERA BENGKEL) ===")
	var ps := load("res://scenes/activities/stasiun_bengkel.tscn") as PackedScene
	_cek("stasiun_bengkel.tscn berhasil dimuat", ps != null)
	if ps == null:
		get_tree().quit(1)
		return

	var mgr := ps.instantiate() as MinigameManager
	# Tempatkan di posisi asli Bengkel IoT 2 untuk memastikan kamera memakai koordinat global meja!
	mgr.position = Vector3(-22.8, 0.16, -40.85)
	add_child(mgr)
	mgr.OnMinigameFinished.connect(_on_minigame_finished)
	await get_tree().process_frame

	_cek("MinigameManager memiliki tepat 2 minigame (Sambung Kabel & Pilih Perkakas)",
		mgr.daftar_minigame.size() == 2 and mgr.daftar_minigame[0] is MinigameSambungKabel and mgr.daftar_minigame[1] is MinigamePilihPerkakas)

	# 1. Uji kamera berada di dalam Bengkel IoT 2 (x ~ -22.8, z ~ -40), BUKAN di lapangan (x ~ 0, z ~ 0)!
	mgr.mulai_spesifik(0)
	var cam_pos_1 := mgr.kamera_dekat.global_position
	_cek("Kamera Minigame 1 berada di depan meja Bengkel IoT 2",
		cam_pos_1.distance_to(Vector3(-22.8, 1.56, -39.89)) < 0.25, "pos=%s" % str(cam_pos_1))
	mgr.tutup_minigame()

	mgr.mulai_spesifik(1)
	var cam_pos_3 := mgr.kamera_dekat.global_position
	_cek("Kamera Minigame 3 berada di atas meja Bengkel IoT 2",
		cam_pos_3.distance_to(Vector3(-22.8, 1.72, -39.93)) < 0.25, "pos=%s" % str(cam_pos_3))
	mgr.tutup_minigame()

	# 2. Uji pemilihan acak tidak pernah sama 2x berturut-turut
	var ada_kembar := false
	var prev := -1
	for i in range(12):
		var cur := mgr.mulai_acak()
		if cur == prev:
			ada_kembar = true
		prev = cur
		mgr.tutup_minigame()
	_cek("Pemilihan acak tidak pernah mengulang minigame yang sama 2x berturut-turut", not ada_kembar)

	# 3. Uji MINIGAME 1: SAMBUNG KABEL (Menang 3 ronde + penalti -3 dtk + Kalah)
	hasil_event.clear()
	mgr.mulai_spesifik(0)
	var mg1 := mgr.minigame_aktif as MinigameSambungKabel
	_cek("Minigame 1 panel_kabel terlihat (visible=true)", mg1.visible and mg1._panel != null and mg1._panel.visible)
	var waktu_awal := mg1.sisa_waktu
	mg1.coba_sambungkan("merah", "biru")
	_cek("Minigame 1 salah warna mengurangi waktu 3 detik", is_equal_approx(mg1.sisa_waktu, waktu_awal - 3.0))
	for w in ["merah", "biru"]:
		mg1.coba_sambungkan(w, w)
	for w in ["merah", "biru", "kuning"]:
		mg1.coba_sambungkan(w, w)
	for w in ["merah", "biru", "kuning", "hijau"]:
		mg1.coba_sambungkan(w, w)
	_cek("Minigame 1 MENANG memicu OnMinigameFinished(true, >0)",
		hasil_event.size() == 1 and hasil_event[0]["menang"] == true and hasil_event[0]["sisa_waktu"] > 0.0)
	mgr.tutup_minigame()

	hasil_event.clear()
	mgr.mulai_spesifik(0)
	mg1.sisa_waktu = 0.05
	mg1._process(0.1)
	_cek("Minigame 1 KALAH memicu OnMinigameFinished(false, 0)",
		hasil_event.size() == 1 and hasil_event[0]["menang"] == false and is_equal_approx(hasil_event[0]["sisa_waktu"], 0.0))
	mgr.tutup_minigame()

	# 4. Uji MINIGAME 3: PILIH PERKAKAS (Menang 4/5 & Kalah 2/5)
	hasil_event.clear()
	mgr.mulai_spesifik(1)
	var mg3 := mgr.minigame_aktif as MinigamePilihPerkakas
	_cek("Minigame 3 perkakas terlihat (visible=true)", mg3.visible and mg3._kotak_perkakas != null and mg3._kotak_perkakas.visible)
	for i in range(5):
		var benar := mg3.kartu_aktif_alat_benar()
		if i < 4:
			mg3.pilih_alat(benar)
		else:
			mg3.pilih_alat("obeng" if benar != "obeng" else "multimeter")
	_cek("Minigame 3 skor 4/5 MENANG memicu OnMinigameFinished(true)",
		hasil_event.size() == 1 and hasil_event[0]["menang"] == true)
	mgr.tutup_minigame()

	hasil_event.clear()
	mgr.mulai_spesifik(1)
	for i in range(5):
		var benar := mg3.kartu_aktif_alat_benar()
		if i < 2:
			mg3.pilih_alat(benar)
		else:
			mg3.pilih_alat("obeng" if benar != "obeng" else "multimeter")
	_cek("Minigame 3 skor 2/5 KALAH memicu OnMinigameFinished(false)",
		hasil_event.size() == 1 and hasil_event[0]["menang"] == false)
	mgr.tutup_minigame()

	print("=== RINGKASAN MINIGAME BENGKEL: %d LULUS, %d GAGAL ===" % [lulus, gagal])
	get_tree().quit(0 if gagal == 0 else 1)
