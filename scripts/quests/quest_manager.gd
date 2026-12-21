extends Node
## Reusable QuestManager handling Q001–Q012 lifecycle, signals, and educational feedback.

signal quest_activated(quest_id: String, data: Dictionary)
signal quest_completed(quest_id: String, data: Dictionary, feedback: String)
signal quest_missed(quest_id: String, data: Dictionary, feedback: String)
signal quests_updated()
signal notification_requested(title: String, message: String, kind: String)

enum Status { LOCKED = 0, AVAILABLE = 1, ACTIVE = 2, COMPLETED = 3, MISSED = 4 }

var quests: Dictionary = {} # id -> Dictionary
var quest_order: Array[String] = []


func _ready() -> void:
	init_default_quests()


func init_default_quests() -> void:
	quests.clear()
	quest_order.clear()
	var defs: Array[Dictionary] = [
		{
			"id": "Q001", "title": "Persiapan sebelum berangkat",
			"description": "Ganti seragam dan siapkan tas sekolah sebelum berangkat.",
			"start": 300, "deadline": 405, "target_label": "Rumah",
			"target_pos": Vector3(-12.0, 1.0, 52.0),
			"ok": "Persiapan rapi! Kebiasaan baik dimulai dari rumah.",
			"miss": "Waktu berangkat sudah dekat. Yuk, segera menuju sekolah."
		},
		{
			"id": "Q002", "title": "Tiba di sekolah sebelum 06:45",
			"description": "Berjalan menuju gerbang utama SMK Mitra Industri MM2100 sebelum pukul 06:45.",
			"start": 300, "deadline": 405, "target_label": "Gerbang Sekolah",
			"target_pos": Vector3(2.0, 1.0, 12.0),
			"ok": "Hebat! Kamu tiba tepat waktu. Disiplin waktu adalah kunci sukses.",
			"miss": "Kamu tiba lewat pukul 06:45. Besok coba berangkat lebih awal ya!"
		},
		{
			"id": "Q003", "title": "Bersiap apel pagi",
			"description": "Menuju lapangan apel dan bersiap di barisan kelasmu.",
			"start": 405, "deadline": 410, "target_label": "Lapangan Apel",
			"target_pos": Vector3(-2.0, 1.0, -14.0),
			"ok": "Bagus! Kamu sudah siap di barisan apel pagi.",
			"miss": "Apel pagi sudah dimulai. Segera masuk ke barisan dengan tertib."
		},
		{
			"id": "Q004", "title": "Mengikuti apel pagi",
			"description": "Ikuti apel pagi di lapangan hingga selesai pukul 08:00.",
			"start": 410, "deadline": 480, "target_label": "Lapangan Apel",
			"target_pos": Vector3(-2.0, 1.0, -14.0),
			"ok": "Apel pagi selesai diikuti dengan tertib. Semangat belajar!",
			"miss": "Kehadiran apel pagi terlewat. Tetap ikuti kegiatan sekolah berikutnya."
		},
		{
			"id": "Q005", "title": "Kegiatan pembelajaran sesi pertama",
			"description": "Menuju Kelas X-1 untuk mengikuti sesi pembelajaran pertama (08:00–10:15).",
			"start": 480, "deadline": 615, "target_label": "Kelas X-1",
			"target_pos": Vector3(-21.0, 1.0, -24.5),
			"ok": "Sesi pembelajaran I selesai dengan baik.",
			"miss": "Sesi pembelajaran I telah berakhir. Siapkan diri untuk sesi berikutnya."
		},
		{
			"id": "Q006", "title": "Istirahat pertama",
			"description": "Waktu istirahat pertama (10:15–11:00). Kunjungi Kantin Mitra atau area santai.",
			"start": 615, "deadline": 660, "target_label": "Kantin Mitra",
			"target_pos": Vector3(19.0, 1.0, -14.0),
			"ok": "Istirahat pertama menyegarkan! Tetap jaga kebersihan kantin.",
			"miss": "Istirahat pertama selesai. Saatnya kembali ke kelas."
		},
		{
			"id": "Q007", "title": "Kegiatan pembelajaran sesi kedua",
			"description": "Kembali ke Kelas X-1 untuk mengikuti sesi pembelajaran kedua (11:00–12:30).",
			"start": 660, "deadline": 750, "target_label": "Kelas X-1",
			"target_pos": Vector3(-21.0, 1.0, -24.5),
			"ok": "Sesi pembelajaran II diikuti dengan fokus!",
			"miss": "Sesi pembelajaran II telah berakhir."
		},
		{
			"id": "Q008", "title": "Istirahat kedua",
			"description": "Waktu istirahat kedua (12:30–13:15). Manfaatkan untuk makan siang dan beristirahat.",
			"start": 750, "deadline": 795, "target_label": "Kantin Mitra",
			"target_pos": Vector3(19.0, 1.0, -14.0),
			"ok": "Istirahat kedua selesai dengan nyaman.",
			"miss": "Istirahat kedua telah selesai. Kembali ke kelas dengan tertib."
		},
		{
			"id": "Q009", "title": "Kegiatan pembelajaran sesi ketiga",
			"description": "Ikuti sesi pembelajaran terakhir di Kelas X-1 (13:15–15:15).",
			"start": 795, "deadline": 915, "target_label": "Kelas X-1",
			"target_pos": Vector3(-21.0, 1.0, -24.5),
			"ok": "Semua sesi kelas hari ini telah kamu ikuti dengan baik!",
			"miss": "Sesi pembelajaran III selesai."
		},
		{
			"id": "Q010", "title": "Bersiap apel sore",
			"description": "Mulai berkumpul di lapangan apel pukul 15:15.",
			"start": 915, "deadline": 960, "target_label": "Lapangan Apel",
			"target_pos": Vector3(-2.0, 1.0, -14.0),
			"ok": "Kamu siap di barisan apel sore!",
			"miss": "Apel sore sudah dimulai. Segera bergabung ke barisan."
		},
		{
			"id": "Q011", "title": "Menyelesaikan apel sore",
			"description": "Ikuti apel sore di lapangan hingga pukul 16:00.",
			"start": 915, "deadline": 960, "target_label": "Lapangan Apel",
			"target_pos": Vector3(-2.0, 1.0, -14.0),
			"ok": "Apel sore selesai! Terima kasih sudah menjaga kedisiplinan.",
			"miss": "Kehadiran apel sore terlewat. Hati-hati di perjalanan pulang."
		},
		{
			"id": "Q012", "title": "Pulang ke rumah",
			"description": "Sekolah selesai. Berjalan pulang kembali ke rumah dengan aman.",
			"start": 960, "deadline": -1, "target_label": "Rumah",
			"target_pos": Vector3(-12.0, 1.0, 56.0),
			"ok": "Selamat sampai di rumah! Hari sekolah yang hebat.",
			"miss": ""
		},
	]
	for d in defs:
		d["status"] = Status.LOCKED
		quests[d["id"]] = d
		quest_order.append(d["id"])
	quests_updated.emit()


func reset_quests() -> void:
	init_default_quests()


func activate_quest(id: String) -> void:
	if not quests.has(id):
		return
	var q: Dictionary = quests[id]
	if q["status"] != Status.LOCKED and q["status"] != Status.AVAILABLE:
		return
	q["status"] = Status.ACTIVE
	_update_marker()
	quest_activated.emit(id, q)
	quests_updated.emit()


func complete_quest(id: String, custom_message: String = "") -> void:
	if not quests.has(id):
		return
	var q: Dictionary = quests[id]
	if q["status"] != Status.ACTIVE:
		return
	q["status"] = Status.COMPLETED
	_update_marker()
	var msg: String = custom_message if custom_message != "" else q["ok"]
	AudioManager.play_sfx("quest_complete", -6.0)
	quest_completed.emit(id, q, msg)
	notification_requested.emit("Quest Selesai: " + q["title"], msg, "success")
	quests_updated.emit()


func miss_quest(id: String, custom_message: String = "") -> void:
	if not quests.has(id):
		return
	var q: Dictionary = quests[id]
	if q["status"] != Status.ACTIVE:
		return
	q["status"] = Status.MISSED
	_update_marker()
	var msg: String = custom_message if custom_message != "" else q["miss"]
	AudioManager.play_sfx("quest_missed", -8.0)
	quest_missed.emit(id, q, msg)
	notification_requested.emit("Catatan: " + q["title"], msg, "warning")
	quests_updated.emit()


func _update_marker() -> void:
	var q := get_active_quest()
	GameState.set_objective_marker(q.get("target_pos", Vector3.ZERO), q.get("target_label", ""), not q.is_empty())


func get_status(id: String) -> int:
	if not quests.has(id):
		return Status.LOCKED
	return int(quests[id]["status"])


func get_active_quest() -> Dictionary:
	# Return the highest-priority active quest
	for id in quest_order:
		if quests[id]["status"] == Status.ACTIVE:
			return quests[id]
	return {}


func get_counts() -> Dictionary:
	var c: int = 0
	var m: int = 0
	for id in quest_order:
		var st: int = quests[id]["status"]
		if st == Status.COMPLETED:
			c += 1
		elif st == Status.MISSED:
			m += 1
	return {"completed": c, "missed": m, "total": quest_order.size()}
