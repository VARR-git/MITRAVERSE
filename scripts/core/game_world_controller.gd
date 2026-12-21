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

var _flag_time: float = 0.0
var _hud: CanvasLayer = null


func _ready() -> void:
	GameState.graphics_quality_changed.connect(_apply_graphics_quality)
	_apply_graphics_quality(GameState.graphics_quality)

	# Wire arrival zones
	_connect_zone("Zones/SchoolArrivalArea", _on_school_arrival)
	_connect_zone("Zones/AssemblyArea", _on_assembly_area)
	_connect_zone("Zones/ClassroomArea", _on_classroom_area)
	_connect_zone("Zones/CafeteriaArea", _on_cafeteria_area)
	_connect_zone("Zones/HomeArrivalArea", _on_home_arrival)

	# Wire interactables
	_connect_interactable("Interactables/AlarmClockInteract", _on_check_clock)
	_connect_interactable("Interactables/WardrobeInteract", _on_change_uniform)
	_connect_interactable("Interactables/BackpackInteract", _on_prepare_bag)
	_connect_interactable("Interactables/FrontDoorInteract", _on_front_door)
	_connect_interactable("Interactables/AssemblySkipInteract", _on_assembly_interact)
	_connect_interactable("Interactables/ClassDeskInteract", _on_class_interact)
	_connect_interactable("Interactables/CafeteriaCounterInteract", _on_cafeteria_interact)

	# Start the school day at 05:00!
	start_new_day()


func start_new_day() -> void:
	GameState.reset_day()
	QuestManager.reset_quests()
	GameTimeManager.reset_clock(300.0) # 05:00 exact
	DailyScheduleManager.reset_schedule()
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
		if QuestManager.get_status("Q001") == QuestManager.Status.ACTIVE:
			QuestManager.complete_quest("Q001", "Berangkat ke sekolah selesai!")
		QuestManager.complete_quest("Q002", "Tiba pukul %s (Tepat waktu!)." % GameTimeManager.get_formatted_time(mins))
		QuestManager.activate_quest("Q003")
	else:
		GameState.arrived_on_time = false
		QuestManager.miss_quest("Q002", "Tiba pukul %s (Terlambat). Tetap semangat mengikuti kegiatan!" % GameTimeManager.get_formatted_time(mins))
		QuestManager.activate_quest("Q003")


func _on_assembly_area(body: Node3D) -> void:
	if not _is_player(body):
		return
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 400 and mins < 480:
		if not GameState.morning_assembly_attended:
			GameState.morning_assembly_attended = true
			QuestManager.complete_quest("Q003", "Kamu hadir di barisan apel pagi!")
			QuestManager.activate_quest("Q004")
	elif mins >= 910 and mins < 960:
		if not GameState.afternoon_assembly_attended:
			GameState.afternoon_assembly_attended = true
			QuestManager.complete_quest("Q010", "Kamu hadir di barisan apel sore!")
			QuestManager.activate_quest("Q011")


func _on_classroom_area(body: Node3D) -> void:
	if not _is_player(body):
		return
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 480 and mins < 615:
		GameState.class_sessions_visited[1] = true
		QuestManager.notification_requested.emit("Kelas X-1", "Kehadiran Sesi Pembelajaran I tercatat.", "info")
	elif mins >= 660 and mins < 750:
		GameState.class_sessions_visited[2] = true
		QuestManager.notification_requested.emit("Kelas X-1", "Kehadiran Sesi Pembelajaran II tercatat.", "info")
	elif mins >= 795 and mins < 915:
		GameState.class_sessions_visited[3] = true
		QuestManager.notification_requested.emit("Kelas X-1", "Kehadiran Sesi Pembelajaran III tercatat.", "info")


func _on_cafeteria_area(body: Node3D) -> void:
	if not _is_player(body):
		return
	if not GameState.cafeteria_visited:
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


func _on_assembly_interact(_actor: Node3D) -> void:
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 405 and mins < 480:
		GameState.morning_assembly_attended = true
		QuestManager.complete_quest("Q003")
		QuestManager.complete_quest("Q004", "Kehadiran apel pagi tercatat. Melanjutkan ke pukul 08:00.")
		GameTimeManager.set_time(8, 0, true)
	elif mins >= 910 and mins < 960:
		GameState.afternoon_assembly_attended = true
		QuestManager.complete_quest("Q010")
		QuestManager.complete_quest("Q011", "Kehadiran apel sore tercatat. Melanjutkan ke pukul 16:00.")
		GameTimeManager.set_time(16, 0, true)
	else:
		QuestManager.notification_requested.emit("Lapangan Apel", "Belum waktunya apel. Cek jadwal harian (Tab).", "info")


func _on_class_interact(_actor: Node3D) -> void:
	var mins := GameTimeManager.get_total_minutes_int()
	if mins >= 480 and mins < 615:
		GameState.class_sessions_visited[1] = true
		QuestManager.complete_quest("Q005", "Sesi pembelajaran I selesai. Lanjut istirahat pertama (10:15).")
		GameTimeManager.set_time(10, 15, true)
	elif mins >= 660 and mins < 750:
		GameState.class_sessions_visited[2] = true
		QuestManager.complete_quest("Q007", "Sesi pembelajaran II selesai. Lanjut istirahat kedua (12:30).")
		GameTimeManager.set_time(12, 30, true)
	elif mins >= 795 and mins < 910:
		GameState.class_sessions_visited[3] = true
		QuestManager.complete_quest("Q009", "Sesi pembelajaran III selesai. Kumpul apel sore (15:10).")
		GameTimeManager.set_time(15, 10, true)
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
