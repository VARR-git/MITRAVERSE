extends Node
## Daily schedule event controller (separated from Quest definitions).
## Emits phase signals for NPCs, HUD, audio bells, and quest transitions.

signal schedule_phase_changed(phase_id: String, title: String, subtitle: String)
signal morning_assembly_started()
signal morning_assembly_ended()
signal afternoon_assembly_prep_started()
signal afternoon_assembly_started()
signal afternoon_assembly_ended()
signal school_dismissed()

const AFTERNOON_PREP := 915
const DISMISSAL := 960

## Zero leaves the official start unspecified; the field activity is available during preparation.
@export var afternoon_assembly_start_minutes: int = 0

var current_phase: String = "home_morning"
var current_phase_title: String = "Persiapan di Rumah"
var schedule_entries: Array[Dictionary] = []


func _ready() -> void:
	build_schedule()
	GameTimeManager.event_triggered.connect(_on_event_triggered)


func build_schedule() -> void:
	schedule_entries = [
		{"id": "home_start",          "time": 300, "title": "Persiapan di Rumah"},
		{"id": "school_deadline",     "time": 405, "title": "Persiapan Apel Pagi"},
		{"id": "morning_assembly",    "time": 410, "title": "Apel Pagi"},
		{"id": "learning_1",          "time": 480, "title": "Sesi Pembelajaran I"},
		{"id": "break_1",             "time": 615, "title": "Istirahat Pertama"},
		{"id": "learning_2",          "time": 660, "title": "Sesi Pembelajaran II"},
		{"id": "break_2",             "time": 750, "title": "Istirahat Kedua"},
		{"id": "learning_3",          "time": 795, "title": "Sesi Pembelajaran III"},
		{"id": "afternoon_prep",      "time": AFTERNOON_PREP, "title": "Persiapan Apel Sore"},
	]
	if afternoon_assembly_start_minutes > AFTERNOON_PREP and afternoon_assembly_start_minutes < DISMISSAL:
		schedule_entries.append({"id": "afternoon_assembly", "time": afternoon_assembly_start_minutes, "title": "Apel Sore"})
	schedule_entries.append({"id": "go_home", "time": DISMISSAL, "title": "Pulang ke Rumah"})
	QuestManager.quests["Q010"]["deadline"] = afternoon_assembly_start_minutes if has_afternoon_start() else DISMISSAL
	QuestManager.quests["Q011"]["start"] = afternoon_assembly_start_minutes if has_afternoon_start() else AFTERNOON_PREP
	GameTimeManager.set_scheduled_events(schedule_entries)


func reset_schedule() -> void:
	build_schedule()
	current_phase = "home_morning"
	current_phase_title = "Persiapan di Rumah"
	QuestManager.activate_quest("Q001")
	QuestManager.activate_quest("Q002")
	schedule_phase_changed.emit("home_morning", current_phase_title, "Persiapkan diri dan berangkat ke sekolah.")


func has_afternoon_start() -> bool:
	return afternoon_assembly_start_minutes > AFTERNOON_PREP and afternoon_assembly_start_minutes < DISMISSAL


func _on_event_triggered(event_id: String, _minutes: int) -> void:
	match event_id:
		"school_deadline": # 06:45
			current_phase = "assembly_prep_morning"
			current_phase_title = "Persiapan Apel Pagi"
			if QuestManager.get_status("Q001") == QuestManager.Status.ACTIVE:
				QuestManager.miss_quest("Q001")
			if GameState.school_arrival_minutes < 0:
				QuestManager.miss_quest("Q002", "Waktu 06:45 telah tiba. Segera menuju sekolah untuk mengikuti apel.")
			AudioManager.play_sfx("assembly_chime", -4.0)
			QuestManager.activate_quest("Q003")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Bersiap mengikuti apel pagi di lapangan.")

		"morning_assembly": # 06:50
			current_phase = "morning_assembly"
			current_phase_title = "Apel Pagi"
			AudioManager.play_sfx("school_bell", -4.0)
			if QuestManager.get_status("Q003") == QuestManager.Status.ACTIVE:
				QuestManager.miss_quest("Q003")
			QuestManager.activate_quest("Q004")
			morning_assembly_started.emit()
			schedule_phase_changed.emit(current_phase, current_phase_title, "Berada di lapangan untuk mengikuti apel pagi.")

		"learning_1": # 08:00
			current_phase = "learning_1"
			current_phase_title = "Sesi Pembelajaran I"
			AudioManager.play_sfx("school_bell", -4.0)
			if GameState.morning_assembly_attended:
				QuestManager.complete_quest("Q004", "Apel pagi selesai.")
			else:
				QuestManager.miss_quest("Q004", "Apel pagi selesai. Mari ikuti pembelajaran sesi pertama.")
			morning_assembly_ended.emit()
			QuestManager.activate_quest("Q005")
			QuestManager.notification_requested.emit("Jadwal", "Apel pagi selesai. Sesi pembelajaran I dimulai.", "info")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Menuju Kelas X-1 untuk sesi pembelajaran I.")

		"break_1": # 10:15
			current_phase = "break_1"
			current_phase_title = "Istirahat Pertama"
			AudioManager.play_sfx("school_bell", -4.0)
			if GameState.class_sessions_visited[1]:
				QuestManager.complete_quest("Q005")
			else:
				QuestManager.miss_quest("Q005")
			QuestManager.activate_quest("Q006")
			QuestManager.notification_requested.emit("Istirahat", "Waktu istirahat pertama.", "info")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Waktu istirahat pertama.")

		"learning_2": # 11:00
			current_phase = "learning_2"
			current_phase_title = "Sesi Pembelajaran II"
			AudioManager.play_sfx("school_bell", -4.0)
			if QuestManager.get_status("Q006") == QuestManager.Status.ACTIVE:
				QuestManager.miss_quest("Q006")
			QuestManager.activate_quest("Q007")
			QuestManager.notification_requested.emit("Jadwal", "Istirahat selesai. Kembali ke kelas.", "info")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Istirahat selesai. Kembali ke kelas.")

		"break_2": # 12:30
			current_phase = "break_2"
			current_phase_title = "Istirahat Kedua"
			AudioManager.play_sfx("school_bell", -4.0)
			if GameState.class_sessions_visited[2]:
				QuestManager.complete_quest("Q007")
			else:
				QuestManager.miss_quest("Q007")
			QuestManager.activate_quest("Q008")
			QuestManager.notification_requested.emit("Istirahat", "Waktu istirahat kedua.", "info")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Waktu istirahat kedua.")

		"learning_3": # 13:15
			current_phase = "learning_3"
			current_phase_title = "Sesi Pembelajaran III"
			AudioManager.play_sfx("school_bell", -4.0)
			if QuestManager.get_status("Q008") == QuestManager.Status.ACTIVE:
				QuestManager.miss_quest("Q008")
			QuestManager.activate_quest("Q009")
			QuestManager.notification_requested.emit("Jadwal", "Istirahat selesai. Kembali ke kelas.", "info")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Istirahat selesai. Kembali ke kelas.")

		"afternoon_prep":
			current_phase = "assembly_prep_afternoon"
			current_phase_title = "Persiapan Apel Sore"
			AudioManager.play_sfx("assembly_chime", -4.0)
			if GameState.class_sessions_visited[3]:
				QuestManager.complete_quest("Q009")
			else:
				QuestManager.miss_quest("Q009")
			QuestManager.activate_quest("Q010")
			afternoon_assembly_prep_started.emit()
			if not has_afternoon_start():
				QuestManager.activate_quest("Q011")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Berkumpul di lapangan untuk apel sore.")

		"afternoon_assembly":
			current_phase = "afternoon_assembly"
			current_phase_title = "Apel Sore"
			AudioManager.play_sfx("school_bell", -4.0)
			if QuestManager.get_status("Q010") == QuestManager.Status.ACTIVE:
				QuestManager.miss_quest("Q010")
			QuestManager.activate_quest("Q011")
			afternoon_assembly_started.emit()
			schedule_phase_changed.emit(current_phase, current_phase_title, "Ikuti apel sore di lapangan hingga pukul 16:00.")

		"go_home": # 16:00
			current_phase = "go_home"
			current_phase_title = "Pulang ke Rumah"
			AudioManager.play_sfx("school_bell", -4.0)
			QuestManager.miss_quest("Q010")
			if GameState.afternoon_assembly_attended:
				QuestManager.complete_quest("Q011", "Apel sore selesai.")
			else:
				QuestManager.miss_quest("Q011", "Apel sore selesai. Saatnya pulang ke rumah.")
			afternoon_assembly_ended.emit()
			school_dismissed.emit()
			QuestManager.activate_quest("Q012")
			QuestManager.notification_requested.emit("Pulang", "Apel sore selesai. Pulang ke rumah dengan aman.", "info")
			schedule_phase_changed.emit(current_phase, current_phase_title, "Pulang ke rumah.")
