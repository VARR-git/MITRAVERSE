class_name GameWorldController
extends Node3D
## Orchestrates the playable day loop inside game_world.tscn:
## School arrival, morning/afternoon assemblies, classroom & cafeteria detection,
## home preparation interactables, return-home completion, objective marker beacon,
## and graphics presets.

@export var player: PlayerController
@export var npc_manager: NPCManager
@export var sun_light: DirectionalLight3D
@export var objective_beacon: Node3D
@export var flag_mesh: Node3D

const PLAYER_SEAT_POS := Vector3(-21.2, 0.16, -23.45) # Chair_5, facing Desk_5
const PLAYER_STAND_POS := Vector3(-21.2, 0.25, -22.4)
const MathWorksheetScript := preload("res://scripts/ui/math_worksheet.gd")
const AssemblyCinematicScript := preload("res://scripts/core/assembly_cinematic.gd")

var _flag_time: float = 0.0
var math_worksheet: MathWorksheetScript
var assembly_cinematic: AssemblyCinematicScript
var _seat_camera: Camera3D
var _worksheet_time_was_paused: bool = false
var _cinematic_time_was_paused: bool = false
@onready var _field: Area3D = $Zones/AssemblyArea
@onready var _classroom: Area3D = $Zones/ClassroomArea
@onready var _cafeteria: Area3D = $Zones/CafeteriaArea
@onready var _home: Area3D = $Zones/HomeArrivalArea


func _ready() -> void:
	GameState.graphics_quality_changed.connect(_apply_graphics_quality)
	_apply_graphics_quality(GameState.graphics_quality)

	# Wire arrival zones
	_connect_zone("Zones/SchoolArrivalArea", _on_school_arrival)
	_connect_zone("Zones/AssemblyArea", _on_assembly_area)
	_connect_zone("Zones/ClassroomArea", _on_classroom_area)
	_connect_zone("Zones/CafeteriaArea", _on_cafeteria_area)
	_connect_zone("Zones/HomeArrivalArea", _on_home_arrival)
	_field.body_exited.connect(_on_field_exited)
	DailyScheduleManager.schedule_phase_changed.connect(_on_phase_changed)

	# Wire interactables
	_connect_interactable("Interactables/AlarmClockInteract", _on_check_clock)
	_connect_interactable("Interactables/WardrobeInteract", _on_change_uniform)
	_connect_interactable("Interactables/BackpackInteract", _on_prepare_bag)
	_connect_interactable("Interactables/FrontDoorInteract", _on_front_door)
	_connect_interactable("Interactables/AssemblySkipInteract", _on_assembly_interact)
	_connect_interactable("Interactables/ClassDeskInteract", _on_class_interact)
	_connect_interactable("Interactables/CafeteriaCounterInteract", _on_cafeteria_interact)

	# First-person worksheet overlay and its seated camera at the player's empty desk.
	math_worksheet = MathWorksheetScript.new()
	math_worksheet.name = "MathWorksheet"
	add_child(math_worksheet)
	math_worksheet.graded.connect(_on_math_graded)
	math_worksheet.dismissed.connect(_on_math_dismissed)
	_seat_camera = Camera3D.new()
	_seat_camera.name = "WorksheetSeatCamera"
	_seat_camera.fov = 64.0
	add_child(_seat_camera)
	_seat_camera.look_at_from_position(PLAYER_SEAT_POS + Vector3(0, 1.12, -0.08),
		PLAYER_SEAT_POS + Vector3(0, 0.55, -2.5), Vector3.UP)

	assembly_cinematic = AssemblyCinematicScript.new()
	assembly_cinematic.name = "AssemblyCinematic"
	add_child(assembly_cinematic)
	assembly_cinematic.finished.connect(_on_assembly_cinematic_finished)

	# Start the school day at 05:00!
	start_new_day()


func start_new_day() -> void:
	if math_worksheet and math_worksheet.is_open():
		_restore_after_worksheet()
	if assembly_cinematic and assembly_cinematic.is_playing():
		assembly_cinematic.cancel()
		_restore_cinematic_view()
	_worksheet_time_was_paused = false
	_cinematic_time_was_paused = false
	get_tree().paused = false
	AudioManager.stop_day_sounds()
	GameState.reset_day()
	QuestManager.reset_quests()
	GameTimeManager.reset_clock(300.0) # 05:00 exact
	DailyScheduleManager.reset_schedule()
	for area: InteractableArea in $Interactables.get_children():
		area.reset_interactable()
	if player:
		player.teleport_to(player.spawn_position, 180.0)
		player.set_controls_active(true)
	AudioManager.play_ambience("morning_birds")
	GameTimeManager.resume_time()


func _process(delta: float) -> void:
	_flag_time += delta
	# Gentle Indonesian flag breeze animation
	if flag_mesh:
		flag_mesh.rotation.y = sin(_flag_time * 2.2) * 0.16
		flag_mesh.rotation.z = sin(_flag_time * 3.4) * 0.04
	# Floating objective marker beacon
	if objective_beacon:
		objective_beacon.visible = GameState.has_objective_marker
		if GameState.has_objective_marker:
			var t := GameState.active_objective_target
			objective_beacon.global_position = Vector3(t.x, t.y + 1.8 + sin(_flag_time * 3.0) * 0.25, t.z)
			objective_beacon.rotation.y += delta * 1.6


func _connect_zone(path: String, cb: Callable) -> void:
	var n := get_node_or_null(path)
	if n is Area3D:
		(n as Area3D).body_entered.connect(cb)


func _connect_interactable(path: String, cb: Callable) -> void:
	var n := get_node_or_null(path)
	if n is InteractableArea:
		(n as InteractableArea).interacted.connect(cb)


func _is_player(body: Node3D) -> bool:
	return body == player or body is PlayerController


func _on_school_arrival(body: Node3D) -> void:
	if not _is_player(body):
		return
	if GameState.school_arrival_minutes >= 0:
		return
	var mins := GameTimeManager.get_total_minutes_int()
	GameState.school_arrival_minutes = mins
	AudioManager.play_ambience("school_ambience")
	if mins < 405: # before 06:45
		GameState.arrived_on_time = true
		QuestManager.complete_quest("Q002", "Tiba pukul %s (Tepat waktu!)." % GameTimeManager.get_formatted_time(mins))
		QuestManager.activate_quest("Q003")
	else:
		GameState.arrived_on_time = false
		QuestManager.miss_quest("Q002", "Tiba pukul %s (Terlambat). Tetap semangat mengikuti kegiatan!" % GameTimeManager.get_formatted_time(mins))


func _on_phase_changed(phase: String, _title: String, _subtitle: String) -> void:
	if phase == "assembly_prep_morning" or phase == "assembly_prep_afternoon":
		AudioManager.play_assembly_music()
	elif phase != "morning_assembly" and phase != "afternoon_assembly":
		AudioManager.stop_assembly_music()
	var desk_interact := get_node_or_null("Interactables/ClassDeskInteract") as InteractableArea
	if desk_interact:
		desk_interact.prompt_text = "Kerjakan Gerakan 15 Menit - Matematika" if phase == "learning_1" \
			else "Ikuti Sesi Pembelajaran (Kelas X-1)"
	if phase == "home_morning":
		return
	if _field.overlaps_body(player):
		if phase == "morning_assembly":
			GameState.morning_assembly_attended = true
		elif phase == "afternoon_assembly":
			GameState.afternoon_assembly_attended = true
		else:
			_on_assembly_area(player)
	if _classroom.overlaps_body(player):
		_on_classroom_area(player)
	if _cafeteria.overlaps_body(player):
		_on_cafeteria_area(player)
	if phase == "go_home" and _home.overlaps_body(player):
		_on_home_arrival(player)


func _on_field_exited(body: Node3D) -> void:
	if not _is_player(body):
		return
	match DailyScheduleManager.current_phase:
		"morning_assembly":
			GameState.morning_assembly_attended = false
		"assembly_prep_afternoon", "afternoon_assembly":
			GameState.afternoon_assembly_attended = false


func _on_assembly_area(body: Node3D) -> void:
	if not _is_player(body):
		return
	var phase := DailyScheduleManager.current_phase
	if phase == "morning_assembly":
		GameState.morning_assembly_attended = true
		return
	var mins := GameTimeManager.get_total_minutes_int()
	if mins < 410:
		QuestManager.complete_quest("Q003")
	elif mins >= DailyScheduleManager.AFTERNOON_PREP and mins < DailyScheduleManager.DISMISSAL:
		QuestManager.complete_quest("Q010")
		if not DailyScheduleManager.has_afternoon_start():
			GameState.afternoon_assembly_attended = QuestManager.get_status("Q011") == QuestManager.Status.ACTIVE


func _on_classroom_area(body: Node3D) -> void:
	if not _is_player(body):
		return
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 480 and mins < 615 and not GameState.class_sessions_visited[1]:
		QuestManager.notification_requested.emit("Kelas X-1", "Duduk di meja kosong dan tekan E untuk memulai Gerakan 15 Menit - Matematika.", "info")
	elif mins >= 660 and mins < 750 and not GameState.class_sessions_visited[2]:
		GameState.class_sessions_visited[2] = true
		QuestManager.notification_requested.emit("Kelas X-1", "Kehadiran Sesi Pembelajaran II tercatat.", "info")
	elif mins >= 795 and mins < 915 and not GameState.class_sessions_visited[3]:
		GameState.class_sessions_visited[3] = true
		QuestManager.notification_requested.emit("Kelas X-1", "Kehadiran Sesi Pembelajaran III tercatat.", "info")


func _on_cafeteria_area(body: Node3D) -> void:
	if not _is_player(body):
		return
	GameState.cafeteria_visited = true
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 615 and mins < 660:
		QuestManager.complete_quest("Q006")
	elif mins >= 750 and mins < 795:
		QuestManager.complete_quest("Q008")


func _on_home_arrival(body: Node3D) -> void:
	if not _is_player(body) or GameState.day_finished:
		return
	if GameTimeManager.get_total_minutes_int() >= 960: # After 16:00
		GameState.home_return_minutes = GameTimeManager.get_total_minutes_int()
		GameState.day_finished = true
		QuestManager.complete_quest("Q012")
		GameTimeManager.pause_time()
		var counts := QuestManager.get_counts()
		var report := GameState.build_daily_report(counts["completed"], counts["missed"], counts["total"])
		GameState.day_completed.emit(report)


# ---- Interactables ----
func _on_check_clock(_actor: Node3D) -> void:
	GameState.mark_prep("checked_clock")
	QuestManager.notification_requested.emit("Jam Weker", "Sekarang pukul %s. Berangkat sebelum pukul 06:45!" % GameTimeManager.get_formatted_time(), "info")


func _on_change_uniform(_actor: Node3D) -> void:
	GameState.mark_prep("changed_uniform")
	QuestManager.notification_requested.emit("Persiapan", "Seragam sekolah sudah rapi!", "success")
	_check_home_prep_done()


func _on_prepare_bag(_actor: Node3D) -> void:
	GameState.mark_prep("prepared_bag")
	QuestManager.notification_requested.emit("Persiapan", "Tas sekolah dan buku siap dibawa.", "success")
	_check_home_prep_done()


func _on_front_door(_actor: Node3D) -> void:
	GameState.mark_prep("left_house")
	if GameState.all_home_prep_done():
		QuestManager.complete_quest("Q001")
	if GameTimeManager.get_total_minutes_int() < 960:
		QuestManager.notification_requested.emit("Berangkat", "Menuju SMK Mitra Industri MM2100 di arah utara.", "info")


func _check_home_prep_done() -> void:
	if GameState.all_home_prep_done():
		QuestManager.complete_quest("Q001", "Semua persiapan selesai! Segera berangkat ke sekolah.")


func _on_assembly_interact(actor: Node3D) -> void:
	if not _is_player(actor) or not _field.overlaps_body(player):
		return
	if DailyScheduleManager.current_phase == "morning_assembly":
		if assembly_cinematic and assembly_cinematic.is_playing():
			return
		GameState.morning_assembly_attended = true
		AudioManager.stop_assembly_music()
		_start_assembly_cinematic()
	elif GameState.afternoon_assembly_attended and QuestManager.get_status("Q011") == QuestManager.Status.ACTIVE:
		AudioManager.stop_assembly_music()
		GameTimeManager.set_time(16, 0, true)
	elif DailyScheduleManager.current_phase == "assembly_prep_morning":
		QuestManager.notification_requested.emit("Lapangan Apel", "Apel pagi dimulai pukul 06.50. Tunggu bel apel.", "info")
	else:
		QuestManager.notification_requested.emit("Lapangan Apel", "Simulasi apel belum tersedia. Cek jadwal harian (Tab).", "info")


func _start_assembly_cinematic() -> void:
	if math_worksheet and math_worksheet.is_open():
		return
	_cinematic_time_was_paused = GameTimeManager.is_paused
	GameTimeManager.pause_time()
	npc_manager.set_students_marching(false)
	npc_manager.place_pembina_at_podium()
	npc_manager.set_pembina_speaking(true)
	player.set_controls_active(false)
	var hud := get_node_or_null("HUD") as HUDController
	if hud:
		hud.set_worksheet_mode(true)
	assembly_cinematic.start()


func _on_assembly_cinematic_finished() -> void:
	npc_manager.set_pembina_speaking(false)
	_restore_cinematic_view()
	GameTimeManager.set_time(8, 0, true)
	if not _cinematic_time_was_paused:
		GameTimeManager.resume_time()
	_cinematic_time_was_paused = false


func _restore_cinematic_view() -> void:
	if player:
		player.camera.make_current()
		player.set_controls_active(true)
	var hud := get_node_or_null("HUD") as HUDController
	if hud:
		hud.set_worksheet_mode(false)


func _on_class_interact(_actor: Node3D) -> void:
	if math_worksheet and math_worksheet.is_open():
		return
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 480 and mins < 615:
		_start_math_worksheet()
	elif mins >= 660 and mins < 750:
		GameState.class_sessions_visited[2] = true
		QuestManager.complete_quest("Q007", "Sesi pembelajaran II selesai. Lanjut istirahat kedua (12:30).")
		GameTimeManager.set_time(12, 30, true)
	elif mins >= 795 and mins < DailyScheduleManager.AFTERNOON_PREP:
		GameState.class_sessions_visited[3] = true
		QuestManager.complete_quest("Q009", "Sesi pembelajaran III selesai. Kumpul apel sore (15:15).")
		GameTimeManager.set_time(15, 15, true)
	else:
		QuestManager.notification_requested.emit("Kelas X-1", "Ruang belajar bersih dan rapi sesuai budaya 5R.", "info")


func _on_cafeteria_interact(_actor: Node3D) -> void:
	GameState.cafeteria_visited = true
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 615 and mins < 660:
		QuestManager.complete_quest("Q006", "Selamat menikmati istirahat di Kantin Mitra!")
	elif mins >= 750 and mins < 795:
		QuestManager.complete_quest("Q008", "Selamat makan siang di Kantin Mitra!")
	else:
		QuestManager.notification_requested.emit("Kantin Mitra", "Menu hari ini: Nasi Goreng, Mie Ayam, Soto Ayam, Es Teh.", "info")


func _start_math_worksheet() -> void:
	if math_worksheet == null or math_worksheet.is_open():
		return
	_worksheet_time_was_paused = GameTimeManager.is_paused
	GameTimeManager.pause_time()
	player.sit_at(PLAYER_SEAT_POS, 0.0)
	player.model_pivot.visible = false
	_seat_camera.make_current()
	var hud := get_node_or_null("HUD") as HUDController
	if hud:
		hud.set_worksheet_mode(true)
	math_worksheet.open()


func _on_math_graded(correct: int, wrong: int, score: int) -> void:
	GameState.class_sessions_visited[1] = true
	GameState.record_math_attempt(correct, wrong, score)
	QuestManager.complete_quest("Q005", "Gerakan 15 Menit selesai! Nilai: %d (Benar %d, Salah %d)." % [score, correct, wrong])
	GameTimeManager.set_time(10, 15, true)


func _on_math_dismissed() -> void:
	_restore_after_worksheet()
	if not _worksheet_time_was_paused:
		GameTimeManager.resume_time()
	_worksheet_time_was_paused = false


func _restore_after_worksheet() -> void:
	if math_worksheet:
		math_worksheet.close()
	if _seat_camera:
		_seat_camera.current = false
	if player:
		player.model_pivot.visible = true
		player.stand_up(PLAYER_STAND_POS, 0.0)
		player.camera.make_current()
	var hud := get_node_or_null("HUD") as HUDController
	if hud:
		hud.set_worksheet_mode(false)


func is_worksheet_first_person() -> bool:
	return _seat_camera != null and _seat_camera.current


func teleport_named_location(loc_name: String) -> void:
	if not player:
		return
	match loc_name:
		"home": player.teleport_to(Vector3(-13.8, 0.25, 55.2), 180.0)
		"gate": player.teleport_to(Vector3(2.0, 0.25, 17.5), 0.0)
		"field": player.teleport_to(Vector3(-2.0, 0.25, -14.0), 90.0)
		"classroom": player.teleport_to(Vector3(-19.5, 0.25, -24.5), 90.0)
		"cafeteria": player.teleport_to(Vector3(17.5, 0.25, -14.0), -90.0)


func _apply_graphics_quality(level: int) -> void:
	if not sun_light:
		return
	match level:
		GameState.GraphicsQuality.LOW:
			sun_light.shadow_enabled = false
		GameState.GraphicsQuality.MEDIUM:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_max_distance = 65.0
		GameState.GraphicsQuality.HIGH:
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_max_distance = 110.0
