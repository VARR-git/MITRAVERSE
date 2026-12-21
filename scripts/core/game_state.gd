extends Node
## Global game state, settings, and daily attendance tracking for MITRAVERSE.

signal graphics_quality_changed(level: int)
signal day_completed(report: Dictionary)
signal preparation_updated(flags: Dictionary)

enum GraphicsQuality { LOW = 0, MEDIUM = 1, HIGH = 2 }

var graphics_quality: int = GraphicsQuality.MEDIUM
var mouse_sensitivity: float = 0.0028
var master_volume: float = 0.8
var day_name: String = "SELASA"
var debug_mode_enabled: bool = OS.is_debug_build()

# Preparation flags at home
var prep_flags: Dictionary = {
	"checked_clock": false,
	"changed_uniform": false,
	"prepared_bag": false,
	"left_house": false,
}

# Daily attendance records
var school_arrival_minutes: int = -1
var arrived_on_time: bool = false
var morning_assembly_attended: bool = false
var afternoon_assembly_attended: bool = false
var class_sessions_visited: Dictionary = {1: false, 2: false, 3: false}
var cafeteria_visited: bool = false
var home_return_minutes: int = -1
var day_finished: bool = false
var active_objective_target: Vector3 = Vector3.ZERO
var active_objective_label: String = ""
var has_objective_marker: bool = false


func reset_day() -> void:
	for k in prep_flags.keys():
		prep_flags[k] = false
	school_arrival_minutes = -1
	arrived_on_time = false
	morning_assembly_attended = false
	afternoon_assembly_attended = false
	class_sessions_visited = {1: false, 2: false, 3: false}
	cafeteria_visited = false
	home_return_minutes = -1
	day_finished = false
	has_objective_marker = false
	active_objective_label = ""


func mark_prep(flag_name: String) -> void:
	if prep_flags.has(flag_name) and not prep_flags[flag_name]:
		prep_flags[flag_name] = true
		preparation_updated.emit(prep_flags.duplicate())


func all_home_prep_done() -> bool:
	return prep_flags["changed_uniform"] and prep_flags["prepared_bag"]


func set_objective_marker(pos: Vector3, label: String, visible_flag: bool = true) -> void:
	active_objective_target = pos
	active_objective_label = label
	has_objective_marker = visible_flag


func set_graphics_quality(level: int) -> void:
	graphics_quality = clampi(level, 0, 2)
	graphics_quality_changed.emit(graphics_quality)


func build_daily_report(completed_count: int, missed_count: int, total_count: int) -> Dictionary:
	return {
		"day_name": day_name,
		"school_arrival_minutes": school_arrival_minutes,
		"arrived_on_time": arrived_on_time,
		"morning_assembly": morning_assembly_attended,
		"afternoon_assembly": afternoon_assembly_attended,
		"class_sessions": class_sessions_visited.values().count(true),
		"cafeteria_visited": cafeteria_visited,
		"home_return_minutes": home_return_minutes,
		"completed_quests": completed_count,
		"missed_quests": missed_count,
		"total_quests": total_count,
	}
