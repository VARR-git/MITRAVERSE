class_name AssemblyCinematic
extends Node3D
## Morning assembly cutscene: drone shots and a student point-of-view shot of the
## pembina apel speaking at the podium, shown before the day jumps to session I.

signal finished

const SHOT_DURATION := 3.2
const SHOTS := [
	{
		"from": Vector3(11.0, 13.5, 1.0), "to": Vector3(8.0, 10.0, -5.0),
		"target_from": Vector3(-2.5, 0.5, -15.0), "target_to": Vector3(-3.5, 0.8, -14.5),
		"title": "Pemandangan Udara - Lapangan Apel",
		"line": "Seluruh siswa SMK Mitra Industri mengikuti apel pagi dengan tertib.",
	},
	{
		"from": Vector3(6.5, 7.5, -8.0), "to": Vector3(4.5, 4.0, -9.5),
		"target_from": Vector3(-5.5, 1.0, -15.0), "target_to": Vector3(-8.5, 1.2, -14.2),
		"title": "Barisan Siswa",
		"line": "Siswa berbaris rapi menghadap mimbar dan bendera Merah Putih.",
	},
	{
		"from": Vector3(-0.65, 1.55, -14.0), "to": Vector3(-0.75, 1.58, -13.95),
		"target_from": Vector3(-9.3, 1.4, -14.4), "target_to": Vector3(-9.35, 1.5, -14.5),
		"title": "Sudut Pandang Siswa",
		"line": "Pembina apel menyampaikan amanat di mimbar.",
	},
	{
		"from": Vector3(-4.7, 1.65, -11.9), "to": Vector3(-5.8, 1.55, -12.4),
		"target_from": Vector3(-9.35, 1.4, -14.6), "target_to": Vector3(-9.35, 1.5, -14.8),
		"title": "Amanat Pembina Apel",
		"line": "\"Jagalah kedisiplinan, kebersihan, dan semangat belajar untuk masa depan bangsa.\"",
	},
]

var _camera: Camera3D
var _overlay: CanvasLayer
var _lbl_shot_title: Label
var _lbl_line: Label
var _fade_rect: ColorRect
var _progress_bar: ColorRect
var _playing: bool = false
var _elapsed: float = 0.0
var _active_shot: int = -1


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.name = "CinematicCamera"
	_camera.fov = 62.0
	add_child(_camera)
	_build_overlay()


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "CinematicOverlay"
	_overlay.layer = 30
	_overlay.visible = false
	add_child(_overlay)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(root)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade_rect)

	var top_bar := ColorRect.new()
	top_bar.color = Color(0.02, 0.03, 0.05, 0.9)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 68.0
	root.add_child(top_bar)
	var lbl_header := Label.new()
	lbl_header.text = "APEL PAGI  -  SMK MITRA INDUSTRI MM2100"
	lbl_header.position = Vector2(28, 20)
	lbl_header.add_theme_font_size_override("font_size", 20)
	lbl_header.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	top_bar.add_child(lbl_header)
	var lbl_skip := Label.new()
	lbl_skip.text = "E / Spasi: Lewati"
	lbl_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl_skip.offset_left = -220
	lbl_skip.offset_right = -28
	lbl_skip.offset_top = 24
	lbl_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_skip.add_theme_font_size_override("font_size", 13)
	lbl_skip.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96))
	top_bar.add_child(lbl_skip)

	var bottom_bar := ColorRect.new()
	bottom_bar.color = Color(0.02, 0.03, 0.05, 0.9)
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.offset_top = -118.0
	root.add_child(bottom_bar)
	_lbl_shot_title = Label.new()
	_lbl_shot_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_shot_title.offset_top = -106.0
	_lbl_shot_title.offset_bottom = -78.0
	_lbl_shot_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_shot_title.add_theme_font_size_override("font_size", 18)
	_lbl_shot_title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.42))
	root.add_child(_lbl_shot_title)
	_lbl_line = Label.new()
	_lbl_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_line.offset_left = 80.0
	_lbl_line.offset_right = -80.0
	_lbl_line.offset_top = -72.0
	_lbl_line.offset_bottom = -28.0
	_lbl_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_line.add_theme_font_size_override("font_size", 16)
	_lbl_line.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	root.add_child(_lbl_line)

	_progress_bar = ColorRect.new()
	_progress_bar.color = Color(0.95, 0.80, 0.42, 0.85)
	_progress_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_progress_bar.offset_top = -5.0
	_progress_bar.offset_bottom = 0.0
	_progress_bar.offset_right = 0.0
	root.add_child(_progress_bar)


func start() -> void:
	if _playing:
		return
	_playing = true
	_elapsed = 0.0
	_active_shot = -1
	_overlay.visible = true
	_camera.make_current()
	_apply_shot(0, 0.0)


func is_playing() -> bool:
	return _playing


func skip() -> void:
	_finish()


func cancel() -> void:
	if not _playing:
		return
	_playing = false
	_overlay.visible = false
	_camera.current = false


func _finish() -> void:
	if not _playing:
		return
	_playing = false
	_overlay.visible = false
	_camera.current = false
	finished.emit()


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	var total := SHOT_DURATION * SHOTS.size()
	if _elapsed >= total:
		_finish()
		return
	var shot_index := mini(int(_elapsed / SHOT_DURATION), SHOTS.size() - 1)
	var shot_time := fmod(_elapsed, SHOT_DURATION)
	var t := clampf(shot_time / SHOT_DURATION, 0.0, 1.0)
	_apply_shot(shot_index, smoothstep(0.0, 1.0, t))
	# Smooth cinematic fade in/out at shot boundaries
	var fade_alpha := 0.0
	if shot_time < 0.28:
		fade_alpha = 1.0 - (shot_time / 0.28)
	elif shot_time > SHOT_DURATION - 0.28:
		fade_alpha = (shot_time - (SHOT_DURATION - 0.28)) / 0.28
	if _fade_rect:
		_fade_rect.color.a = clampf(fade_alpha * 0.72, 0.0, 0.72)
	if _progress_bar:
		var vp_w := get_viewport().get_visible_rect().size.x
		_progress_bar.offset_right = vp_w * clampf(_elapsed / total, 0.0, 1.0)


func _apply_shot(index: int, t: float) -> void:
	var shot: Dictionary = SHOTS[index]
	if index != _active_shot:
		_active_shot = index
		_lbl_shot_title.text = shot["title"]
		_lbl_line.text = shot["line"]
	var from_pos: Vector3 = shot["from"]
	var to_pos: Vector3 = shot["to"]
	var pos := from_pos.lerp(to_pos, t)
	pos.y += sin(_elapsed * 1.4) * 0.035
	var target: Vector3 = (shot["target_from"] as Vector3).lerp(shot["target_to"], t)
	_camera.look_at_from_position(pos, target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _elapsed < 0.35:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		_finish()
