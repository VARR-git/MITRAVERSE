extends Control
## Clean Main Menu in Bahasa Indonesia for MITRA: A Day in My Life.

var _guide_panel: PanelContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_build_menu()


func _build_menu() -> void:
	# Deep campus-blue atmospheric backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.16, 0.29, 1.0)
	add_child(bg)

	# Subtle architectural accent stripe (SMK Mitra Industri blue / yellow / red identity)
	var stripe_r := ColorRect.new()
	stripe_r.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	stripe_r.offset_right = 14
	stripe_r.color = Color(0.80, 0.18, 0.18, 1.0)
	add_child(stripe_r)
	var stripe_y := ColorRect.new()
	stripe_y.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	stripe_y.offset_left = 14
	stripe_y.offset_right = 20
	stripe_y.color = Color(0.92, 0.74, 0.22, 1.0)
	add_child(stripe_y)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.11, 0.20, 0.88)
	st.border_color = Color(0.45, 0.68, 0.94, 0.35)
	st.set_border_width_all(1)
	st.set_corner_radius_all(16)
	st.content_margin_left = 44
	st.content_margin_right = 44
	st.content_margin_top = 36
	st.content_margin_bottom = 36
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(440, 0)
	card.add_child(vb)

	var tag := Label.new()
	tag.text = "SIMULASI KEHIDUPAN SEKOLAH • PHASE 1"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", Color(0.58, 0.80, 0.98))
	vb.add_child(tag)

	var title := Label.new()
	title.text = "MITRA: A Day in My Life"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Terinspirasi dari SMK Mitra Industri MM2100\nDisiplin • Tanggung Jawab • Budaya Kerja"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	vb.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vb.add_child(spacer)

	var btn_play := Button.new()
	btn_play.text = "Mulai Hari Sekolah (05:00)"
	btn_play.custom_minimum_size = Vector2(0, 48)
	btn_play.add_theme_font_size_override("font_size", 16)
	btn_play.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -6.0)
		get_tree().change_scene_to_file("res://scenes/main/game_world.tscn")
	)
	vb.add_child(btn_play)

	var btn_guide := Button.new()
	btn_guide.text = "Panduan Kontrol"
	btn_guide.custom_minimum_size = Vector2(0, 42)
	btn_guide.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -8.0)
		_guide_panel.visible = not _guide_panel.visible
	)
	vb.add_child(btn_guide)

	var btn_quit := Button.new()
	btn_quit.text = "Keluar"
	btn_quit.custom_minimum_size = Vector2(0, 42)
	btn_quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(btn_quit)

	_guide_panel = PanelContainer.new()
	_guide_panel.add_theme_stylebox_override("panel", st)
	_guide_panel.visible = false
	vb.add_child(_guide_panel)
	var gl := Label.new()
	gl.text = (
		"WASD: Bergerak  •  Mouse: Kamera\n" +
		"Shift: Lari  •  Space: Lompat\n" +
		"E: Berinteraksi  •  Tab: Jadwal & Quest\n" +
		"Esc: Menu Jeda  •  F12: Alat Uji Developer"
	)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.add_theme_font_size_override("font_size", 13)
	_guide_panel.add_child(gl)
