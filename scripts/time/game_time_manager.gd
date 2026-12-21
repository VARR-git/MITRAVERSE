extends Node
## Centralized 24-hour deterministic in-game clock.
## Starts at exactly 05:00 (300.0 minutes). Default scale: 1 real second = 1 in-game minute.

signal time_changed(total_minutes: float, hour: int, minute: int)
signal minute_passed(total_minutes_int: int)
signal event_triggered(event_id: String, minutes: int)
signal paused_changed(is_paused: bool)

const START_MINUTES: float = 300.0 # 05:00

@export var time_scale_minutes_per_second: float = 1.0

var total_minutes: float = START_MINUTES
var is_paused: bool = true
var _last_minute_int: int = -1
var _triggered_events: Dictionary = {}
var _scheduled_events: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	reset_clock()


func _process(delta: float) -> void:
	if is_paused:
		return
	advance_minutes(delta * time_scale_minutes_per_second)


func reset_clock(start_min: float = START_MINUTES) -> void:
	total_minutes = start_min
	_last_minute_int = int(floor(total_minutes))
	_triggered_events.clear()
	time_changed.emit(total_minutes, get_hour(), get_minute())


func set_scheduled_events(events: Array[Dictionary]) -> void:
	_scheduled_events = events.duplicate(true)
	_scheduled_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] < b["time"])


func advance_minutes(amount: float) -> void:
	if amount <= 0.0:
		return
	var target := minf(total_minutes + amount, 1439.99)
	var cur_int: int = int(floor(target))
	if cur_int != _last_minute_int:
		# Step through every crossed minute so events never skip
		for m in range(_last_minute_int + 1, cur_int + 1):
			total_minutes = float(m)
			_last_minute_int = m
			var was_paused := is_paused
			minute_passed.emit(m)
			_check_events(m)
			if is_paused and not was_paused:
				target = total_minutes
				break
	total_minutes = target
	time_changed.emit(total_minutes, get_hour(), get_minute())


func set_time(hour: int, minute: int, trigger_missed_events: bool = true) -> void:
	var target: float = float(clampi(hour, 0, 23) * 60 + clampi(minute, 0, 59))
	if target < total_minutes:
		# Rewinding the clock alone cannot rewind quests, NPCs, or attendance.
		return
	if trigger_missed_events:
		advance_minutes(target - total_minutes)
	else:
		total_minutes = target
		_last_minute_int = int(floor(target))
		time_changed.emit(total_minutes, get_hour(), get_minute())


func _check_events(current_min: int) -> void:
	for ev in _scheduled_events:
		var id: String = ev["id"]
		var trigger_min: int = int(ev["time"])
		if current_min == trigger_min and not _triggered_events.has(id):
			_triggered_events[id] = true
			event_triggered.emit(id, current_min)


func has_event_triggered(id: String) -> bool:
	return _triggered_events.has(id)


func pause_time() -> void:
	if not is_paused:
		is_paused = true
		paused_changed.emit(true)


func resume_time() -> void:
	if is_paused:
		is_paused = false
		paused_changed.emit(false)


func set_time_scale(minutes_per_sec: float) -> void:
	time_scale_minutes_per_second = clampf(minutes_per_sec, 0.1, 60.0)


func get_hour() -> int:
	return int(floor(total_minutes)) / 60


func get_minute() -> int:
	return int(floor(total_minutes)) % 60


func get_total_minutes_int() -> int:
	return int(floor(total_minutes))


func get_formatted_time(minutes_val: int = -1) -> String:
	var m_total: int = minutes_val if minutes_val >= 0 else get_total_minutes_int()
	var h: int = (m_total / 60) % 24
	var m: int = m_total % 60
	return "%02d:%02d" % [h, m]
