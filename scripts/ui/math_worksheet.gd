extends CanvasLayer
## "Gerakan 15 Menit - Matematika" paper worksheet overlay for Kelas X-1 session I.
## Builds its UI in code so no scene assets are needed.

signal graded(correct: int, wrong: int, score: int)
signal dismissed()

const PAPER_BG := Color(0.992, 0.972, 0.91)
const INK := Color(0.12, 0.17, 0.24)
const NAVY := Color(0.09, 0.23, 0.39)
const GOLD := Color(0.95, 0.79, 0.30)
const BORDER := Color(0.83, 0.76, 0.58)
const GOOD := Color(0.12, 0.47, 0.26)
const BAD := Color(0.72, 0.17, 0.15)

var questions: Array[Dictionary] = []
var answer_fields: Array[LineEdit] = []
var finish_button: Button
var continue_button: Button
var title_label: Label
var school_label: Label
var result_correct_label: Label
var result_wrong_label: Label
var result_score_label: Label
var result_feedback_label: Label

var is_graded: bool = false
var correct_count: int = 0
var wrong_count: int = 0
var score: int = 0

var _root: Control
var _worksheet_body: VBoxContainer
var _result_body: VBoxContainer
var _questions_grid: GridContainer
var _review_grid: GridContainer
var _answered_label: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func is_open() -> bool:
	return visible


func open() -> void:
	_build_questions()
	_populate_questions()
	is_graded = false
	correct_count = 0
	wrong_count = 0
	score = 0
	_worksheet_body.visible = true
	_result_body.visible = false
	visible = true
	_update_finish_state()
	if not answer_fields.is_empty():
		answer_fields[0].grab_focus()


func close() -> void:
	visible = false


func _build_questions() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	questions = []
	for i in range(3):
		var add_a := rng.randi_range(11, 49)
		var add_b := rng.randi_range(6, 39)
		questions.append({"text": "%d + %d" % [add_a, add_b], "answer": add_a + add_b})
	for i in range(2):
		var sub_a := rng.randi_range(25, 85)
		var sub_b := rng.randi_range(6, sub_a - 1)
		questions.append({"text": "%d - %d" % [sub_a, sub_b], "answer": sub_a - sub_b})
	for i in range(3):
		var mul_a := rng.randi_range(3, 9)
		var mul_b := rng.randi_range(3, 9)
		questions.append({"text": "%d × %d" % [mul_a, mul_b], "answer": mul_a * mul_b})
	for i in range(2):
		var div_b := rng.randi_range(3, 9)
		var div_q := rng.randi_range(3, 9)
		questions.append({"text": "%d ÷ %d" % [div_b * div_q, div_b], "answer": div_q})
	for i in range(questions.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Dictionary = questions[i]
		questions[i] = questions[j]
		questions[j] = tmp


func _make_card_style(bg: Color, border: Color, border_width: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(border_width)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.08, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var paper := PanelContainer.new()
	paper.custom_minimum_size = Vector2(900, 600)
	var paper_style := _make_card_style(PAPER_BG, BORDER, 2, 8, 0, 0)
	paper_style.shadow_color = Color(0, 0, 0, 0.35)
	paper_style.shadow_size = 18
	paper_style.shadow_offset = Vector2(0, 8)
	paper.add_theme_stylebox_override("panel", paper_style)
	center.add_child(paper)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	paper.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(root_vb)

	# --- PAPER HEADER ---
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _make_card_style(NAVY, GOLD, 0, 6, 18, 10))
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 1)
	header.add_child(header_box)
	root_vb.add_child(header)

	school_label = Label.new()
	school_label.text = "SMK Mitra Industri"
	school_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	school_label.add_theme_font_size_override("font_size", 15)
	school_label.add_theme_color_override("font_color", GOLD)
	header_box.add_child(school_label)

	title_label = Label.new()
	title_label.text = "Gerakan 15 Menit - Matematika"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.985, 0.94))
	header_box.add_child(title_label)

	var meta := Label.new()
	meta.text = "Kelas X-1  •  10 Soal  •  Waktu: 15 Menit"
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.add_theme_font_size_override("font_size", 13)
	meta.add_theme_color_override("font_color", Color(0.80, 0.87, 0.95))
	header_box.add_child(meta)

	# Gold separator line under the header.
	var rule := ColorRect.new()
	rule.color = GOLD
	rule.custom_minimum_size = Vector2(0, 3)
	root_vb.add_child(rule)

	# --- WORKSHEET BODY ---
	_worksheet_body = VBoxContainer.new()
	_worksheet_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_worksheet_body.add_theme_constant_override("separation", 8)
	root_vb.add_child(_worksheet_body)

	var instructions := Label.new()
	instructions.text = "Kerjakan 10 soal berikut dengan teliti. Tulis jawabanmu pada kotak, lalu tekan Selesai."
	instructions.add_theme_font_size_override("font_size", 13)
	instructions.add_theme_color_override("font_color", Color(0.30, 0.35, 0.42))
	_worksheet_body.add_child(instructions)

	_questions_grid = GridContainer.new()
	_questions_grid.columns = 2
	_questions_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_questions_grid.add_theme_constant_override("h_separation", 14)
	_questions_grid.add_theme_constant_override("v_separation", 8)
	_worksheet_body.add_child(_questions_grid)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	_worksheet_body.add_child(footer)

	_answered_label = Label.new()
	_answered_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_answered_label.add_theme_font_size_override("font_size", 14)
	_answered_label.add_theme_color_override("font_color", Color(0.28, 0.33, 0.40))
	footer.add_child(_answered_label)

	finish_button = Button.new()
	finish_button.text = "Selesai"
	finish_button.custom_minimum_size = Vector2(170, 42)
	finish_button.disabled = true
	_style_primary_button(finish_button)
	finish_button.pressed.connect(_on_finish_pressed)
	footer.add_child(finish_button)

	# --- RESULT BODY (shown after Selesai) ---
	_result_body = VBoxContainer.new()
	_result_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_body.add_theme_constant_override("separation", 10)
	_result_body.visible = false
	root_vb.add_child(_result_body)

	var result_title := Label.new()
	result_title.text = "HASIL KOREKSI"
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 22)
	result_title.add_theme_color_override("font_color", NAVY)
	_result_body.add_child(result_title)

	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 14)
	_result_body.add_child(stats)
	result_correct_label = _add_stat_card(stats, "BENAR", GOOD)
	result_wrong_label = _add_stat_card(stats, "SALAH", BAD)
	result_score_label = _add_stat_card(stats, "NILAI", NAVY)

	result_feedback_label = Label.new()
	result_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_feedback_label.add_theme_font_size_override("font_size", 15)
	result_feedback_label.add_theme_color_override("font_color", INK)
	_result_body.add_child(result_feedback_label)

	var review_hdr := Label.new()
	review_hdr.text = "Pembahasan Jawaban"
	review_hdr.add_theme_font_size_override("font_size", 14)
	review_hdr.add_theme_color_override("font_color", NAVY)
	_result_body.add_child(review_hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 210)
	_result_body.add_child(scroll)

	_review_grid = GridContainer.new()
	_review_grid.columns = 2
	_review_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_review_grid.add_theme_constant_override("h_separation", 18)
	_review_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_review_grid)

	var result_footer := HBoxContainer.new()
	result_footer.alignment = BoxContainer.ALIGNMENT_END
	_result_body.add_child(result_footer)
	continue_button = Button.new()
	continue_button.text = "Lanjut ke Istirahat Pertama"
	continue_button.custom_minimum_size = Vector2(240, 42)
	_style_primary_button(continue_button)
	continue_button.pressed.connect(_on_continue_pressed)
	result_footer.add_child(continue_button)


func _add_stat_card(parent: Node, caption: String, accent: Color) -> Label:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(150, 78)
	card.add_theme_stylebox_override("panel", _make_card_style(Color(1.0, 0.995, 0.97), BORDER, 1, 8, 12, 6))
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)
	var cap := Label.new()
	cap.text = caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", Color(0.38, 0.42, 0.48))
	vb.add_child(cap)
	var value := Label.new()
	value.text = "0"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.add_theme_font_size_override("font_size", 30)
	value.add_theme_color_override("font_color", accent)
	vb.add_child(value)
	return value


func _style_primary_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _make_card_style(NAVY, GOLD, 1, 6, 16, 8))
	button.add_theme_stylebox_override("hover", _make_card_style(Color(0.13, 0.31, 0.51), GOLD, 1, 6, 16, 8))
	button.add_theme_stylebox_override("pressed", _make_card_style(Color(0.06, 0.17, 0.30), GOLD, 1, 6, 16, 8))
	button.add_theme_stylebox_override("focus", _make_card_style(Color(0.13, 0.31, 0.51), GOLD, 2, 6, 16, 8))
	button.add_theme_stylebox_override("disabled", _make_card_style(Color(0.72, 0.74, 0.77), Color(0.62, 0.64, 0.67), 1, 6, 16, 8))
	button.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.95, 0.95, 0.95))


func _populate_questions() -> void:
	for child in _questions_grid.get_children():
		_questions_grid.remove_child(child)
		child.queue_free()
	answer_fields.clear()
	for i in range(questions.size()):
		var row_panel := PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", _make_card_style(Color(1.0, 0.995, 0.97), Color(0.90, 0.85, 0.73), 1, 6, 10, 5))
		_questions_grid.add_child(row_panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)

		var number := Label.new()
		number.text = "%d." % (i + 1)
		number.custom_minimum_size = Vector2(26, 0)
		number.add_theme_font_size_override("font_size", 15)
		number.add_theme_color_override("font_color", NAVY)
		row.add_child(number)

		var expr := Label.new()
		expr.text = "%s =" % questions[i]["text"]
		expr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		expr.add_theme_font_size_override("font_size", 19)
		expr.add_theme_color_override("font_color", INK)
		row.add_child(expr)

		var field := LineEdit.new()
		field.custom_minimum_size = Vector2(92, 34)
		field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.max_length = 6
		field.placeholder_text = "?"
		field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		field.select_all_on_focus = true
		field.add_theme_font_size_override("font_size", 17)
		field.add_theme_color_override("font_color", INK)
		field.add_theme_stylebox_override("normal", _make_card_style(Color(1, 1, 1), Color(0.74, 0.66, 0.48), 1, 5, 8, 4))
		field.add_theme_stylebox_override("focus", _make_card_style(Color(1, 1, 1), NAVY, 2, 5, 8, 4))
		field.text_changed.connect(_on_answer_changed)
		var field_index := i
		field.text_submitted.connect(func(_t: String): _on_answer_submitted(field_index))
		row.add_child(field)
		answer_fields.append(field)


func _is_answered(field: LineEdit) -> bool:
	return field.text.strip_edges().is_valid_int()


func _update_finish_state() -> void:
	var answered := 0
	var ready := not answer_fields.is_empty()
	for field in answer_fields:
		if field.text.strip_edges() != "":
			answered += 1
		if not _is_answered(field):
			ready = false
	_answered_label.text = "Terjawab: %d / %d" % [answered, answer_fields.size()]
	finish_button.disabled = not ready


func _on_answer_changed(_text: String) -> void:
	_update_finish_state()


func _on_answer_submitted(index: int) -> void:
	if index + 1 < answer_fields.size():
		answer_fields[index + 1].grab_focus()
	elif not finish_button.disabled:
		_on_finish_pressed()


func _on_finish_pressed() -> void:
	if is_graded or not _worksheet_body.visible:
		return
	for field in answer_fields:
		if not _is_answered(field):
			return
	correct_count = 0
	wrong_count = 0
	for i in range(questions.size()):
		var given := int(answer_fields[i].text.strip_edges())
		if given == int(questions[i]["answer"]):
			correct_count += 1
		else:
			wrong_count += 1
	score = correct_count * 10
	is_graded = true
	_show_result()
	AudioManager.play_sfx("ui_click", -6.0)
	graded.emit(correct_count, wrong_count, score)


func _show_result() -> void:
	_worksheet_body.visible = false
	_result_body.visible = true
	result_correct_label.text = str(correct_count)
	result_wrong_label.text = str(wrong_count)
	result_score_label.text = str(score)
	if score == 100:
		result_feedback_label.text = "Luar biasa! Semua jawaban benar. Pertahankan prestasimu!"
	elif score >= 80:
		result_feedback_label.text = "Hebat! Kamu sudah menguasai operasi hitung dasar."
	elif score >= 60:
		result_feedback_label.text = "Bagus! Pelajari kembali soal yang salah, ya."
	else:
		result_feedback_label.text = "Semangat! Ayo latih lagi penjumlahan, pengurangan, perkalian, dan pembagian."

	for child in _review_grid.get_children():
		_review_grid.remove_child(child)
		child.queue_free()
	for i in range(questions.size()):
		var expected := int(questions[i]["answer"])
		var given_text := answer_fields[i].text.strip_edges()
		var is_right := given_text.is_valid_int() and int(given_text) == expected
		var review := Label.new()
		if is_right:
			review.text = "%d. %s = %d  (BENAR)" % [i + 1, questions[i]["text"], expected]
			review.add_theme_color_override("font_color", GOOD)
		else:
			review.text = "%d. %s = %d  (SALAH, jawabanmu: %s)" % [i + 1, questions[i]["text"], expected, given_text if given_text != "" else "-"]
			review.add_theme_color_override("font_color", BAD)
		review.add_theme_font_size_override("font_size", 13)
		review.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		review.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_review_grid.add_child(review)


func _on_continue_pressed() -> void:
	if not is_graded:
		return
	AudioManager.play_sfx("ui_click", -8.0)
	dismissed.emit()
