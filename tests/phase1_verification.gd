extends Node
## Day-loop regressions. Pass --verify-navigation after `--` for full route traversal.

const MathWorksheetScript := preload("res://scripts/ui/math_worksheet.gd")

var passed: int = 0
var failed: int = 0


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		passed += 1
		print("  [PASS] %s" % label)
	else:
		failed += 1
		print("  [FAIL] %s %s" % [label, detail])


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== MITRAVERSE PHASE 1 AUTOMATED VERIFICATION ===")
	var world_ps := load("res://scenes/main/game_world.tscn") as PackedScene
	_check("game_world.tscn loads cleanly", world_ps != null)
	if not world_ps:
		get_tree().quit(1)
		return
	var world := world_ps.instantiate() as GameWorldController
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameTimeManager.pause_time()

	# 1. Start at home at 05:00
	_check("Starts at 05:00 (300 min)", GameTimeManager.get_formatted_time() == "05:00" and GameTimeManager.get_total_minutes_int() == 300)
	_check("Player spawns inside bedroom", world.player != null and world.player.global_position.distance_to(Vector3(-13.8, 0.25, 55.2)) < 0.8)

	# 2. Verify rigged character skeleton & 14 animations
	var player_anim: AnimationPlayer = null
	var player_skel: Skeleton3D = null
	for n in world.player.find_children("*", "", true, false):
		if n is AnimationPlayer: player_anim = n
		if n is Skeleton3D: player_skel = n
	_check("Player has real Skeleton3D (20 bones)", player_skel != null and player_skel.get_bone_count() >= 18)
	_check("Player has >= 14 animations", player_anim != null and player_anim.get_animation_list().size() >= 14)

	# 3. Verify NavigationRegion3D has baked polygons
	var nav := world.get_node_or_null("NavigationRegion3D") as NavigationRegion3D
	_check("NavigationMesh baked with polygons", nav != null and nav.navigation_mesh != null and nav.navigation_mesh.get_polygon_count() > 0)

	# 4. Verify NPC count (56 students + 6 teachers + 2 staff = 64!)
	_check("NPCManager spawned 56 students + 6 teachers + 2 staff",
		world.npc_manager != null and world.npc_manager.students.size() == 56 and world.npc_manager.teachers.size() == 6 and world.npc_manager.staff_npcs.size() == 2,
		"s=%d t=%d st=%d" % [world.npc_manager.students.size(), world.npc_manager.teachers.size(), world.npc_manager.staff_npcs.size()])

	# 5. Verify NO MOONWALK: NPC GLB child rotated 180 deg so forward matches Godot -Z
	var first_student := world.npc_manager.students[0]
	var mesh_child := first_student.model_pivot.get_child(0) as Node3D
	_check("NPC mesh rotated 180 deg (moonwalk fixed)", mesh_child != null and is_equal_approx(absf(mesh_child.rotation_degrees.y), 180.0),
		"rot_y=%.1f" % (mesh_child.rotation_degrees.y if mesh_child else -999.0))

	_check("At 05:00 the students have not left their homes", world.npc_manager.students.all(
		func(student: NPCController) -> bool: return not student.visible and not student.has_target))

	# 7. Home preparation & arrival
	world._on_change_uniform(world.player)
	world._on_prepare_bag(world.player)
	_check("Home preparation completes Q001", QuestManager.get_status("Q001") == QuestManager.Status.COMPLETED)

	GameTimeManager.set_time(6, 44, true)
	_check("Before 06:45 students head to classrooms", world.npc_manager.students.all(
		func(student: NPCController) -> bool: return student.state == NPCController.BehaviorState.MOVING_TO_CLASSROOM))
	world.teleport_named_location("gate")
	var gate_start := world.player.global_position
	Input.action_press("move_forward")
	for i in range(42):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check("Camera-relative movement crosses the real gate threshold", world.player.global_position.z < gate_start.z - 1.5 and world.player.is_on_floor())
	_check("Arrival before 06:45 on time (Q002 completed)", GameState.arrived_on_time and QuestManager.get_status("Q002") == QuestManager.Status.COMPLETED)
	_check("Paused clock does not cross a deadline during movement", GameTimeManager.get_total_minutes_int() == 404)
	world.player.teleport_to(Vector3(-4.2, 0.25, 18), 0)
	Input.action_press("move_forward")
	for i in range(42):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check("Walking into a gate pillar stops the player capsule", world.player.global_position.z > 16.3)

	# 8. 06:45 prep -> students move to assembly field
	GameTimeManager.set_time(6, 45, true)
	var moving_to_asm := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_ASSEMBLY:
			moving_to_asm += 1
	_check("06:45 students walk from classrooms to assembly field", moving_to_asm == 56, "count=%d" % moving_to_asm)
	_check("Teachers receive assembly routes", world.npc_manager.teachers.all(func(npc): return npc.has_target))
	_check("06:45 starts the school mars for morning gathering", AudioManager.is_assembly_music_playing())
	_check("Formation reserves a 17th empty slot for the player",
		world.npc_manager.assembly_slots.size() == 57
		and world.npc_manager.assembly_slots[16].is_equal_approx(NPCManager.PLAYER_ASSEMBLY_SLOT))
	var assembly_interact := world.get_node_or_null("Interactables/AssemblySkipInteract") as InteractableArea
	_check("Assembly interaction is placed inside the player's formation slot",
		assembly_interact != null
		and absf(assembly_interact.global_position.x - NPCManager.PLAYER_ASSEMBLY_SLOT.x) < 0.2
		and absf(assembly_interact.global_position.z - NPCManager.PLAYER_ASSEMBLY_SLOT.z) < 0.2)

	# Enter the field through the actual Area3D before the bell.
	world.teleport_named_location("field")
	for i in range(18):
		await get_tree().physics_frame
	var floor_y := world.player.global_position.y
	Input.action_press("jump")
	for i in range(14):
		await get_tree().physics_frame
	Input.action_release("jump")
	_check("Jump leaves the ground", world.player.global_position.y > floor_y + 0.45 and not world.player.is_on_floor())
	for i in range(70):
		await get_tree().physics_frame
	_check("Player lands on the courtyard collider", world.player.is_on_floor() and absf(world.player.global_position.y - 0.10) < 0.04)
	_check("Field entry before the bell does not yet award attendance", not GameState.morning_assembly_attended)
	GameTimeManager.set_time(6, 50, true)
	var assigned_asm := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_ASSEMBLY:
			assigned_asm += 1
	_check("06:50 keeps formation routes without teleporting", assigned_asm == 56)
	_check("06:50 credits a player inside the field at the bell", GameState.morning_assembly_attended)
	# Regression: stepping out and back into the field after 06:50 must re-credit attendance,
	# and interacting for the assembly must jump to 08:00 instead of reporting it unavailable.
	world.player.teleport_to(Vector3(2.0, 0.25, 18.0), 0.0)
	for i in range(4):
		await get_tree().physics_frame
	world.teleport_named_location("field")
	for i in range(4):
		await get_tree().physics_frame
	_check("Re-entering the field during morning assembly restores attendance", GameState.morning_assembly_attended)
	_check("Students march in place while waiting for the assembly interaction",
		world.npc_manager.is_students_marching()
		and world.npc_manager.students.all(func(s: NPCController) -> bool: return s.is_marching_in_place()))
	assembly_interact.trigger_interaction(world.player)
	_check("Morning assembly interaction starts the drone and student-POV cinematic",
		world.assembly_cinematic.is_playing()
		and not world.player.controls_enabled
		and not world.npc_manager.is_students_marching())
	_check("Cinematic shows the pembina apel speaking at the podium with its camera active",
		world.npc_manager.is_pembina_speaking()
		and (world.assembly_cinematic.get_node("CinematicCamera") as Camera3D).current)
	_check("Cinematic holds the clock before session I", GameTimeManager.get_total_minutes_int() == 410)
	world.assembly_cinematic.skip()
	_check("Finishing the cinematic jumps straight to session I at 08:00 and completes Q004",
		GameTimeManager.get_total_minutes_int() == 480
		and DailyScheduleManager.current_phase == "learning_1"
		and QuestManager.get_status("Q004") == QuestManager.Status.COMPLETED
		and not world.assembly_cinematic.is_playing()
		and world.player.controls_enabled and world.player.camera.current)
	_check("Morning assembly interaction stops the school mars", not AudioManager.is_assembly_music_playing())
	_check("Pembina apel is placed at the podium", world.npc_manager.teachers[0].global_position.distance_to(NPCManager.PEMBINA_ASSEMBLY_SLOT) < 0.05)

	# 10. 08:00 learning session I -> all 56 students head to classrooms!
	GameTimeManager.set_time(8, 0, true)
	_check("Staying in the field completes Q004", QuestManager.get_status("Q004") == QuestManager.Status.COMPLETED)
	var heading_class := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_CLASSROOM or s.state == NPCController.BehaviorState.SITTING:
			heading_class += 1
	_check("08:00 all 56 students enter/sit in classrooms", heading_class == 56, "count=%d" % heading_class)

	# 10b. Kelas X-1 keeps Desk_5 / Chair_5 free for the player; interacting starts the math worksheet.
	var chair5 := world.find_child("Chair_5") as Node3D
	var desk5 := world.find_child("Desk_5") as Node3D
	var student5 := world.npc_manager.students[5]
	_check("Kelas X-1 keeps Desk_5 and Chair_5 empty for the player",
		desk5 != null and chair5 != null and student5.desk_seat.distance_to(chair5.global_position) > 1.0
		and world.npc_manager.classroom_slots[5].get("stand", false) == true)
	var desk_interact := world.get_node_or_null("Interactables/ClassDeskInteract") as InteractableArea
	_check("Learning session I desk prompt starts Gerakan 15 Menit - Matematika",
		desk_interact != null and desk_interact.prompt_text == "Kerjakan Gerakan 15 Menit - Matematika")
	world.teleport_named_location("classroom")
	for i in range(2):
		await get_tree().physics_frame
	desk_interact.trigger_interaction(world.player)
	await get_tree().process_frame
	await get_tree().process_frame
	var worksheet: MathWorksheetScript = world.math_worksheet
	_check("Interacting at the empty desk opens the 10-question math paper in first person",
		worksheet != null and worksheet.is_open() and worksheet.questions.size() == 10
		and worksheet.answer_fields.size() == 10 and not world.player.model_pivot.visible
		and world.is_worksheet_first_person() and world.player._seated)
	_check("Math paper shows the school name and worksheet title",
		worksheet.school_label.text == "SMK Mitra Industri"
		and worksheet.title_label.text == "Gerakan 15 Menit - Matematika")
	_check("Selesai button stays disabled until all 10 answers are filled", worksheet.finish_button.disabled)
	for i in range(worksheet.questions.size()):
		var expected := int(worksheet.questions[i]["answer"])
		var field: LineEdit = worksheet.answer_fields[i]
		field.text = str(expected if i < 8 else expected + 1)
		field.text_changed.emit(field.text)
	_check("Selesai button enables after all 10 answers are filled", not worksheet.finish_button.disabled)
	worksheet.finish_button.pressed.emit()
	_check("Math worksheet grades 8 correct, 2 wrong as score 80",
		worksheet.is_graded and worksheet.correct_count == 8 and worksheet.wrong_count == 2 and worksheet.score == 80)
	_check("Finishing Gerakan 15 Menit jumps to Istirahat Pertama (10:15) and completes Q005",
		GameTimeManager.get_total_minutes_int() == 615
		and DailyScheduleManager.current_phase == "break_1"
		and GameState.class_sessions_visited[1]
		and QuestManager.get_status("Q005") == QuestManager.Status.COMPLETED)
	worksheet.continue_button.pressed.emit()
	await get_tree().process_frame
	_check("Leaving the paper returns to third-person control",
		not worksheet.is_open() and world.player.controls_enabled and world.player.model_pivot.visible
		and world.player.camera.current and not world.is_worksheet_first_person() and not world.player._seated)
	world.teleport_named_location("field")
	for i in range(4):
		await get_tree().physics_frame

	# 11. 10:15 break I -> mix of cafeteria, balcony chatting, and class relaxing!
	GameTimeManager.set_time(10, 15, true)
	var kantin_cnt := 0
	var balcony_cnt := 0
	var class_cnt := 0
	for i in range(world.npc_manager.students.size()):
		if world.npc_manager.students[i].state != NPCController.BehaviorState.MOVING_TO_CAFETERIA:
			continue
		var area: String = world.npc_manager.break_slots[i]["area"]
		if area == "kantin": kantin_cnt += 1
		elif area == "balcony": balcony_cnt += 1
		elif area == "class": class_cnt += 1
	_check("10:15 break splits across cafeteria(8), balcony(4), class(44)", kantin_cnt == 8 and balcony_cnt == 4 and class_cnt == 44,
		"k=%d b=%d c=%d" % [kantin_cnt, balcony_cnt, class_cnt])

	GameTimeManager.set_time(15, 10, true)
	_check("15:10 is still class time", DailyScheduleManager.current_phase == "learning_3")
	GameTimeManager.set_time(15, 15, true)
	_check("15:15 starts preparation; default schedule has no official start", DailyScheduleManager.current_phase == "assembly_prep_afternoon" and not DailyScheduleManager.has_afternoon_start())
	var aft_moving := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_ASSEMBLY:
			aft_moving += 1
	_check("15:15 students walk toward assembly field", aft_moving == 56, "count=%d" % aft_moving)
	_check("15:15 starts the school mars for afternoon gathering", AudioManager.is_assembly_music_playing())
	assembly_interact.trigger_interaction(world.player)
	_check("Afternoon assembly interaction ends at 16:00, completes Q011, and stops the mars",
		GameTimeManager.get_total_minutes_int() == 960
		and DailyScheduleManager.current_phase == "go_home"
		and QuestManager.get_status("Q011") == QuestManager.Status.COMPLETED
		and not AudioManager.is_assembly_music_playing())

	# 14. 16:00 dismissal -> students leave school toward houses!
	GameTimeManager.set_time(16, 0, true)
	_check("Remaining in the afternoon field completes Q011", QuestManager.get_status("Q011") == QuestManager.Status.COMPLETED)
	var leaving_cnt := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.LEAVING_SCHOOL:
			leaving_cnt += 1
	_check("16:00 all 56 students walk home out of school", leaving_cnt == 56, "count=%d" % leaving_cnt)

	# 15. Return home completes day
	GameTimeManager.set_time(16, 15, true)
	world._on_home_arrival(world.player)
	_check("Returning home completes day & pauses clock", GameState.day_finished and GameTimeManager.is_paused and QuestManager.get_status("Q012") == QuestManager.Status.COMPLETED)

	world.teleport_named_location("gate")
	for i in range(4):
		await get_tree().physics_frame
	world.start_new_day()
	GameTimeManager.pause_time()
	for i in range(4):
		await get_tree().physics_frame
	_check("Restart resets attendance, quests, and clock", GameTimeManager.get_total_minutes_int() == 300 and not GameState.morning_assembly_attended and QuestManager.get_status("Q004") == QuestManager.Status.LOCKED)
	GameTimeManager.set_time(6, 45)
	world._on_school_arrival(world.player)
	_check("06:45 arrival is late; skipped preparation is missed", not GameState.arrived_on_time and QuestManager.get_status("Q002") == QuestManager.Status.MISSED and QuestManager.get_status("Q001") == QuestManager.Status.MISSED)
	world._on_home_arrival(world.player)
	_check("Returning before dismissal cannot complete the day", not GameState.day_finished)
	GameTimeManager.set_time(16, 0)
	_check("Missing both assemblies never awards attendance", QuestManager.get_status("Q004") == QuestManager.Status.MISSED and QuestManager.get_status("Q011") == QuestManager.Status.MISSED)
	_check("Skipped breaks are missed", QuestManager.get_status("Q006") == QuestManager.Status.MISSED and QuestManager.get_status("Q008") == QuestManager.Status.MISSED)
	_check("At home at dismissal completes the missed-attendance day", GameState.day_finished)
	DailyScheduleManager.afternoon_assembly_start_minutes = 930
	world.start_new_day()
	GameTimeManager.pause_time()
	world.teleport_named_location("field")
	for i in range(4):
		await get_tree().physics_frame
	GameTimeManager.set_time(15, 15)
	_check("Configured afternoon start keeps attendance locked during preparation", QuestManager.get_status("Q011") == QuestManager.Status.LOCKED)
	GameTimeManager.set_time(15, 30)
	_check("Configured start credits field occupancy at the boundary", DailyScheduleManager.current_phase == "afternoon_assembly" and GameState.afternoon_assembly_attended)
	world.teleport_named_location("gate")
	for i in range(4):
		await get_tree().physics_frame
	world.teleport_named_location("field")
	for i in range(4):
		await get_tree().physics_frame
	GameTimeManager.set_time(16, 0)
	_check("Leaving and returning late forfeits configured afternoon attendance", QuestManager.get_status("Q011") == QuestManager.Status.MISSED)
	DailyScheduleManager.afternoon_assembly_start_minutes = 0
	await _verify_map_features(world)
	await _verify_wing_extension(world)
	await _verify_road_traffic(world)
	if "--verify-navigation" in OS.get_cmdline_user_args():
		await _verify_navigation(world)
	AudioManager.stop_ambience()
	AudioManager.stop_day_sounds()
	world.free()
	# Godot's audio thread uses wall time even in fixed-FPS simulations.
	var drain_until := Time.get_ticks_msec() + 100
	while Time.get_ticks_msec() < drain_until:
		await get_tree().process_frame
	print("=== SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func _verify_wing_extension(world: GameWorldController) -> void:
	var stairs_ok := true
	for stair_name in ["StairA1_Ramp", "StairA2_Ramp", "StairB1_Ramp", "StairB2_Ramp"]:
		var ramp := world.find_child(stair_name, true, false) as Node3D
		if ramp == null or ramp.find_child(stair_name + "_Col", false, false) == null:
			stairs_ok = false
	_check("Stairwell has four ramp colliders connecting floors 1-3", stairs_ok)
	var d2a := world.find_child("Kelas2A_Desk_0", true, false) as Node3D
	var d2b := world.find_child("Kelas2B_Desk_0", true, false) as Node3D
	var d3a := world.find_child("Kelas3A_Desk_0", true, false) as Node3D
	var d3b := world.find_child("Kelas3B_Desk_0", true, false) as Node3D
	_check("Four new classrooms have desks on floors 2 and 3",
		d2a != null and d2b != null and d3a != null and d3b != null
		and absf(d2a.global_position.y - 3.74) < 0.1 and absf(d2b.global_position.y - 3.74) < 0.1
		and absf(d3a.global_position.y - 7.34) < 0.1 and absf(d3b.global_position.y - 7.34) < 0.1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var map := world.get_world_3d().navigation_map
	var from := NPCManager.OUTSIDE_STAIR_GF
	var nav_ok := true
	for student_idx in [16, 36]:
		var target: Vector3 = world.npc_manager.classroom_slots[student_idx]["pos"]
		var path := NavigationServer3D.map_get_path(map, from, target, true)
		if path.size() < 2 or path[-1].distance_to(target) > 1.5 or absf(path[-1].y - target.y) > 1.2:
			nav_ok = false
	_check("Navigation paths reach 2F and 3F classroom seats from the stairwell entrance", nav_ok)
	# A short player traversal check: walk the first ramp collider and confirm the capsule climbs it.
	var probe := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	shape.shape = capsule
	probe.add_child(shape)
	world.add_child(probe)
	probe.global_position = Vector3(-17.3, 0.3, -46.98)
	await get_tree().physics_frame
	for frame in range(240):
		probe.velocity = Vector3(-3.0, 0.0, 0.0)
		probe.move_and_slide()
		await get_tree().physics_frame
		if probe.global_position.x < -23.2:
			break
	_check("Player-scale body can walk up the ramp to the first landing",
		probe.global_position.x < -23.2 and probe.global_position.y > 1.7,
		"pos=%s" % str(probe.global_position))
	probe.queue_free()


func _verify_road_traffic(world: GameWorldController) -> void:
	var road := world.get_node("NavigationRegion3D/StaticWorld/Roads/RoadEW") as MeshInstance3D
	var cars := road.get_children().filter(func(child: Node) -> bool: return child.scene_file_path.ends_with("/car_sedan.glb"))
	var half_length := (road.mesh as BoxMesh).size.x * 0.5
	var lane_size := [0, 0]
	var correct := true
	var wrapped: Dictionary = {}
	for car: Node3D in cars:
		lane_size[0 if car.position.z < 0.0 else 1] += 1
	for frame in range(750):
		var previous := cars.map(func(car: Node3D) -> float: return car.position.x)
		await get_tree().process_frame
		for i in range(cars.size()):
			var car: Node3D = cars[i]
			var direction := 1.0 if car.position.z < 0.0 else -1.0
			var movement: float = (car.position.x - previous[i]) * direction
			if movement < -half_length:
				wrapped[car] = true
			else:
				correct = correct and (frame == 0 or movement > 0.0)
			correct = correct and absf(car.position.x) <= half_length and car.basis.z.x * direction > 0.99
	_check("RoadEW traffic keeps left in both directions and loops at the ends",
		correct and lane_size == [2, 2] and wrapped.size() == 4)


func _verify_map_features(world: GameWorldController) -> void:
	world.start_new_day()
	GameTimeManager.pause_time()
	GameTimeManager.set_time(12, 0)
	await get_tree().process_frame
	var sky_mat := world.get_node("WorldEnvironment").environment.sky.sky_material as ShaderMaterial
	_check("Sky uses the procedural cloud shader", sky_mat != null and sky_mat.shader != null and sky_mat.shader.resource_path == "res://shaders/sky_clouds.gdshader")
	_check("Cloud colour follows the time of day", sky_mat != null and (sky_mat.get_shader_parameter("cloud_color") as Color).is_equal_approx(Color(1.0, 0.99, 0.97)))

	# Each side starts 5 m inside its wall and runs outward for 1.5 s.
	for side in [
		["East", -90.0, Vector3.RIGHT],
		["West", 90.0, Vector3.LEFT],
		["South", 180.0, Vector3.BACK],
		["North", 0.0, Vector3.FORWARD],
	]:
		var wall := world.get_node("MapBoundaries/Boundary" + side[0]) as CollisionShape3D
		var outward: Vector3 = side[2]
		var shape := wall.shape as BoxShape3D
		var half_depth := absf(shape.size.dot(outward)) * 0.5
		var limit := wall.global_position.dot(outward) - half_depth
		var start_point := outward * (limit - 5.0)
		start_point.y = 0.25
		world.player.teleport_to(start_point, side[1])
		await get_tree().physics_frame
		var start: Vector3 = world.player.global_position
		Input.action_press("move_forward")
		Input.action_press("sprint")
		for i in range(90):
			await get_tree().physics_frame
		Input.action_release("move_forward")
		Input.action_release("sprint")
		var pos: Vector3 = world.player.global_position
		var start_axis := start.dot(outward)
		var end_axis := pos.dot(outward)
		_check("Invisible %s map boundary stops the player" % side[0].to_lower(),
			end_axis - start_axis > 1.5 and limit - end_axis >= 0.25 and world.player.is_on_floor(),
			"start=%.2f end=%.2f limit=%.2f" % [start_axis, end_axis, limit])


	# Campus walkways: green strips with yellow edges and arrows, plus NPC route use.
	var walkway := world.get_node_or_null("NavigationRegion3D/StaticWorld/CampusWalkway")
	var strips := walkway.get_children() if walkway else []
	var strips_ok := strips.size() == 6
	for strip in strips:
		var surface: MeshInstance3D = strip.get_node_or_null("Surface")
		var edge_l: MeshInstance3D = strip.get_node_or_null("EdgeLeft")
		var edge_r: MeshInstance3D = strip.get_node_or_null("EdgeRight")
		var arrows: Node = strip.get_node_or_null("Arrows")
		var green := (surface.material_override as StandardMaterial3D).albedo_color if surface else Color.BLACK
		var yellow := (edge_l.material_override as StandardMaterial3D).albedo_color if edge_l else Color.BLACK
		var arrow_ok: bool = arrows != null and arrows.get_child_count() >= 1
		if arrow_ok:
			var arrow: Node = arrows.get_child(0)
			var shaft: MeshInstance3D = arrow.get_node_or_null("Shaft")
			var head: MeshInstance3D = arrow.get_node_or_null("Head")
			var shaft_mat := shaft.material_override as StandardMaterial3D if shaft else null
			var head_mat := head.material_override as StandardMaterial3D if head else null
			arrow_ok = shaft != null and head != null and head.mesh is PrismMesh \
				and shaft_mat != null and shaft_mat.albedo_color.g > 0.9 \
				and head_mat != null and head_mat.albedo_color.g > 0.9
		var box: BoxMesh = surface.mesh as BoxMesh if surface else null
		var half_x: float = (box.size.z if absf(strip.rotation_degrees.y) > 45.0 else box.size.x) * 0.5 if box else 99.0
		strips_ok = strips_ok and surface != null and box != null and green.g > green.r and green.g > green.b \
			and edge_l != null and edge_r != null and yellow.r > yellow.g and yellow.g > yellow.b \
			and arrow_ok and strip.position.y > 0.10 \
			and strip.position.x - half_x >= -14.0 and strip.position.x + half_x <= 12.0
	_check("Campus walkways are 6 editable model strips with green slabs, yellow edges and arrow meshes",
		strips_ok, "strips=%d" % strips.size())
	var morning_path := world.npc_manager._path_to_classroom(0, Vector3(2.0, 0.12, 16.5))
	var canteen_path := world.npc_manager._path_from_class_to_target(0, Vector3(-25.0, 0.16, -25.85), Vector3(18.0, 0.16, -14.0))
	_check("NPC routes follow the west walkway to class and the east walkway to the canteen",
		morning_path.has(Vector3(NPCManager.WALK_WEST_X, NPCManager.WALK_Y, NPCManager.WALK_SOUTH_Z)) \
		and morning_path.has(Vector3(NPCManager.WALK_WEST_X, NPCManager.WALK_Y, NPCManager.DOOR_X1_OUT.z)) \
		and canteen_path.has(Vector3(NPCManager.WALK_EAST_X, NPCManager.WALK_Y, NPCManager.WALK_NORTH_Z)) \
		and canteen_path.has(Vector3(NPCManager.WALK_EAST_X, NPCManager.WALK_Y, -14.0)),
		"morning=%s canteen=%s" % [str(morning_path), str(canteen_path)])


func _verify_navigation(world: GameWorldController) -> void:
	world.start_new_day()
	GameTimeManager.pause_time()
	world.teleport_named_location("classroom")
	var manager := world.npc_manager
	var actors := manager.students + manager.teachers
	var gate_minutes: Dictionary = {}
	var walked: Dictionary = {}
	var wore_backpack_while_walking := false
	var backpack_dropped_early := false
	for frame in range(90 * 60):
		await get_tree().physics_frame
		GameTimeManager.advance_minutes(1.0 / 60.0)
		for student in manager.students:
			if student._current_anim == "walk":
				walked[student.npc_name] = true
				wore_backpack_while_walking = wore_backpack_while_walking or student.is_wearing_backpack()
			if student.visible and student.global_position.z > 4.0 and student.is_backpack_at_desk():
				backpack_dropped_early = true
			if student.visible and student.global_position.z < NPCManager.GATE_MID.z and not gate_minutes.has(student.npc_name):
				gate_minutes[student.npc_name] = GameTimeManager.get_total_minutes_int()
	var early_group := gate_minutes.values().filter(func(minute: int) -> bool: return absi(minute - 345) <= 1)
	_check("All students walk through the gate by 06:30, with 2-3 around 05:45",
		gate_minutes.size() == 56 and walked.size() == 56 and early_group.size() in [2, 3], str(gate_minutes))
	_check("Students carry their backpack to school",
		wore_backpack_while_walking and not backpack_dropped_early)
	for frame in range(14 * 60):
		await get_tree().physics_frame
		GameTimeManager.advance_minutes(1.0 / 60.0)
	_check_student_seats(world)
	_check("Students drop their backpacks at their desks on arrival",
		manager.students.all(func(student: NPCController) -> bool: return student.is_backpack_at_desk() and not student.is_wearing_backpack()))
	for boundary in [[6, 45], [8, 0], [10, 15], [11, 0], [12, 30], [13, 15], [15, 15], [16, 0]]:
		GameTimeManager.set_time(boundary[0], boundary[1])
		var jogged := false
		var max_frames := 6000 if boundary == [16, 0] else 4200
		for frame in range(max_frames):
			await get_tree().physics_frame
			jogged = jogged or manager.students.any(func(student: NPCController) -> bool: return student._current_anim == "jog")
			if actors.all(func(npc: NPCController) -> bool: return not npc.has_target):
				break
		var unfinished := actors.filter(func(npc: NPCController) -> bool: return npc.has_target)
		_check("%02d:%02d NPCs reach assigned destinations" % boundary, unfinished.is_empty(), str(unfinished.map(func(npc: NPCController) -> String: return "%s@%s->%s wp=%d" % [npc.npc_name, str(npc.global_position.snapped(Vector3.ONE * 0.1)), str(npc.target_position.snapped(Vector3.ONE * 0.1)), npc._waypoints.size()])))
		for frame in range(30):
			await get_tree().physics_frame
		if boundary in [[8, 0], [11, 0], [13, 15]]:
			_check_student_seats(world)
		elif boundary in [[6, 45], [15, 15]]:
			_check("Students jog to the assembly field and march in place until interaction", jogged and manager.is_students_marching() and manager.students.all(
				func(student: NPCController) -> bool: return student._current_anim == "walk"))
		elif boundary in [[10, 15], [12, 30]]:
			var incorrect: Array[String] = []
			for i in range(manager.students.size()):
				var student := manager.students[i]
				var slot := manager.break_slots[i]
				if slot["state"] == NPCController.BehaviorState.SITTING:
					if student._current_anim != "sit" or student.model_pivot.global_position.distance_to(slot.get("seat", slot["pos"])) >= 0.02:
						incorrect.append(student.npc_name)
				elif student._current_anim not in ["idle", "greet"]:
					incorrect.append(student.npc_name)
			_check("Break poses match seats and standing chat positions", incorrect.is_empty(), str(incorrect))
		else:
			_check("Students return to idle after arriving home", manager.students.all(
				func(student: NPCController) -> bool: return student._current_anim == "idle"))
			_check("Students collect their backpack from the classroom before walking home",
				manager.students.all(func(student: NPCController) -> bool: return student.is_wearing_backpack() and not student.is_backpack_at_desk()))
	world.start_new_day()
	_check("Restart resets all students to their home positions", manager.students.all(
		func(student: NPCController) -> bool: return not student.visible and not student.has_target))
	await get_tree().process_frame


func _check_student_seats(world: GameWorldController) -> void:
	var incorrect: Array[String] = []
	var chair5 := world.find_child("Chair_5") as Node3D
	for i in range(world.npc_manager.students.size()):
		var student := world.npc_manager.students[i]
		if i == 5:
			var stand_slot: Vector3 = world.npc_manager.classroom_slots[5]["pos"]
			if student.model_pivot.global_position.distance_to(stand_slot) >= 0.8 or student._current_anim != "idle":
				incorrect.append("%s (%s)" % [student.npc_name, student.get_state_name()])
			continue
		var chair_name := "Chair_%d" % i
		if i >= 10 and i < 16:
			chair_name = "PracticeChair_%d" % (i - 10)
		elif i >= 16:
			var room_names := {2: "Kelas2A", 3: "Kelas2B", 4: "Kelas3A", 5: "Kelas3B"}
			var first_index := {2: 16, 3: 26, 4: 36, 5: 46}
			var room: int = world.npc_manager._student_rooms[i]
			chair_name = "%s_Chair_%d" % [room_names[room], i - first_index[room]]
		var chair := world.find_child(chair_name) as Node3D
		if chair == null or student.model_pivot.global_position.distance_to(chair.global_position) >= 0.02 or student._current_anim != "sit":
			incorrect.append("%s (%s)@%s" % [student.npc_name, student.get_state_name(), str(student.global_position.snapped(Vector3.ONE * 0.1))])
	var desk5_free := chair5 != null and world.npc_manager.students.all(
		func(student: NPCController) -> bool: return student.model_pivot.global_position.distance_to(chair5.global_position) > 0.9)
	_check("All students are aligned with their classroom chairs (Chair_5 free for player)",
		incorrect.is_empty() and desk5_free, str(incorrect))
