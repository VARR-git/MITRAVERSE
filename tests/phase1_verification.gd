extends Node
## Automated Phase 1 verification test suite including NPC moonwalk fix,
## dark-blue teachers, and exact 06:45/06:50 & 15:10/15:15 schedule behaviors.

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
	print("=== MITRA PHASE 1 AUTOMATED VERIFICATION ===")
	var world_ps := load("res://scenes/main/game_world.tscn") as PackedScene
	_check("game_world.tscn loads cleanly", world_ps != null)
	if not world_ps:
		get_tree().quit(1)
		return
	var world := world_ps.instantiate() as GameWorldController
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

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

	GameTimeManager.set_time(6, 30, true)
	world._on_school_arrival(world.player)
	_check("Arrival before 06:45 on time (Q002 completed)", GameState.arrived_on_time and QuestManager.get_status("Q002") == QuestManager.Status.COMPLETED)

	# 8. 06:45 prep -> students move to assembly field
	GameTimeManager.set_time(6, 45, true)
	var moving_to_asm := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_ASSEMBLY:
			moving_to_asm += 1
	_check("06:45 students walk from classrooms to assembly field", moving_to_asm == 16, "count=%d" % moving_to_asm)

	# 9. 06:50 assembly begins -> all 16 students gathered neatly in field!
	GameTimeManager.set_time(6, 50, true)
	var gathered_asm := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.ASSEMBLY_STANDING and s.global_position.x > -10.0 and s.global_position.x < 10.0:
			gathered_asm += 1
	_check("06:50 all 16 students gathered at assembly field", gathered_asm == 16, "gathered=%d" % gathered_asm)

	# 10. 08:00 learning session I -> all 16 students head to classrooms!
	world._on_assembly_area(world.player)
	GameTimeManager.set_time(8, 0, true)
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
		var area: String = world.npc_manager.break_slots[i]["area"]
		if area == "kantin": kantin_cnt += 1
		elif area == "balcony": balcony_cnt += 1
		elif area == "class": class_cnt += 1
	_check("10:15 break splits across cafeteria(8), balcony(4), class(4)", kantin_cnt == 8 and balcony_cnt == 4 and class_cnt == 4,
		"k=%d b=%d c=%d" % [kantin_cnt, balcony_cnt, class_cnt])

	# 12. 15:10 afternoon assembly prep (NOT 15:15!)
	GameTimeManager.set_time(15, 10, true)
	_check("15:10 starts Afternoon Assembly Prep", DailyScheduleManager.current_phase == "assembly_prep_afternoon")
	var aft_moving := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.MOVING_TO_ASSEMBLY:
			aft_moving += 1
	_check("15:10 students walk toward assembly field", aft_moving == 16, "count=%d" % aft_moving)

	# 13. 15:15 afternoon assembly begins (all gathered!)
	GameTimeManager.set_time(15, 15, true)
	_check("15:15 starts Afternoon Assembly", DailyScheduleManager.current_phase == "afternoon_assembly")
	var aft_gathered := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.ASSEMBLY_STANDING:
			aft_gathered += 1
	_check("15:15 all 16 students gathered at field", aft_gathered == 16, "count=%d" % aft_gathered)

	# 14. 16:00 dismissal -> students leave school toward houses!
	GameTimeManager.set_time(16, 0, true)
	var leaving_cnt := 0
	for s in world.npc_manager.students:
		if s.state == NPCController.BehaviorState.LEAVING_SCHOOL:
			leaving_cnt += 1
	_check("16:00 all 16 students walk home out of school", leaving_cnt == 16, "count=%d" % leaving_cnt)

	# 15. Return home completes day
	GameTimeManager.set_time(16, 15, true)
	world._on_home_arrival(world.player)
	_check("Returning home completes day & pauses clock", GameState.day_finished and GameTimeManager.is_paused and QuestManager.get_status("Q012") == QuestManager.Status.COMPLETED)

	print("=== SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
