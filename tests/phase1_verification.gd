extends Node
## Day-loop regressions. Pass --verify-navigation after `--` for full route traversal.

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

	# 4. Verify NPC count (16 students + 6 teachers + 2 staff = 24!)
	_check("NPCManager spawned 16 students + 6 teachers + 2 staff",
		world.npc_manager != null and world.npc_manager.students.size() == 16 and world.npc_manager.teachers.size() == 6 and world.npc_manager.staff_npcs.size() == 2,
		"s=%d t=%d st=%d" % [world.npc_manager.students.size(), world.npc_manager.teachers.size(), world.npc_manager.staff_npcs.size()])

	# 5. Verify NO MOONWALK: NPC GLB child rotated 180 deg so forward matches Godot -Z
	var first_student := world.npc_manager.students[0]
	var mesh_child := first_student.model_pivot.get_child(0) as Node3D
	_check("NPC mesh rotated 180 deg (moonwalk fixed)", mesh_child != null and is_equal_approx(absf(mesh_child.rotation_degrees.y), 180.0),
		"rot_y=%.1f" % (mesh_child.rotation_degrees.y if mesh_child else -999.0))

	# 6. Before 06:45: students are in/heading to CLASSROOMS, NOT assembly field!
	var in_class_count := 0
	for s in world.npc_manager.students:
		if s.global_position.x < -18.0 or s.state == NPCController.BehaviorState.MOVING_TO_CLASSROOM:
			in_class_count += 1
	_check("Before 06:45 students go to classrooms (not field)", in_class_count == 16, "count=%d" % in_class_count)

	# 7. Home preparation & arrival
	world._on_change_uniform(world.player)
	world._on_prepare_bag(world.player)
	_check("Home preparation completes Q001", QuestManager.get_status("Q001") == QuestManager.Status.COMPLETED)

	GameTimeManager.set_time(6, 44, true)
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
	_check("06:45 students walk from classrooms to assembly field", moving_to_asm == 16, "count=%d" % moving_to_asm)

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
	_check("06:50 keeps formation routes without teleporting", assigned_asm == 16)
	_check("06:50 credits a player inside the field at the bell", GameState.morning_assembly_attended)
	_check("Teachers receive assembly routes", world.npc_manager.teachers.all(func(npc): return npc.has_target))

	# 10. 08:00 learning session I -> all 16 students head to classrooms!
	GameTimeManager.set_time(8, 0, true)
	_check("Staying in the field completes Q004", QuestManager.get_status("Q004") == QuestManager.Status.COMPLETED)
	var heading_class := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_CLASSROOM or s.state == NPCController.BehaviorState.SITTING:
			heading_class += 1
	_check("08:00 all 16 students enter/sit in classrooms", heading_class == 16, "count=%d" % heading_class)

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
	_check("10:15 break splits across cafeteria(8), balcony(4), class(4)", kantin_cnt == 8 and balcony_cnt == 4 and class_cnt == 4,
		"k=%d b=%d c=%d" % [kantin_cnt, balcony_cnt, class_cnt])

	GameTimeManager.set_time(15, 10, true)
	_check("15:10 is still class time", DailyScheduleManager.current_phase == "learning_3")
	GameTimeManager.set_time(15, 15, true)
	_check("15:15 starts preparation; default schedule has no official start", DailyScheduleManager.current_phase == "assembly_prep_afternoon" and not DailyScheduleManager.has_afternoon_start())
	var aft_moving := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_ASSEMBLY:
			aft_moving += 1
	_check("15:15 students walk toward assembly field", aft_moving == 16, "count=%d" % aft_moving)

	# 14. 16:00 dismissal -> students leave school toward houses!
	GameTimeManager.set_time(16, 0, true)
	_check("Remaining in the afternoon field completes Q011", QuestManager.get_status("Q011") == QuestManager.Status.COMPLETED)
	var leaving_cnt := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.LEAVING_SCHOOL:
			leaving_cnt += 1
	_check("16:00 all 16 students walk home out of school", leaving_cnt == 16, "count=%d" % leaving_cnt)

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
		["east", Vector3(83, 0.25, 0), -90.0, true, 1.0, 88.0],
		["west", Vector3(-83, 0.25, 0), 90.0, true, -1.0, -88.0],
		["south", Vector3(0, 0.25, 93), 180.0, false, 1.0, 98.0],
		["north", Vector3(0, 0.25, -93), 0.0, false, -1.0, -98.0],
	]:
		world.player.teleport_to(side[1], side[2])
		await get_tree().physics_frame
		var start: Vector3 = world.player.global_position
		Input.action_press("move_forward")
		Input.action_press("sprint")
		for i in range(90):
			await get_tree().physics_frame
		Input.action_release("move_forward")
		Input.action_release("sprint")
		var pos: Vector3 = world.player.global_position
		var start_axis: float = start.x if side[3] else start.z
		var end_axis: float = pos.x if side[3] else pos.z
		var outward: float = side[4]
		var limit: float = side[5]
		_check("Invisible %s map boundary stops the player" % side[0],
			(end_axis - start_axis) * outward > 1.5 and (limit - end_axis) * outward >= 0.25 and world.player.is_on_floor(),
			"start=%.2f end=%.2f limit=%.2f" % [start_axis, end_axis, limit])


func _verify_navigation(world: GameWorldController) -> void:
	world.start_new_day()
	GameTimeManager.pause_time()
	world.teleport_named_location("classroom")
	var manager := world.npc_manager
	var actors := manager.students + manager.teachers
	for boundary in [[5, 0], [6, 45], [8, 0], [10, 15], [11, 0], [12, 30], [13, 15], [15, 15], [16, 0]]:
		GameTimeManager.set_time(boundary[0], boundary[1])
		for frame in range(1800):
			await get_tree().physics_frame
			if actors.all(func(npc: NPCController) -> bool: return not npc.has_target):
				break
		var unfinished := actors.filter(func(npc: NPCController) -> bool: return npc.has_target)
		_check("%02d:%02d NPCs reach assigned destinations" % boundary, unfinished.is_empty(), "%d unfinished" % unfinished.size())
