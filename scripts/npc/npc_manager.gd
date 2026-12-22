class_name NPCManager
extends Node3D
## Manages 64 reusable NPCs:
##   - 56 Students (4 appearance variants)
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
##   15:15   : Walk from classrooms to gather for afternoon assembly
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
# Perimeter walkway centerlines (must match scenes/world/campus_walkway.tscn)
const WALK_WEST_X := -12.7
const WALK_EAST_X := 10.7
const WALK_SOUTH_Z := 2.2
const WALK_NORTH_Z := -35.0
const WALK_Y := 0.12
const WALK_ENTRY := Vector3(2.0, 0.12, 2.2)
# Reserved empty formation spot for the player (end of the front student row).
const PLAYER_ASSEMBLY_SLOT := Vector3(4.6, 0.10, -19.5)
# Teacher 0 stands at the podium as the assembly leader (pembina apel).
const PEMBINA_ASSEMBLY_SLOT := Vector3(-9.35, 0.10, -14.95)
# Upper-floor levels and stairwell waypoints (matching Gedung C in game_world.tscn).
const FLOOR_2_Y := 3.74
const FLOOR_3_Y := 7.34
const NORTH_ROOM_Z_SHIFT := -12.94
const CORR_GF_NORTH := Vector3(-16.3, 0.16, -47.0)
const OUTSIDE_STAIR_GF := Vector3(-13.5, 0.12, -47.0)
const STAIR_A_BOTTOM := Vector3(-18.6, 0.16, -47.0)
const STAIR_A_LANDING_N := Vector3(-23.7, 1.95, -47.0)
const STAIR_A_LANDING_S := Vector3(-23.7, 1.95, -44.4)
const STAIR_A_TOP := Vector3(-16.3, 3.74, -44.4)
const CORR_2F_NORTH := Vector3(-16.3, 3.74, -47.0)
const STAIR_B_BOTTOM := Vector3(-18.6, 3.74, -47.0)
const STAIR_B_LANDING_N := Vector3(-23.7, 5.53, -47.0)
const STAIR_B_LANDING_S := Vector3(-23.7, 5.53, -44.4)
const STAIR_B_TOP := Vector3(-16.3, 7.34, -44.4)
# 0 = Kelas X-1, 1 = Ruang Serbaguna, 2..5 = upstairs classrooms (2 per floor).
const ROOM_FLOOR_Y := [0.16, 0.16, 3.74, 3.74, 7.34, 7.34]
const ROOM_DOOR_Z := [-23.1, -33.5, -23.1, -33.5, -23.1, -33.5]
# Stagger departures so travel time brings small groups through the gate.
const STUDENT_DEPARTURES := [
	330, 335, 339, 336, 336, 347, 351, 351, 358, 363, 363, 369, 368, 372, 368, 371,
	310, 310, 311, 311, 312, 312, 313, 313, 314, 314, 315, 315, 316, 316, 317, 317,
	318, 318, 319, 319, 320, 320, 321, 321, 322, 322, 323, 323, 324, 324, 325, 325,
	326, 326, 327, 327, 328, 328, 329, 329,
]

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
var _morning_commute := false


func _ready() -> void:
	_build_slots()
	_spawn_all_npcs()
	DailyScheduleManager.schedule_phase_changed.connect(_on_phase_changed)
	GameTimeManager.minute_passed.connect(_dispatch_morning_students)


func _build_slots() -> void:
	# 56 Student assembly slots (8 rows x 7 cols) facing West (+90 deg = toward flagpole & main building)
	var grid_slots: Array[Vector3] = []
	for row in range(8):
		for col in range(7):
			grid_slots.append(Vector3(-4.6 + col * 2.1, 0.10, -22.8 + row * 2.4))
	# The 17th slot stays empty for the player; the rest of the grid seats the other students.
	for i in range(16):
		assembly_slots.append(grid_slots[i])
	assembly_slots.append(PLAYER_ASSEMBLY_SLOT)
	for i in range(16, grid_slots.size()):
		assembly_slots.append(grid_slots[i])

	# 6 Teacher assembly slots neatly facing students (East, -90 deg)
	for i in range(6):
		teacher_assembly_slots.append(Vector3(-8.4 + (i / 3) * 1.3, 0.10, -18.5 + (i % 3) * 2.6))
	# Teacher 0 acts as the assembly leader (pembina apel) beside the podium.
	teacher_assembly_slots[0] = PEMBINA_ASSEMBLY_SLOT

	# 16 Classroom seats (clear of desks, facing North = 0 deg toward whiteboard!)
	# Students 0..5 -> 6 chairs inside Kelas X-1 (matching Desk_0..5 exactly!)
	for row in range(2):
		for col in range(3):
			var dx := -25.4 + col * 2.1
			var dz := -26.4 + row * 2.4
			classroom_slots.append({"pos": Vector3(dx, 0.16, dz + 0.55), "room": 0, "yaw": 0.0})
	# Students 6..9 -> rear row inside Kelas X-1.
	for i in range(4):
		classroom_slots.append({"pos": Vector3(-25.8 + i * 1.8, 0.16, -20.8), "room": 0, "yaw": 0.0})
	# Students 10..15 -> 6 seats around tables inside Ruang Serbaguna / Praktik!
	for i in range(3):
		classroom_slots.append({"pos": Vector3(-25.0 + i * 2.0, 0.16, -34.0), "room": 1, "yaw": 0.0})
	for i in range(3):
		classroom_slots.append({"pos": Vector3(-25.0 + i * 2.0, 0.16, -37.5), "room": 1, "yaw": 0.0})
	# Students 16..55 -> 10 seats in each upstairs classroom, matching its Kelas X-1 furniture layout.
	for room in range(2, 6):
		var fy: float = FLOOR_2_Y if room < 4 else FLOOR_3_Y
		var z_shift: float = 0.0 if room % 2 == 0 else NORTH_ROOM_Z_SHIFT
		for row in range(2):
			for col in range(3):
				classroom_slots.append({"pos": Vector3(-25.4 + col * 2.1, fy, -26.4 + row * 2.4 + 0.55 + z_shift), "room": room, "yaw": 0.0})
		for i in range(4):
			classroom_slots.append({"pos": Vector3(-25.8 + i * 1.8, fy, -20.8 + z_shift), "room": room, "yaw": 0.0})

	# Desk 5 / Chair 5 is reserved for the player's math worksheet; student 5 stands at the rear aisle.
	classroom_slots[5] = {"pos": Vector3(-19.4, 0.16, -21.6), "room": 0, "yaw": 0.0, "stand": true}

	for i in range(classroom_slots.size()):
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
		{"pos": Vector3(16.55, 0.16, -19.0), "seat": Vector3(17.56, 0.15, -19.0), "area": "kantin", "state": NPCController.BehaviorState.SITTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(19.2, 0.16, -19.0), "seat": Vector3(18.84, 0.15, -19.0), "area": "kantin", "state": NPCController.BehaviorState.SITTING, "yaw": deg_to_rad(90)},
		{"pos": Vector3(16.55, 0.16, -14.0), "seat": Vector3(17.56, 0.15, -14.0), "area": "kantin", "state": NPCController.BehaviorState.SITTING, "yaw": deg_to_rad(-90)},
		{"pos": Vector3(19.2, 0.16, -14.0), "seat": Vector3(18.84, 0.15, -14.0), "area": "kantin", "state": NPCController.BehaviorState.SITTING, "yaw": deg_to_rad(90)},
		{"pos": Vector3(17.2, 0.16, -9.0),  "seat": Vector3(17.56, 0.15, -9.0), "area": "kantin", "state": NPCController.BehaviorState.SITTING, "yaw": deg_to_rad(-90)},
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
		{"pos": classroom_slots[0]["pos"], "area": "class", "state": NPCController.BehaviorState.SITTING, "yaw": 0.0},
		{"pos": classroom_slots[2]["pos"], "area": "class", "state": NPCController.BehaviorState.SITTING, "yaw": 0.0},
	]
	# The 40 upstairs students stay at their own desks during breaks.
	for i in range(16, 56):
		break_slots.append({"pos": classroom_slots[i]["pos"], "area": "class", "state": NPCController.BehaviorState.SITTING, "yaw": 0.0})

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
		"Arif", "Bagas", "Dewi", "Intan", "Tegar", "Farah", "Gilang", "Putri",
		"Adi", "Bima", "Citra", "Dani", "Eka", "Fira", "Galih", "Hana",
		"Indra", "Jihan", "Kamil", "Laila", "Miko", "Nisa", "Oscar", "Puspita",
		"Qori", "Rafi", "Salsa", "Taufik", "Umar", "Vina", "Wawan", "Yuni",
		"Zaki", "Alya", "Bayu", "Clara", "Diki", "Erna", "Farhan", "Gita",
		"Hendra", "Ika", "Joko", "Kartika", "Lutfi", "Maya", "Naufal", "Olivia",
	]
	for i in range(student_names.size()):
		var npc := npc_scene.instantiate() as NPCController
		add_child(npc)
		npc.setup_model(load(STUDENT_MODELS[i % STUDENT_MODELS.size()]), student_names[i], "student")
		npc.desk_seat = classroom_slots[i]["pos"]
		npc.move_speed = randf_range(3.1, 3.6)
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


func _walkway_point(x: float, z: float) -> Vector3:
	return Vector3(x, WALK_Y, clampf(z, WALK_NORTH_Z, WALK_SOUTH_Z))


## Walkway waypoints between two campus positions: along the west/east strip,
## crossing at the north connector when it is closer than the south one.
func _walkway_route(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	var from_east := from_pos.x > 9.0
	var to_east := to_pos.x > 9.0
	var pts: Array[Vector3] = []
	if not from_east and from_pos.x > -9.0:
		# Inside the courtyard: reach the walkway via the clear south-west corner (board & flagpole sit near its middle).
		pts.append(_walkway_point(WALK_WEST_X, WALK_SOUTH_Z))
	else:
		pts.append(_walkway_point(WALK_EAST_X if from_east else WALK_WEST_X, from_pos.z))
	if from_east != to_east:
		var cross_z := WALK_NORTH_Z if (from_pos.z + to_pos.z) * 0.5 < -18.0 else WALK_SOUTH_Z
		pts.append(Vector3(WALK_EAST_X if from_east else WALK_WEST_X, WALK_Y, cross_z))
		pts.append(Vector3(WALK_WEST_X if from_east else WALK_EAST_X, WALK_Y, cross_z))
	pts.append(_walkway_point(WALK_EAST_X if to_east else WALK_WEST_X, to_pos.z))
	return pts


## Walkway waypoints from a campus position out through the main gate.
func _walkway_to_gate(from_pos: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if from_pos.x > 9.0:
		pts.append(_walkway_point(WALK_EAST_X, from_pos.z))
		pts.append(_walkway_point(WALK_EAST_X, WALK_SOUTH_Z))
	else:
		pts.append(_walkway_point(WALK_WEST_X, from_pos.z))
		pts.append(_walkway_point(WALK_WEST_X, WALK_SOUTH_Z))
	pts.append(WALK_ENTRY)
	pts.append(GATE_MID)
	pts.append(ROAD_EW_MID)
	return pts


func _classroom_arrival_state(slot: Dictionary) -> int:
	return NPCController.BehaviorState.IDLE if slot.get("stand", false) else NPCController.BehaviorState.SITTING


func _student_assembly_slot(i: int) -> Vector3:
	return assembly_slots[i] if i < 16 else assembly_slots[i + 1]


func _is_inside_own_room(i: int, pos: Vector3) -> bool:
	var room := _student_rooms[i]
	if absf(pos.y - float(ROOM_FLOOR_Y[room])) > 1.2 or pos.x > -18.2 or pos.x < -28.2:
		return false
	var north_side := room == 1 or room == 3 or room == 5
	return pos.z > (-43.3 if north_side else -30.6) and pos.z < -30.7


func _stair_up_points(target_floor: int) -> Array[Vector3]:
	var pts: Array[Vector3] = [STAIR_A_BOTTOM, STAIR_A_LANDING_N, STAIR_A_LANDING_S, STAIR_A_TOP]
	if target_floor >= 3:
		pts.append(CORR_2F_NORTH)
		pts.append(STAIR_B_BOTTOM)
		pts.append(STAIR_B_LANDING_N)
		pts.append(STAIR_B_LANDING_S)
		pts.append(STAIR_B_TOP)
	return pts


func _stair_down_points(room: int) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if room >= 4:
		pts.append(STAIR_B_TOP)
		pts.append(STAIR_B_LANDING_S)
		pts.append(STAIR_B_LANDING_N)
		pts.append(CORR_2F_NORTH)
	pts.append(STAIR_A_TOP)
	pts.append(STAIR_A_LANDING_S)
	pts.append(STAIR_A_LANDING_N)
	pts.append(CORR_GF_NORTH)
	pts.append(OUTSIDE_STAIR_GF)
	return pts


func _route_to_own_seat(i: int, from_pos: Vector3) -> Array[Vector3]:
	var room := _student_rooms[i]
	var seat: Vector3 = classroom_slots[i]["pos"]
	if _is_inside_own_room(i, from_pos):
		return [seat]
	var pts: Array[Vector3] = []
	if room <= 1:
		var door_out := DOOR_X1_OUT if room == 0 else DOOR_PRAC_OUT
		var door_in := DOOR_X1_IN if room == 0 else DOOR_PRAC_IN
		pts.append_array(_walkway_route(from_pos, Vector3(-13.5, WALK_Y, door_out.z)))
		pts.append(Vector3(-13.5, WALK_Y, door_out.z))
		pts.append(door_out)
		pts.append(door_in)
		pts.append(seat)
		return pts
	pts.append_array(_walkway_route(from_pos, OUTSIDE_STAIR_GF))
	pts.append(OUTSIDE_STAIR_GF)
	pts.append(CORR_GF_NORTH)
	pts.append_array(_stair_up_points(2 if room < 4 else 3))
	var fy: float = ROOM_FLOOR_Y[room]
	pts.append(Vector3(-16.3, fy, ROOM_DOOR_Z[room]))
	pts.append(Vector3(-19.0, fy, ROOM_DOOR_Z[room]))
	pts.append(seat)
	return pts


func _exit_route_from_seat(i: int) -> Array[Vector3]:
	var room := _student_rooms[i]
	var pts: Array[Vector3] = []
	if room <= 1:
		var door_in := DOOR_X1_IN if room == 0 else DOOR_PRAC_IN
		var door_out := DOOR_X1_OUT if room == 0 else DOOR_PRAC_OUT
		pts.append(door_in)
		pts.append(door_out)
		pts.append(Vector3(-13.5, WALK_Y, door_out.z))
		return pts
	var fy: float = ROOM_FLOOR_Y[room]
	pts.append(Vector3(-19.0, fy, ROOM_DOOR_Z[room]))
	pts.append(Vector3(-16.4, fy, ROOM_DOOR_Z[room]))
	pts.append_array(_stair_down_points(room))
	return pts


func set_students_marching(active: bool) -> void:
	for student in students:
		student.set_marching_in_place(active)


func place_pembina_at_podium() -> void:
	if teachers.is_empty():
		return
	teachers[0].snap_to(PEMBINA_ASSEMBLY_SLOT, NPCController.BehaviorState.ASSEMBLY_STANDING, deg_to_rad(-90.0))


func set_pembina_speaking(enabled: bool) -> void:
	if not teachers.is_empty():
		teachers[0].set_podium_speaking(enabled)


func is_pembina_speaking() -> bool:
	return not teachers.is_empty() and teachers[0].is_podium_speaking()


func is_students_marching() -> bool:
	return not students.is_empty() and students[0].is_marching_in_place()


func _path_to_classroom(i: int, from_pos: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var room := _student_rooms[i]
	var seat: Vector3 = classroom_slots[i]["pos"]
	if room <= 1:
		var door_out := DOOR_X1_OUT if room == 0 else DOOR_PRAC_OUT
		var door_in := DOOR_X1_IN if room == 0 else DOOR_PRAC_IN
		# Enter along the perimeter walkways instead of crossing the courtyard center.
		if from_pos.x > -14.0:
			if from_pos.z > WALK_SOUTH_Z:
				pts.append(WALK_ENTRY)
			# Enter via the south-west corner so the route stays on the clear walkway strip.
			pts.append(_walkway_point(WALK_WEST_X, WALK_SOUTH_Z))
			pts.append(_walkway_point(WALK_WEST_X, door_out.z))
			pts.append(Vector3(-13.5, 0.12, door_out.z))
		if from_pos.x > -18.0:
			pts.append(door_out)
			pts.append(door_in)
		pts.append(seat)
		return pts
	# Upstairs classrooms: a student already in the room just returns to their seat.
	if _is_inside_own_room(i, from_pos):
		return [seat]
	# Otherwise follow the west walkway to the stairwell, climb, and enter the room.
	if from_pos.x > -14.0:
		if from_pos.z > WALK_SOUTH_Z:
			pts.append(WALK_ENTRY)
		pts.append(_walkway_point(WALK_WEST_X, WALK_SOUTH_Z))
		pts.append(_walkway_point(WALK_WEST_X, STAIR_A_BOTTOM.z))
		pts.append(OUTSIDE_STAIR_GF)
	pts.append(CORR_GF_NORTH)
	pts.append_array(_stair_up_points(2 if room < 4 else 3))
	var fy: float = ROOM_FLOOR_Y[room]
	pts.append(Vector3(-16.3, fy, ROOM_DOOR_Z[room]))
	pts.append(Vector3(-19.0, fy, ROOM_DOOR_Z[room]))
	pts.append(seat)
	return pts


func _path_from_class_to_target(i: int, from_pos: Vector3, final_pos: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var room := _student_rooms[i]
	var route_from := from_pos
	if room <= 1:
		# Only exit doorway if actually inside the classroom!
		if from_pos.x < -18.0:
			var door_in := DOOR_X1_IN if room == 0 else DOOR_PRAC_IN
			var door_out := DOOR_X1_OUT if room == 0 else DOOR_PRAC_OUT
			pts.append(door_in)
			pts.append(door_out)
			pts.append(Vector3(-13.5, 0.12, door_out.z))
			route_from = Vector3(-13.5, WALK_Y, door_out.z)
	else:
		var fy: float = ROOM_FLOOR_Y[room]
		if from_pos.x < -18.0 and absf(from_pos.y - fy) < 1.5:
			pts.append(Vector3(-19.0, fy, ROOM_DOOR_Z[room]))
			pts.append(Vector3(-16.4, fy, ROOM_DOOR_Z[room]))
		pts.append_array(_stair_down_points(room))
		route_from = OUTSIDE_STAIR_GF
	pts.append_array(_walkway_route(route_from, final_pos))
	pts.append(final_pos)
	return pts


func _dispatch_morning_students(minute: int) -> void:
	if not _morning_commute:
		return
	for i in range(students.size()):
		var student := students[i]
		if student.visible or minute < STUDENT_DEPARTURES[i]:
			continue
		student.show()
		var path: Array[Vector3] = [ROAD_EW_MID, GATE_MID]
		path.append_array(_path_to_classroom(i, GATE_MID))
		var slot := classroom_slots[i]
		student.navigate_path(path, NPCController.BehaviorState.MOVING_TO_CLASSROOM, _classroom_arrival_state(slot), slot["yaw"], 3.6)


func _on_phase_changed(phase_id: String, _title: String, _subtitle: String) -> void:
	var west_yaw := deg_to_rad(90.0)   # faces -X (toward flagpole & main building)
	var east_yaw := deg_to_rad(-90.0)  # faces +X (teachers facing students)
	_morning_commute = phase_id == "home_morning"
	var assembly_phase := phase_id == "assembly_prep_morning" or phase_id == "assembly_prep_afternoon" \
		or phase_id == "morning_assembly" or phase_id == "afternoon_assembly"
	if assembly_phase:
		set_students_marching(true)
		set_pembina_speaking(false)
	else:
		set_students_marching(false)
		set_pembina_speaking(false)

	match phase_id:
		"home_morning":
			for i in range(students.size()):
				var st := students[i]
				st.snap_to(home_destinations[i % home_destinations.size()], NPCController.BehaviorState.IDLE)
				st.wear_backpack()
				st.hide()
			for idx in range(teachers.size()):
				var ts := teacher_class_slots[idx]
				teachers[idx].snap_to(ts["pos"], NPCController.BehaviorState.IDLE, ts["yaw"])

		"assembly_prep_morning", "assembly_prep_afternoon":
			# Walk out of classrooms briskly to gather at the assembly field.
			for i in range(students.size()):
				var st := students[i]
				var asm_slot := _student_assembly_slot(i)
				var p := _path_from_class_to_target(i, st.global_position, asm_slot)
				st.navigate_path(p, NPCController.BehaviorState.MOVING_TO_ASSEMBLY, NPCController.BehaviorState.ASSEMBLY_STANDING, west_yaw, 5.2)
			for idx in range(teachers.size()):
				var t := teachers[idx]
				var tp := _path_from_class_to_target(1 if t.global_position.z < -31.0 else 0, t.global_position, teacher_assembly_slots[idx])
				t.navigate_path(tp, NPCController.BehaviorState.MOVING_TO_ASSEMBLY, NPCController.BehaviorState.ASSEMBLY_STANDING, east_yaw, 4.8)

		"learning_1", "learning_2", "learning_3":
			# Students walk back into classrooms and sit facing the whiteboard!
			for i in range(students.size()):
				var st := students[i]
				var sl := classroom_slots[i]
				var path := _path_to_classroom(i, st.global_position)
				st.navigate_path(path, NPCController.BehaviorState.MOVING_TO_CLASSROOM, _classroom_arrival_state(sl), sl["yaw"], 4.8)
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
					if _is_inside_own_room(i, st.global_position):
						pts = []
						pts.append(bs["pos"])
					else:
						pts = _path_from_class_to_target(i, st.global_position, bs["pos"])
				elif bs["area"] == "balcony":
					pts = []
					if st.global_position.x < -18.0:
						pts.append(DOOR_X1_IN if _student_rooms[i] == 0 else DOOR_PRAC_IN)
						pts.append(DOOR_X1_OUT if _student_rooms[i] == 0 else DOOR_PRAC_OUT)
					pts.append(bs["pos"])
				else:
					pts = _path_from_class_to_target(i, st.global_position, bs["pos"])
				st.navigate_path(pts, NPCController.BehaviorState.MOVING_TO_CAFETERIA, bs["state"], bs["yaw"], 4.2, bs.get("seat", Vector3.INF))
			# Teachers relax at cafeteria entrance & corridor
			var t_break := [
				Vector3(15.6, 0.16, -11.5), Vector3(15.6, 0.16, -16.5),
				Vector3(-16.5, 0.16, -21.5), Vector3(-16.5, 0.16, -22.8),
				Vector3(-11.8, 0.12, -4.5), Vector3(-11.8, 0.12, -6.2),
			]
			for idx in range(teachers.size()):
				var t := teachers[idx]
				var p := _path_from_class_to_target(1 if t.global_position.z < -31.0 else 0, t.global_position, t_break[idx])
				t.navigate_path(p, NPCController.BehaviorState.WALKING, NPCController.BehaviorState.CHATTING, east_yaw if idx < 2 else 0.0, 3.8)

		"go_home":
			# 16:00: students collect their backpack from their classroom desk, then everyone walks home.
			for i in range(students.size()):
				var st := students[i]
				var p: Array[Vector3] = _route_to_own_seat(i, st.global_position)
				p.append_array(_exit_route_from_seat(i))
				var outside := OUTSIDE_STAIR_GF if _student_rooms[i] >= 2 else Vector3(-13.5, WALK_Y, (DOOR_X1_OUT if _student_rooms[i] == 0 else DOOR_PRAC_OUT).z)
				p.append_array(_walkway_to_gate(outside))
				p.append(home_destinations[i % home_destinations.size()])
				st.navigate_path(p, NPCController.BehaviorState.LEAVING_SCHOOL, NPCController.BehaviorState.IDLE, deg_to_rad(180), 4.2)
			for idx in range(teachers.size()):
				var t := teachers[idx]
				var tp: Array[Vector3] = _walkway_to_gate(t.global_position)
				tp.append(Vector3(-18.0 + idx * 7.0, 0.12, 31.2))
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
