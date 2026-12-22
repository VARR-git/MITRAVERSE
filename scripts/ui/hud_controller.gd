class_name HUDController
extends CanvasLayer

var _play_hud: Control
## Clean, modern educational game HUD in Bahasa Indonesia.
## Includes: Clock/Day, Active Quest card, Interaction prompt, Toast notifications,
## Daily Schedule/Quest panel (Tab), Pause Menu (Esc), Settings, Controls Guide,
## Daily Report screen, and Developer Debug Tools (F12).

@export var world_controller: GameWorldController
@export var player: PlayerController

var _lbl_time: Label
var _lbl_day: Label
var _lbl_phase: Label
var _lbl_quest_title: Label
var _lbl_quest_desc: Label
var _lbl_prompt: Label
var _prompt_panel: PanelContainer
var _toast_panel: PanelContainer
var _lbl_toast_title: Label
var _lbl_toast_msg: Label
var _toast_timer: float = 0.0

var _schedule_panel: PanelContainer
var _schedule_list: VBoxContainer
var _quest_list: VBoxContainer

var _pause_panel: PanelContainer
var _settings_panel: PanelContainer
var _report_panel: PanelContainer
var _report_body: Label

var _debug_panel: PanelContainer
var _debug_npc_label: Label
var _worksheet_mode: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameTimeManager.time_changed.connect(_on_time_changed)
	DailyScheduleManager.schedule_phase_changed.connect(_on_phase_changed)
	QuestManager.quests_updated.connect(_refresh_quest_display)
	QuestManager.notification_requested.connect(_show_toast)
	GameState.day_completed.connect(_show_daily_report)
	if player:
		player.interaction_target_changed.connect(_on_prompt_changed)
	_on_time_changed(GameTimeManager.total_minutes, GameTimeManager.get_hour(), GameTimeManager.get_minute())
	_refresh_quest_display()
	_refresh_schedule_list()


func _make_card_style(bg: Color, border: Color = Color(1, 1, 1, 0.14), radius: int = 10) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	return st


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_play_hud = Control.new()
	_play_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_play_hud)

	# --- TOP-LEFT: Clock & Day Card ---
	var clock_card := PanelContainer.new()
	clock_card.position = Vector2(20, 18)
	clock_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.13, 0.22, 0.82)))
	_play_hud.add_child(clock_card)
	var clock_vb := VBoxContainer.new()
	clock_vb.add_theme_constant_override("separation", 2)
	clock_card.add_child(clock_vb)
	_lbl_time = Label.new()
	_lbl_time.text = "05:00"
	_lbl_time.add_theme_font_size_override("font_size", 32)
	_lbl_time.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	clock_vb.add_child(_lbl_time)
	_lbl_day = Label.new()
	_lbl_day.text = GameState.day_name
	_lbl_day.add_theme_font_size_override("font_size", 13)
	_lbl_day.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96))
	clock_vb.add_child(_lbl_day)
	_lbl_phase = Label.new()
	_lbl_phase.text = "Persiapan di Rumah"
	_lbl_phase.add_theme_font_size_override("font_size", 12)
	_lbl_phase.add_theme_color_override("font_color", Color(0.95, 0.80, 0.42))
	clock_vb.add_child(_lbl_phase)

	# --- TOP-RIGHT: Active Daily Quest Card ---
	var q_card := PanelContainer.new()
	q_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	q_card.offset_left = -360
	q_card.offset_right = -20
	q_card.offset_top = 18
	q_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.13, 0.22, 0.82)))
	_play_hud.add_child(q_card)
	var q_vb := VBoxContainer.new()
	q_vb.add_theme_constant_override("separation", 3)
	q_card.add_child(q_vb)
	var q_hdr := Label.new()
	q_hdr.text = "TUGAS HARIAN  ·  TAB: JADWAL"
	q_hdr.add_theme_font_size_override("font_size", 11)
	q_hdr.add_theme_color_override("font_color", Color(0.56, 0.78, 0.98))
	q_vb.add_child(q_hdr)
	_lbl_quest_title = Label.new()
	_lbl_quest_title.text = "Persiapan sebelum berangkat"
	_lbl_quest_title.add_theme_font_size_override("font_size", 15)
	_lbl_quest_title.add_theme_color_override("font_color", Color(0.98, 0.98, 0.98))
	_lbl_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_vb.add_child(_lbl_quest_title)
	_lbl_quest_desc = Label.new()
	_lbl_quest_desc.text = ""
	_lbl_quest_desc.add_theme_font_size_override("font_size", 12)
	_lbl_quest_desc.add_theme_color_override("font_color", Color(0.80, 0.85, 0.92))
	_lbl_quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_vb.add_child(_lbl_quest_desc)

	# --- BOTTOM-CENTER: Interaction Prompt ---
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -180
	_prompt_panel.offset_right = 180
	_prompt_panel.offset_top = -78
	_prompt_panel.offset_bottom = -34
	_prompt_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.16, 0.28, 0.88), Color(0.92, 0.76, 0.32, 0.75)))
	_prompt_panel.visible = false
	_play_hud.add_child(_prompt_panel)
	_lbl_prompt = Label.new()
	_lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_prompt.add_theme_font_size_override("font_size", 15)
	_lbl_prompt.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_prompt_panel.add_child(_lbl_prompt)

	# --- BOTTOM-LEFT: Minimal Key Hints ---
	var hint := Label.new()
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 20
	hint.offset_top = -34
	hint.offset_bottom = -12
	hint.text = "WASD: Gerak  |  Shift: Lari  |  Space: Lompat  |  E: Interaksi  |  Tab: Jadwal  |  Esc: Jeda"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 0.78))
	_play_hud.add_child(hint)

	# --- BOTTOM-CENTER: Toast Notification ---
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.offset_left = -220
	_toast_panel.offset_right = 220
	_toast_panel.offset_top = -184
	_toast_panel.offset_bottom = -90
	_toast_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.10, 0.22, 0.34, 0.92), Color(0.45, 0.78, 0.96, 0.8)))
	_toast_panel.visible = false
	_play_hud.add_child(_toast_panel)
	var tvb := VBoxContainer.new()
	_toast_panel.add_child(tvb)
	_lbl_toast_title = Label.new()
	_lbl_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_toast_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_toast_title.add_theme_font_size_override("font_size", 14)
	_lbl_toast_title.add_theme_color_override("font_color", Color(0.98, 0.92, 0.62))
	tvb.add_child(_lbl_toast_title)
	_lbl_toast_msg = Label.new()
	_lbl_toast_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_toast_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_toast_msg.add_theme_font_size_override("font_size", 13)
	_lbl_toast_msg.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	tvb.add_child(_lbl_toast_msg)

	# --- SCHEDULE & QUESTS PANEL (Tab) ---
	_schedule_panel = _create_overlay_panel(root, Vector2(780, 500))
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 10)
	_schedule_panel.add_child(svb)
	var s_title := Label.new()
	s_title.text = "JADWAL HARIAN & DAFTAR QUEST — SMK MITRA INDUSTRI MM2100"
	s_title.add_theme_font_size_override("font_size", 18)
	s_title.add_theme_color_override("font_color", Color(0.95, 0.84, 0.48))
	svb.add_child(s_title)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(hb)
	var sc_l := ScrollContainer.new()
	sc_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sc_l)
	_schedule_list = VBoxContainer.new()
	_schedule_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_l.add_child(_schedule_list)
	var sc_r := ScrollContainer.new()
	sc_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sc_r)
	_quest_list = VBoxContainer.new()
	_quest_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_r.add_child(_quest_list)
	var btn_close_s := Button.new()
	btn_close_s.text = "Tutup [Tab]"
	btn_close_s.pressed.connect(func(): _toggle_panel(_schedule_panel))
	svb.add_child(btn_close_s)

	# --- PAUSE MENU (Esc) ---
	_pause_panel = _create_overlay_panel(root, Vector2(360, 340))
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 10)
	_pause_panel.add_child(pvb)
	var p_hdr := Label.new()
	p_hdr.text = "MENU JEDA"
	p_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_hdr.add_theme_font_size_override("font_size", 22)
	pvb.add_child(p_hdr)
	_add_btn(pvb, "Lanjutkan", func(): _close_all_panels())
	_add_btn(pvb, "Pengaturan", func(): _show_sub_panel(_settings_panel))
	_add_btn(pvb, "Ulangi Hari", func():
		_close_all_panels()
		if world_controller: world_controller.start_new_day()
	)
	_add_btn(pvb, "Kembali ke Menu Utama", func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
	)

	# --- SETTINGS PANEL ---
	_settings_panel = _create_overlay_panel(root, Vector2(420, 340))
	var stvb := VBoxContainer.new()
	stvb.add_theme_constant_override("separation", 10)
	_settings_panel.add_child(stvb)
	var st_hdr := Label.new()
	st_hdr.text = "PENGATURAN"
	st_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_hdr.add_theme_font_size_override("font_size", 20)
	stvb.add_child(st_hdr)
	var qlbl := Label.new()
	qlbl.text = "Kualitas Grafis:"
	stvb.add_child(qlbl)
	var qopt := OptionButton.new()
	qopt.add_item("Rendah (Low)", 0)
	qopt.add_item("Sedang (Medium)", 1)
	qopt.add_item("Tinggi (High)", 2)
	qopt.selected = GameState.graphics_quality
	qopt.item_selected.connect(func(i: int): GameState.set_graphics_quality(i))
	stvb.add_child(qopt)
	var vlbl := Label.new()
	vlbl.text = "Volume Suara:"
	stvb.add_child(vlbl)
	var vs := HSlider.new()
	vs.min_value = 0.0; vs.max_value = 1.0; vs.step = 0.05; vs.value = GameState.master_volume
	vs.value_changed.connect(func(v: float):
		GameState.master_volume = v
		AudioManager.update_volume()
	)
	stvb.add_child(vs)
	_add_btn(stvb, "Kembali", func(): _show_sub_panel(_pause_panel))

	# --- DAILY REPORT PANEL ---
	_report_panel = _create_overlay_panel(root, Vector2(480, 400))
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 12)
	_report_panel.add_child(rvb)
	var rh := Label.new()
	rh.text = "LAPORAN HARIAN SEKOLAH"
	rh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rh.add_theme_font_size_override("font_size", 22)
	rh.add_theme_color_override("font_color", Color(0.95, 0.84, 0.42))
	rvb.add_child(rh)
	_report_body = Label.new()
	_report_body.add_theme_font_size_override("font_size", 15)
	_report_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(_report_body)
	_add_btn(rvb, "Ulangi Hari", func():
		_close_all_panels()
		if world_controller: world_controller.start_new_day()
	)
	_add_btn(rvb, "Menu Utama", func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
	)

	# --- DEVELOPER DEBUG PANEL (F12) ---
	_debug_panel = _create_overlay_panel(root, Vector2(460, 460))
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 6)
	_debug_panel.add_child(dvb)
	var dh := Label.new()
	dh.text = "DEV TOOLS [F12] — Pengujian Phase 1"
	dh.add_theme_color_override("font_color", Color(0.96, 0.62, 0.38))
	dvb.add_child(dh)
	var trow := HBoxContainer.new()
	dvb.add_child(trow)
	for pair in [["06:45", [6, 45]], ["06:50", [6, 50]], ["08:00", [8, 0]], ["10:15", [10, 15]], ["15:15", [15, 15]], ["16:00", [16, 0]]]:
		var btn := Button.new()
		btn.text = pair[0]
		var hm: Array = pair[1]
		btn.pressed.connect(func(): GameTimeManager.set_time(hm[0], hm[1], true))
		trow.add_child(btn)
	var grow := HBoxContainer.new()
	dvb.add_child(grow)
	for pair in [["Rumah", "home"], ["Gerbang", "gate"], ["Lapangan", "field"], ["Kelas", "classroom"], ["Kantin", "cafeteria"]]:
		var btn := Button.new()
		btn.text = pair[0]
		var loc: String = pair[1]
		btn.pressed.connect(func():
			if world_controller: world_controller.teleport_named_location(loc)
		)
		grow.add_child(btn)
	_add_btn(dvb, "+15 Menit", func(): GameTimeManager.advance_minutes(15.0))
	_add_btn(dvb, "Reset Hari (05:00)", func():
		if world_controller: world_controller.start_new_day()
	)
	var dsc := ScrollContainer.new()
	dsc.custom_minimum_size = Vector2(0, 180)
	dvb.add_child(dsc)
	_debug_npc_label = Label.new()
	_debug_npc_label.add_theme_font_size_override("font_size", 11)
	dsc.add_child(_debug_npc_label)
	_add_btn(dvb, "Refresh Status NPC", func():
		if world_controller and world_controller.npc_manager:
			_debug_npc_label.text = "\n".join(world_controller.npc_manager.get_debug_summary())
	)
	_add_btn(dvb, "Tutup [F12]", func(): _close_all_panels())


func _create_overlay_panel(parent: Control, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -sz.x * 0.5
	p.offset_right = sz.x * 0.5
	p.offset_top = -sz.y * 0.5
	p.offset_bottom = sz.y * 0.5
	p.add_theme_stylebox_override("panel", _make_card_style(Color(0.07, 0.11, 0.19, 0.94), Color(0.45, 0.65, 0.92, 0.55), 14))
	p.visible = false
	parent.add_child(p)
	return p


func _add_btn(parent: Node, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -8.0)
		cb.call()
	)
	parent.add_child(b)


func set_worksheet_mode(active: bool) -> void:
	_worksheet_mode = active
	if active:
		_prompt_panel.hide()
		_toast_panel.hide()
		_play_hud.hide()
	else:
		_play_hud.show()


func _unhandled_input(event: InputEvent) -> void:
	if _report_panel.visible or _worksheet_mode:
		return
	if event.is_action_pressed("toggle_schedule"):
		_refresh_schedule_list()
		_refresh_quest_display()
		_toggle_panel(_schedule_panel)
	elif event.is_action_pressed("pause_menu"):
		if _any_panel_open():
			_close_all_panels()
		else:
			_toggle_panel(_pause_panel)
	elif event.is_action_pressed("toggle_debug") and GameState.debug_mode_enabled:
		if world_controller and world_controller.npc_manager:
			_debug_npc_label.text = "\n".join(world_controller.npc_manager.get_debug_summary())
		_toggle_panel(_debug_panel)


func _any_panel_open() -> bool:
	return _schedule_panel.visible or _pause_panel.visible or _settings_panel.visible or _debug_panel.visible or _report_panel.visible


func _toggle_panel(target: PanelContainer) -> void:
	var opening := not target.visible
	_close_all_panels()
	if opening:
		_play_hud.hide()
		target.visible = true
		get_tree().paused = true
		if player: player.set_controls_active(false)


func _show_sub_panel(target: PanelContainer) -> void:
	_pause_panel.visible = false
	_settings_panel.visible = false
	target.visible = true


func _close_all_panels() -> void:
	_play_hud.show()
	_schedule_panel.visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	_debug_panel.visible = false
	_report_panel.visible = false
	get_tree().paused = false
	if player: player.set_controls_active(true)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


func _on_time_changed(_tot: float, _h: int, _m: int) -> void:
	if _lbl_time:
		var display := "%02d:%02d" % [_h, _m]
		if _lbl_time.text != display:
			_lbl_time.text = display


func _on_phase_changed(id: String, title: String, _sub: String) -> void:
	if id == "home_morning":
		_close_all_panels()
		_toast_timer = 0.0
		_toast_panel.hide()
		_prompt_panel.hide()
	if _lbl_phase:
		_lbl_phase.text = title
	_refresh_schedule_list()


func _on_prompt_changed(prompt: String) -> void:
	if prompt == "":
		_prompt_panel.visible = false
	else:
		_lbl_prompt.text = "E — " + prompt
		_prompt_panel.visible = true


func _show_toast(title: String, msg: String, _kind: String) -> void:
	_lbl_toast_title.text = title
	_lbl_toast_msg.text = msg
	_toast_panel.visible = true
	_toast_timer = 4.2


func _refresh_quest_display() -> void:
	var aq := QuestManager.get_active_quest()
	if aq.is_empty():
		_lbl_quest_title.text = "Tidak ada tugas aktif"
		_lbl_quest_desc.text = ""
	else:
		_lbl_quest_title.text = aq["title"]
		var details: String = aq["target_label"]
		if aq["deadline"] >= 0:
			details += "  ·  Batas " + GameTimeManager.get_formatted_time(aq["deadline"])
		_lbl_quest_desc.text = details + "\n" + aq["description"]
	if not _quest_list:
		return
	for c in _quest_list.get_children():
		c.queue_free()
	var hdr := Label.new()
	hdr.text = "DAFTAR QUEST"
	hdr.add_theme_color_override("font_color", Color(0.56, 0.78, 0.98))
	_quest_list.add_child(hdr)
	for id in QuestManager.quest_order:
		var q: Dictionary = QuestManager.quests[id]
		var st: int = q["status"]
		var badge := "🔒"
		var col := Color(0.65, 0.68, 0.74)
		match st:
			QuestManager.Status.ACTIVE: badge = "▶"; col = Color(0.98, 0.86, 0.42)
			QuestManager.Status.COMPLETED: badge = "✔"; col = Color(0.48, 0.90, 0.56)
			QuestManager.Status.MISSED: badge = "!"; col = Color(0.95, 0.54, 0.42)
		var l := Label.new()
		l.text = "%s %s — %s" % [badge, id, q["title"]]
		l.add_theme_color_override("font_color", col)
		l.add_theme_font_size_override("font_size", 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_quest_list.add_child(l)


func _refresh_schedule_list() -> void:
	if not _schedule_list:
		return
	for c in _schedule_list.get_children():
		c.queue_free()
	var hdr := Label.new()
	hdr.text = "JADWAL HARIAN"
	hdr.add_theme_color_override("font_color", Color(0.56, 0.78, 0.98))
	_schedule_list.add_child(hdr)
	var now := GameTimeManager.get_total_minutes_int()
	for ev in DailyScheduleManager.schedule_entries:
		var t_str := GameTimeManager.get_formatted_time(int(ev["time"]))
		var l := Label.new()
		l.text = "%s  —  %s" % [t_str, ev["title"]]
		var is_cur: bool = ev["title"] == DailyScheduleManager.current_phase_title
		if is_cur:
			l.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
		elif int(ev["time"]) < now:
			l.add_theme_color_override("font_color", Color(0.58, 0.78, 0.62))
		else:
			l.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
		l.add_theme_font_size_override("font_size", 13)
		_schedule_list.add_child(l)


func _show_daily_report(report: Dictionary) -> void:
	var arr_str := "-"
	if report["school_arrival_minutes"] >= 0:
		arr_str = GameTimeManager.get_formatted_time(report["school_arrival_minutes"])
		arr_str += " (Tepat waktu)" if report["arrived_on_time"] else " (Terlambat)"
	var home_str := GameTimeManager.get_formatted_time(report["home_return_minutes"]) if report["home_return_minutes"] >= 0 else "-"
	var feedback := "Pertahankan kebiasaan baikmu besok."
	if not report["arrived_on_time"]:
		feedback = "Besok, siapkan tas lebih awal agar tiba sebelum 06:45."
	elif not report["morning_assembly"] or not report["afternoon_assembly"]:
		feedback = "Besok, cek jadwal dan sisihkan waktu untuk menuju lapangan."
	var math_str := "Belum dikerjakan"
	if report.get("math_attempted", false):
		math_str = "Nilai %d (Benar %d / 10)" % [int(report["math_score"]), int(report["math_correct"])]
	_report_body.text = (
		"Hari: %s\n\n" % report["day_name"] +
		"• Kedatangan Sekolah: %s\n" % arr_str +
		"• Apel Pagi: %s\n" % ("Hadir" if report["morning_assembly"] else "Terlewat") +
		"• Sesi Kelas Diikuti: %d / 3\n" % report["class_sessions"] +
		"• Gerakan 15 Menit (Matematika): %s\n" % math_str +
		"• Kunjungan Kantin: %s\n" % ("Ya" if report["cafeteria_visited"] else "Tidak") +
		"• Apel Sore: %s\n" % ("Hadir" if report["afternoon_assembly"] else "Terlewat") +
		"• Tiba di Rumah: %s\n\n" % home_str +
		"Quest Selesai: %d / %d  (Terlewat: %d)\n\n" % [report["completed_quests"], report["total_quests"], report["missed_quests"]] +
		feedback
	)
	_close_all_panels()
	_prompt_panel.hide()
	_toast_panel.hide()
	_play_hud.hide()
	_report_panel.visible = true
	get_tree().paused = true
	if player: player.set_controls_active(false)
