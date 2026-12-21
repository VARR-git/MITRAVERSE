class_name NPCManager
extends Node3D
## Manages 24 reusable NPCs:
##   - 16 Students (4 appearance variants)
##   - 6 Teachers (dark-blue dresscode!)
##   - 2 Staff (Security officer & Cafeteria worker)
## Follows exact user-requested daily schedule:
##   < 06:45 : Arrive & go to classrooms (NOT directly to assembly field!)
##   06:45   : Walk from classrooms to gather at assembly field
##   06:50   : Morning assembly begins (all gathered in neat formation!)
##   08:00   : Enter classrooms & sit for Learning Session I
##   10:15   : Break I (crowded cafeteria, chatting on corridor balcony, relaxing in class)
##   11:00   : Return to classrooms for Learning Session II
##   12:30   : Break II (crowded cafeteria, chatting on balcony & in class)
##   13:15   : Return to classrooms for Learning Session III
##   15:10   : Walk from classrooms to gather at assembly field for afternoon assembly
##   15:15   : Afternoon assembly begins (all gathered!)
##   16:00   : Walk out main gate to individual houses in residential neighborhood

const STUDENT_MODELS := [
	"res://assets/characters/students/student_male_a.glb",
	"res://assets/characters/students/student_male_b.glb",
	"res://assets/characters/students/student_female_a.glb",
	"res://assets/characters/students/student_female_b.glb",
]
const TEACHER_MALE := "res://assets/characters/teachers/teacher_male.glb"
const TEACHER_FEMALE := "res://assets/characters/teachers/teacher_female.glb"
const STAFF_SECURITY := "res://assets/characters/staff/staff_security.glb"
const STAFF_CAFETERIA := "res://assets/characters/staff/staff_cafeteria.glb"

# Reliable doorway & corridor routing waypoints
const DOOR_X1_IN := Vector3(-18.9, 0.16, -23.1)
const DOOR_X1_OUT := Vector3(-16.5, 0.16, -23.1)
const DOOR_PRAC_IN := Vector3(-18.9, 0.16, -33.5)
const DOOR_PRAC_OUT := Vector3(-16.5, 0.16, -33.5)
const CORR_EXIT_FIELD := Vector3(-13.8, 0.12, -23.1)
const GATE_MID := Vector3(2.0, 0.12, 16.5)
const ROAD_EW_MID := Vector3(2.0, 0.12, 35.8)

@export var npc_scene: PackedScene

var students: Array[NPCController] = []
var teachers: Array[NPCController] = []
var staff_npcs: Array[NPCController] = []

var assembly_slots: Array[Vector3] = []
var teacher_assembly_slots: Array[Vector3] = []
var classroom_slots: Array[Dictionary] = [] # {pos, room, yaw}
var teacher_class_slots: Array[Dictionary] = []
var break_slots: Array[Dictionary] = [] # {pos, room, state, yaw, path_type}
var home_destinations: Array[Vector3] = []
var _student_rooms: Array[int] = [] # 0 = Kelas X-1, 1 = Ruang Serbaguna


func _ready() -> void:
	_build_slots()
	_spawn_all_npcs()
	DailyScheduleManager.schedule_phase_changed.connect(_on_phase_changed)
	_on_phase_changed("home_morning", "", "")


func _build_slots() -> void:
	# 16 Student assembly slots (4 rows x 4 cols) facing West (+90 deg = toward flagpole & main building)
	for row in range(4):
		for col in range(4):
			assembly_slots.append(Vector3(-3.8 + col * 2.1, 0.10, -19.5 + row * 2.2))

	# 6 Teacher assembly slots neatly facing students (East, -90 deg)
	for i in range(6):
		teacher_assembly_slots.append(Vector3(-8.4 - (i / 3) * 1.3, 0.10, -18.5 + (i % 3) * 2.6))

	# 16 Classroom seats (clear of desks, facing North = 0 deg toward whiteboard!)
	# Students 0..5 -> 6 chairs inside Kelas X-1 (matching Desk_0..5 exactly!)
	for row in range(2):
		for col in range(3):
			var dx := -25.4 + col * 2.1
			var dz := -26.4 + row * 2.4
			classroom_slots.append({"pos": Vector3(dx, 0.16, dz + 0.55), "room": 0, "yaw": 0.0})
	# Students 6..9 -> rear study aisle inside Kelas X-1 (still clearly inside!)
	for i in range(4):
		classroom_slots.append({"pos": Vector3(-25.8 + i * 1.8, 0.16, -20.8), "room": 0, "yaw": 0.0})
	# Students 10..15 -> 6 seats around tables inside Ruang Serbaguna / Praktik!
	for i in range(3):
		classroom_slots.append({"pos": Vector3(-25.0 + i * 2.0, 0.16, -34.0), "room": 1, "yaw": 0.0})
	for i in range(3):
		classroom_slots.append({"pos": Vector3(-25.0 + i * 2.0, 0.16, -37.5), "room": 1, "yaw": 0.0})

	for i in range(16):
		_student_rooms.append(classroom_slots[i]["room"])

	# Teacher classroom positions (Kelas X-1, Ruang Serbaguna, Corridor, Admin)
	teacher_class_slots = [
		{"pos": Vector3(-22.2, 0.16, -29.2), "room": 0, "yaw": deg_to_rad(180)},
		{"pos": Vector3(-22.5, 0.16, -32.2), "room": 1, "yaw": deg_to_rad(180)},
		{"pos": Vector3(-16.5, 0.16, -25.5), "room": -1, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(-16.5, 0.16, -36.5), "room": -1, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(-11.8, 0.12, -4.5),  "room": -1, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(-20.2, 0.16, -28.0), "room": 0, "yaw": deg_to_rad(165)},
	]

	# Break slots: 8 crowded in Kantin Mitra, 4 chatting on corridor balcony, 4 chatting/relaxing inside Kelas X-1!
	break_slots = [
		# 8 in Kantin Mitra (benches + food counter queue)
		{"pos": Vector3(17.2, 0.16, -19.0), "area": "kantin", "state": NPCController.BehaviorState.RESTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(19.2, 0.16, -19.0), "area": "kantin", "state": NPCController.BehaviorState.RESTING, "yaw": deg_to_rad(90)},
		{"pos": Vector3(17.2, 0.16, -14.0), "area": "kantin", "state": NPCController.BehaviorState.RESTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(19.2, 0.16, -14.0), "area": "kantin", "state": NPCController.BehaviorState.RESTING, "yaw": deg_to_rad(90)},
		{"pos": Vector3(17.2, 0.16, -9.0),  "area": "kantin", "state": NPCController.BehaviorState.RESTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(22.1, 0.16, -16.5), "area": "kantin", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(22.1, 0.16, -14.2), "area": "kantin", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(22.1, 0.16, -11.5), "area": "kantin", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(-90)},
		# 4 chatting in pairs along red-pillar balcony corridor!
		{"pos": Vector3(-16.2, 0.16, -26.8), "area": "balcony", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(180)},
		{"pos": Vector3(-16.2, 0.16, -28.0), "area": "balcony", "state": NPCController.BehaviorState.CHATTING, "yaw": 0.0},
		{"pos": Vector3(-16.6, 0.16, -37.2), "area": "balcony", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(180)},
		{"pos": Vector3(-16.6, 0.16, -38.4), "area": "balcony", "state": NPCController.BehaviorState.CHATTING, "yaw": 0.0},
		# 4 relaxing / chatting inside Kelas X-1!
		{"pos": Vector3(-23.2, 0.16, -21.0), "area": "class", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(-22.0, 0.16, -21.0), "area": "class", "state": NPCController.BehaviorState.CHATTING, "yaw": deg_to_rad(90)},
		{"pos": Vector3(-25.4, 0.16, -25.8), "area": "class", "state": NPCController.BehaviorState.SITTING, "yaw": 0.0},
		{"pos": Vector3(-21.2, 0.16, -25.8), "area": "class", "state": NPCController.BehaviorState.SITTING, "yaw": 0.0},
	]

	# Residential home destinations for 16:00 dismissal!
	home_destinations = [
		Vector3(-28.0, 0.12, 47.0), Vector3(-26.5, 0.12, 47.2),
		Vector3(-26.0, 0.12, 30.8), Vector3(-14.0, 0.12, 30.8),
		Vector3(-12.5, 0.12, 30.8), Vector3(8.0, 0.12, 46.2),
		Vector3(9.5, 0.12, 46.2),   Vector3(18.0, 0.12, 30.8),
		Vector3(19.5, 0.12, 30.8),  Vector3(22.0, 0.12, 46.0),
		Vector3(23.5, 0.12, 46.0),  Vector3(-11.0, 0.12, 43.2),
		Vector3(-15.5, 0.12, 31.2), Vector3(12.5, 0.12, 41.2),
		Vector3(-29.5, 0.12, 47.0), Vector3(20.5, 0.12, 46.0),
	]


func _spawn_all_npcs() -> void:
	if not npc_scene:
		npc_scene = load("res://scenes/characters/npc_character.tscn") as PackedScene
	if not npc_scene:
		return

	var student_names := [
		"Budi", "Raka", "Siti", "Nadia", "Dimas", "Fajar", "Ayu", "Rina",
		"Arif", "Bagas", "Dewi", "Intan", "Tegar", "Farah", "Gilang", "Putri"
	]
	for i in range(16):
		var npc := npc_scene.instantiate() as NPCController
		add_child(npc)
		npc.setup_model(load(STUDENT_MODELS[i % STUDENT_MODELS.size()]), student_names[i], "student")
		npc.move_speed = randf_range(3.1, 3.6)
		# Half already inside their classrooms preparing, half arriving via gate toward classrooms!
		if i < 10:
			var sl := classroom_slots[i]
			npc.snap_to(sl["pos"], NPCController.BehaviorState.SITTING, sl["yaw"])
		else:
			npc.global_position = Vector3(-1.5 + (i - 10) * 1.4, 0.12, 19.5 + (i % 2) * 2.5)
		students.append(npc)

	# 6 Teachers wearing dark-blue uniforms!
	var t_names := ["Pak Hendra", "Bu Kartika", "Pak Wahyu", "Bu Rina", "Pak Agus", "Bu Dewi"]
	for idx in range(6):
		var t_npc := npc_scene.instantiate() as NPCController
		add_child(t_npc)
		var path := TEACHER_MALE if (idx % 2 == 0) else TEACHER_FEMALE
		t_npc.setup_model(load(path), t_names[idx], "teacher")
		t_npc.move_speed = 3.2
		var ts := teacher_class_slots[idx]
		t_npc.snap_to(ts["pos"], NPCController.BehaviorState.IDLE, ts["yaw"])
		teachers.append(t_npc)

	# 2 Staff
	var satpam := npc_scene.instantiate() as NPCController
	add_child(satpam)
	satpam.setup_model(load(STAFF_SECURITY), "Pak Joko (Satpam)", "security")
	satpam.snap_to(Vector3(8.5, 0.15, 13.0), NPCController.BehaviorState.IDLE, deg_to_rad(180))
	staff_npcs.append(satpam)

	var kantin_staff := npc_scene.instantiate() as NPCController
	add_child(kantin_staff)
	kantin_staff.setup_model(load(STAFF_CAFETERIA), "Ibu Sari (Kantin)", "cafeteria")
	kantin_staff.snap_to(Vector3(24.6, 0.16, -14.0), NPCController.BehaviorState.IDLE, deg_to_rad(90))
	staff_npcs.append(kantin_staff)


func _path_to_classroom(i: int, from_pos: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var room := _student_rooms[i]
	var door_out := DOOR_X1_OUT if room == 0 else DOOR_PRAC_OUT
	var door_in := DOOR_X1_IN if room == 0 else DOOR_PRAC_IN
	# If currently outside west building/corridor, enter via field corridor exit first
	if from_pos.x > -14.0:
		pts.append(Vector3(-13.5, 0.12, door_out.z))
	if from_pos.x > -18.0:
		pts.append(door_out)
		pts.append(door_in)
	pts.append(classroom_slots[i]["pos"])
	return pts


func _path_from_class_to_target(i: int, from_pos: Vector3, final_pos: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var room := _student_rooms[i]
	# Only exit doorway if actually inside the classroom!
	if from_pos.x < -18.0:
		var door_in := DOOR_X1_IN if room == 0 else DOOR_PRAC_IN
		var door_out := DOOR_X1_OUT if room == 0 else DOOR_PRAC_OUT
		pts.append(door_in)
		pts.append(door_out)
		pts.append(Vector3(-13.5, 0.12, door_out.z))
	pts.append(final_pos)
	return pts


func _on_phase_changed(phase_id: String, _title: String, _subtitle: String) -> void:
	var west_yaw := deg_to_rad(90.0)   # faces -X (toward flagpole & main building)
	var east_yaw := deg_to_rad(-90.0)  # faces +X (teachers facing students)

	match phase_id:
		"home_morning":
			# Before 06:45: students go to their CLASSROOMS first (NOT straight to assembly field!)
			for i in range(students.size()):
				var st := students[i]
				if i < 10:
					st.snap_to(classroom_slots[i]["pos"], NPCController.BehaviorState.SITTING, classroom_slots[i]["yaw"])
				else:
					var path := _path_to_classroom(i, st.global_position)
					st.navigate_path(path, NPCController.BehaviorState.MOVING_TO_CLASSROOM, NPCController.BehaviorState.SITTING, 0.0, 3.6)
			for idx in range(teachers.size()):
				var ts := teacher_class_slots[idx]
				teachers[idx].snap_to(ts["pos"], NPCController.BehaviorState.IDLE, ts["yaw"])

		"assembly_prep_morning", "assembly_prep_afternoon":
			# 06:45 / 15:10: walk out of classrooms briskly to gather at the assembly field!
			for i in range(students.size()):
				var st := students[i]
				var p := _path_from_class_to_target(i, st.global_position, assembly_slots[i])
				st.navigate_path(p, NPCController.BehaviorState.MOVING_TO_ASSEMBLY, NPCController.BehaviorState.ASSEMBLY_STANDING, west_yaw, 5.2)
			for idx in range(teachers.size()):
				var t := teachers[idx]
				var tp := _path_from_class_to_target(0, t.global_position, teacher_assembly_slots[idx]) if t.global_position.x < -18.0 else [teacher_assembly_slots[idx]]
				t.navigate_path(tp, NPCController.BehaviorState.MOVING_TO_ASSEMBLY, NPCController.BehaviorState.ASSEMBLY_STANDING, east_yaw, 4.8)

		"morning_assembly", "afternoon_assembly":
			# 06:50 / 15:15: assembly starts — ensure everyone is neatly gathered in formation!
			for i in range(students.size()):
				students[i].snap_to(assembly_slots[i], NPCController.BehaviorState.ASSEMBLY_STANDING, west_yaw)
			for idx in range(teachers.size()):
				teachers[idx].snap_to(teacher_assembly_slots[idx], NPCController.BehaviorState.ASSEMBLY_STANDING, east_yaw)

		"learning_1", "learning_2", "learning_3":
			# Students walk back into classrooms and sit facing the whiteboard!
			for i in range(students.size()):
				var st := students[i]
				var sl := classroom_slots[i]
				var path := _path_to_classroom(i, st.global_position)
				st.navigate_path(path, NPCController.BehaviorState.MOVING_TO_CLASSROOM, NPCController.BehaviorState.SITTING, sl["yaw"], 4.8)
			for idx in range(teachers.size()):
				var ts := teacher_class_slots[idx]
				var t := teachers[idx]
				var t_pts: Array[Vector3] = []
				if ts["room"] == 0:
					t_pts = [Vector3(-13.5, 0.12, -23.1), DOOR_X1_OUT, DOOR_X1_IN, ts["pos"]]
				elif ts["room"] == 1:
					t_pts = [Vector3(-13.5, 0.12, -33.5), DOOR_PRAC_OUT, DOOR_PRAC_IN, ts["pos"]]
				else:
					t_pts = [ts["pos"]]
				t.navigate_path(t_pts, NPCController.BehaviorState.WALKING, NPCController.BehaviorState.IDLE, ts["yaw"], 4.4)

		"break_1", "break_2":
			# Break time: crowded cafeteria, chatting pairs on corridor balcony, and relaxing in class!
			for i in range(students.size()):
				var st := students[i]
				var bs := break_slots[i]
				var pts: Array[Vector3]
				if bs["area"] == "class":
					pts = _path_to_classroom(i, st.global_position)
					pts[-1] = bs["pos"]
				elif bs["area"] == "balcony":
					pts = []
					if st.global_position.x < -18.0:
						pts.append(DOOR_X1_IN if _student_rooms[i] == 0 else DOOR_PRAC_IN)
						pts.append(DOOR_X1_OUT if _student_rooms[i] == 0 else DOOR_PRAC_OUT)
					pts.append(bs["pos"])
				else:
					pts = _path_from_class_to_target(i, st.global_position, bs["pos"])
				st.navigate_path(pts, NPCController.BehaviorState.MOVING_TO_CAFETERIA, bs["state"], bs["yaw"], 4.2)
			# Teachers relax at cafeteria entrance & corridor
			var t_break := [
				Vector3(15.6, 0.16, -11.5), Vector3(15.6, 0.16, -16.5),
				Vector3(-16.5, 0.16, -21.5), Vector3(-16.5, 0.16, -22.8),
				Vector3(-11.8, 0.12, -4.5), Vector3(-11.8, 0.12, -6.2),
			]
			for idx in range(teachers.size()):
				var t := teachers[idx]
				var p := _path_from_class_to_target(0, t.global_position, t_break[idx]) if t.global_position.x < -18.0 else [t_break[idx]]
				t.navigate_path(p, NPCController.BehaviorState.WALKING, NPCController.BehaviorState.CHATTING, east_yaw if idx < 2 else 0.0, 3.8)

		"go_home":
			# 16:00: everyone walks out the main gate and heads toward individual neighborhood houses!
			for i in range(students.size()):
				var st := students[i]
				var p: Array[Vector3] = []
				if st.global_position.x < -18.0:
					p.append(DOOR_X1_IN if _student_rooms[i] == 0 else DOOR_PRAC_IN)
					p.append(DOOR_X1_OUT if _student_rooms[i] == 0 else DOOR_PRAC_OUT)
				p.append(GATE_MID)
				p.append(ROAD_EW_MID)
				p.append(home_destinations[i % home_destinations.size()])
				st.navigate_path(p, NPCController.BehaviorState.LEAVING_SCHOOL, NPCController.BehaviorState.IDLE, deg_to_rad(180), 4.0)
			for idx in range(teachers.size()):
				var t := teachers[idx]
				var tp: Array[Vector3] = [GATE_MID, ROAD_EW_MID, Vector3(-18.0 + idx * 7.0, 0.12, 31.2)]
				t.navigate_path(tp, NPCController.BehaviorState.LEAVING_SCHOOL, NPCController.BehaviorState.IDLE, deg_to_rad(180), 3.6)


func get_debug_summary() -> Array[String]:
	var out: Array[String] = []
	for s in students:
		out.append("%s: %s (%.1f, %.1f)" % [s.npc_name, s.get_state_name(), s.global_position.x, s.global_position.z])
	for t in teachers:
		out.append("%s [Guru]: %s" % [t.npc_name, t.get_state_name()])
	for st in staff_npcs:
		out.append("%s: %s" % [st.npc_name, st.get_state_name()])
	return out
