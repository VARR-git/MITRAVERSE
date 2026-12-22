class_name MinigameBengkelUI
extends CanvasLayer
## UI terpadu (Timer, Umpan Balik, LCD Multimeter, Kartu Tugas, Hasil Menang/Kalah)
## Mendukung klik mouse maupun sentuhan layar (touch).

signal tombol_keluar_ditekan()
signal tombol_lanjut_ditekan()
signal tombol_aksi_ditekan(aksi_id: String)

var _root: Control
var _lbl_judul: Label
var _lbl_instruksi: Label
var _lbl_status: Label
var _lbl_timer: Label
var _lbl_feedback: Label
var _panel_feedback: PanelContainer

# Panel khusus Multimeter (Minigame 2)
var _panel_multimeter: PanelContainer
var _lbl_lcd: Label
var _lbl_probe_sisa: Label
var _baris_tombol_tandai: HBoxContainer

# Panel khusus Kartu Tugas (Minigame 3)
var _panel_kartu: PanelContainer
var _lbl_kartu_nomor: Label
var _lbl_kartu_tugas: Label
var _lbl_kartu_timer: Label
var _baris_tombol_alat: HBoxContainer

# Panel Hasil Akhir
var _panel_hasil: PanelContainer
var _lbl_hasil_judul: Label
var _lbl_hasil_detail: Label


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_bangun_ui()


func _gaya_kartu(bg: Color, border: Color, radius: int = 10, pad: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad
	st.content_margin_right = pad
	st.content_margin_top = pad - 2
	st.content_margin_bottom = pad - 2
	return st


func _bangun_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- HEADER ATAS ---
	var header := PanelContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 20
	header.offset_right = -20
	header.offset_top = 14
	header.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.06, 0.11, 0.20, 0.88), Color(0.95, 0.78, 0.28, 0.75)))
	_root.add_child(header)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	header.add_child(hbox)

	var vb_kiri := VBoxContainer.new()
	vb_kiri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vb_kiri)

	_lbl_judul = Label.new()
	_lbl_judul.text = "PRAKTIK BENGKEL"
	_lbl_judul.add_theme_font_size_override("font_size", 20)
	_lbl_judul.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	vb_kiri.add_child(_lbl_judul)

	_lbl_instruksi = Label.new()
	_lbl_instruksi.text = ""
	_lbl_instruksi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_instruksi.add_theme_font_size_override("font_size", 13)
	_lbl_instruksi.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	vb_kiri.add_child(_lbl_instruksi)

	_lbl_status = Label.new()
	_lbl_status.text = ""
	_lbl_status.add_theme_font_size_override("font_size", 14)
	_lbl_status.add_theme_color_override("font_color", Color(0.62, 0.84, 1.0))
	hbox.add_child(_lbl_status)

	_lbl_timer = Label.new()
	_lbl_timer.text = "00.0 dtk"
	_lbl_timer.custom_minimum_size = Vector2(120, 0)
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.add_theme_font_size_override("font_size", 24)
	_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	hbox.add_child(_lbl_timer)

	var btn_keluar := Button.new()
	btn_keluar.text = "Keluar [Esc]"
	btn_keluar.custom_minimum_size = Vector2(115, 38)
	btn_keluar.pressed.connect(func(): tombol_keluar_ditekan.emit())
	hbox.add_child(btn_keluar)

	# --- PANEL UMPAN BALIK (BAWAH-TENGAH) ---
	_panel_feedback = PanelContainer.new()
	_panel_feedback.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel_feedback.offset_left = -280
	_panel_feedback.offset_right = 280
	_panel_feedback.offset_top = -66
	_panel_feedback.offset_bottom = -16
	_panel_feedback.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.08, 0.16, 0.28, 0.90), Color(0.45, 0.72, 0.96, 0.8)))
	_panel_feedback.visible = false
	_root.add_child(_panel_feedback)

	_lbl_feedback = Label.new()
	_lbl_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_feedback.add_theme_font_size_override("font_size", 15)
	_lbl_feedback.add_theme_color_override("font_color", Color(1, 1, 1))
	_panel_feedback.add_child(_lbl_feedback)

	# --- PANEL LCD MULTIMETER (MINIGAME 2, KANAN) ---
	_panel_multimeter = PanelContainer.new()
	_panel_multimeter.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel_multimeter.offset_left = -310
	_panel_multimeter.offset_right = -20
	_panel_multimeter.offset_top = -135
	_panel_multimeter.offset_bottom = 135
	_panel_multimeter.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.08, 0.11, 0.16, 0.92), Color(0.95, 0.76, 0.24)))
	_panel_multimeter.visible = false
	_root.add_child(_panel_multimeter)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_panel_multimeter.add_child(mv)

	var m_hdr := Label.new()
	m_hdr.text = "MULTIMETER DIGITAL"
	m_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m_hdr.add_theme_font_size_override("font_size", 13)
	m_hdr.add_theme_color_override("font_color", Color(0.95, 0.80, 0.36))
	mv.add_child(m_hdr)

	var lcd_box := PanelContainer.new()
	lcd_box.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.12, 0.20, 0.15, 1.0), Color(0.28, 0.44, 0.34), 6, 8))
	mv.add_child(lcd_box)

	_lbl_lcd = Label.new()
	_lbl_lcd.text = "SIAP"
	_lbl_lcd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_lcd.add_theme_font_size_override("font_size", 30)
	_lbl_lcd.add_theme_color_override("font_color", Color(0.65, 0.98, 0.72))
	lcd_box.add_child(_lbl_lcd)

	_lbl_probe_sisa = Label.new()
	_lbl_probe_sisa.text = "Sisa Pengukuran: 6"
	_lbl_probe_sisa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_probe_sisa.add_theme_font_size_override("font_size", 13)
	mv.add_child(_lbl_probe_sisa)

	var lbl_tandai := Label.new()
	lbl_tandai.text = "Tandai Kabel Putus:"
	lbl_tandai.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tandai.add_theme_font_size_override("font_size", 13)
	lbl_tandai.add_theme_color_override("font_color", Color(0.96, 0.84, 0.62))
	mv.add_child(lbl_tandai)

	_baris_tombol_tandai = HBoxContainer.new()
	_baris_tombol_tandai.alignment = BoxContainer.ALIGNMENT_CENTER
	_baris_tombol_tandai.add_theme_constant_override("separation", 6)
	mv.add_child(_baris_tombol_tandai)
	for info in [["merah", "Merah"], ["biru", "Biru"], ["kuning", "Kuning"], ["hijau", "Hijau"]]:
		var btn := Button.new()
		btn.text = info[1]
		btn.custom_minimum_size = Vector2(58, 34)
		var id_warna: String = info[0]
		btn.pressed.connect(func(): tombol_aksi_ditekan.emit("tandai:" + id_warna))
		_baris_tombol_tandai.add_child(btn)

	# --- PANEL KARTU TUGAS (MINIGAME 3, BAWAH-TENGAH ATAS) ---
	_panel_kartu = PanelContainer.new()
	_panel_kartu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel_kartu.offset_left = -330
	_panel_kartu.offset_right = 330
	_panel_kartu.offset_top = -230
	_panel_kartu.offset_bottom = -78
	_panel_kartu.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.98, 0.96, 0.90, 0.96), Color(0.10, 0.24, 0.44), 12, 14))
	_panel_kartu.visible = false
	_root.add_child(_panel_kartu)

	var kv := VBoxContainer.new()
	kv.add_theme_constant_override("separation", 6)
	_panel_kartu.add_child(kv)

	var kh := HBoxContainer.new()
	kv.add_child(kh)
	_lbl_kartu_nomor = Label.new()
	_lbl_kartu_nomor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_kartu_nomor.add_theme_font_size_override("font_size", 13)
	_lbl_kartu_nomor.add_theme_color_override("font_color", Color(0.10, 0.24, 0.44))
	kh.add_child(_lbl_kartu_nomor)

	_lbl_kartu_timer = Label.new()
	_lbl_kartu_timer.add_theme_font_size_override("font_size", 15)
	_lbl_kartu_timer.add_theme_color_override("font_color", Color(0.76, 0.16, 0.16))
	kh.add_child(_lbl_kartu_timer)

	_lbl_kartu_tugas = Label.new()
	_lbl_kartu_tugas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_kartu_tugas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_kartu_tugas.add_theme_font_size_override("font_size", 20)
	_lbl_kartu_tugas.add_theme_color_override("font_color", Color(0.08, 0.12, 0.18))
	kv.add_child(_lbl_kartu_tugas)

	_baris_tombol_alat = HBoxContainer.new()
	_baris_tombol_alat.alignment = BoxContainer.ALIGNMENT_CENTER
	_baris_tombol_alat.add_theme_constant_override("separation", 8)
	kv.add_child(_baris_tombol_alat)
	for alat in [["obeng", "Obeng"], ["multimeter", "Multimeter"], ["tang_potong", "Tang Potong"], ["kunci_pas", "Kunci Pas"]]:
		var btn := Button.new()
		btn.text = alat[1]
		btn.custom_minimum_size = Vector2(128, 36)
		var id_alat: String = alat[0]
		btn.pressed.connect(func(): tombol_aksi_ditekan.emit("alat:" + id_alat))
		_baris_tombol_alat.add_child(btn)

	# --- PANEL HASIL MENANG / KALAH ---
	_panel_hasil = PanelContainer.new()
	_panel_hasil.set_anchors_preset(Control.PRESET_CENTER)
	_panel_hasil.offset_left = -240
	_panel_hasil.offset_right = 240
	_panel_hasil.offset_top = -120
	_panel_hasil.offset_bottom = 120
	_panel_hasil.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.07, 0.12, 0.22, 0.96), Color(0.95, 0.78, 0.28), 14, 22))
	_panel_hasil.visible = false
	_root.add_child(_panel_hasil)

	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 12)
	_panel_hasil.add_child(hv)

	_lbl_hasil_judul = Label.new()
	_lbl_hasil_judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_hasil_judul.add_theme_font_size_override("font_size", 26)
	hv.add_child(_lbl_hasil_judul)

	_lbl_hasil_detail = Label.new()
	_lbl_hasil_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_hasil_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_hasil_detail.add_theme_font_size_override("font_size", 15)
	_lbl_hasil_detail.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	hv.add_child(_lbl_hasil_detail)

	var btn_lanjut := Button.new()
	btn_lanjut.text = "Selesai & Kembali"
	btn_lanjut.custom_minimum_size = Vector2(200, 42)
	btn_lanjut.pressed.connect(func(): tombol_lanjut_ditekan.emit())
	hv.add_child(btn_lanjut)


func tampilkan() -> void:
	visible = true
	_panel_hasil.visible = false
	_panel_feedback.visible = false
	_panel_multimeter.visible = false
	_panel_kartu.visible = false


func sembunyikan() -> void:
	visible = false


func atur_judul(judul: String, instruksi: String) -> void:
	_lbl_judul.text = judul
	_lbl_instruksi.text = instruksi


func atur_status(teks: String) -> void:
	_lbl_status.text = teks


func perbarui_timer(sisa: float, maks: float) -> void:
	_lbl_timer.text = "%.1f dtk" % maxf(sisa, 0.0)
	if sisa <= minf(10.0, maks * 0.25):
		_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
	else:
		_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))


func tampilkan_feedback(teks: String, jenis: String = "info") -> void:
	_lbl_feedback.text = teks
	_panel_feedback.visible = teks != ""
	match jenis:
		"benar":
			_panel_feedback.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.08, 0.32, 0.16, 0.94), Color(0.28, 0.88, 0.44)))
		"salah":
			_panel_feedback.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.42, 0.10, 0.10, 0.94), Color(0.96, 0.32, 0.30)))
		_:
			_panel_feedback.add_theme_stylebox_override("panel", _gaya_kartu(Color(0.08, 0.16, 0.28, 0.92), Color(0.45, 0.72, 0.96)))


func tampilkan_panel_multimeter(aktif: bool, bacaan: String = "SIAP", sisa_ukur: int = 6) -> void:
	_panel_multimeter.visible = aktif
	if not aktif:
		return
	_lbl_lcd.text = bacaan
	_lbl_probe_sisa.text = "Sisa Pengukuran: %d" % sisa_ukur
	if bacaan == "OK":
		_lbl_lcd.add_theme_color_override("font_color", Color(0.32, 1.0, 0.48))
	elif bacaan == "OPEN":
		_lbl_lcd.add_theme_color_override("font_color", Color(1.0, 0.34, 0.30))
	else:
		_lbl_lcd.add_theme_color_override("font_color", Color(0.75, 0.92, 0.80))


func tampilkan_panel_kartu(aktif: bool, nomor: int = 1, total: int = 5, tugas: String = "", sisa_kartu: float = 8.0) -> void:
	_panel_kartu.visible = aktif
	if not aktif:
		return
	_lbl_kartu_nomor.text = "KARTU TUGAS %d / %d" % [nomor, total]
	_lbl_kartu_tugas.text = tugas
	_lbl_kartu_timer.text = "%.1f dtk" % maxf(sisa_kartu, 0.0)


func tampilkan_hasil(menang: bool, sisa_waktu: float, ringkasan: String) -> void:
	_panel_multimeter.visible = false
	_panel_kartu.visible = false
	_panel_feedback.visible = false
	_panel_hasil.visible = true
	if menang:
		_lbl_hasil_judul.text = "BERHASIL!"
		_lbl_hasil_judul.add_theme_color_override("font_color", Color(0.36, 0.95, 0.50))
	else:
		_lbl_hasil_judul.text = "BELUM BERHASIL"
		_lbl_hasil_judul.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
	_lbl_hasil_detail.text = "%s\nSisa waktu: %.1f detik" % [ringkasan, maxf(sisa_waktu, 0.0)]
